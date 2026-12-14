---
name: test-deploy
description: Run olShell's checkout to test a change live, read its log, and deploy master to the everyday copy in ~/.config/olShell, switching safely between the two shells without losing the user's settings. Use it whenever a change needs trying in the real shell, the user asks to test, run, restart, reload, deploy, install or "put live" the shell, or asks which shell is running, even if they don't name the deployed copy.
---

# Testing and deploying olShell

The user runs a **deployed copy** in `~/.config/olShell` every day, a plain copy of `master`. This checkout is for development. Only one shell may run at a time: two means two bars, and IPC calls reach only one of them. Each copy keeps its own git-ignored settings in `config/*.json`.

Everything goes through the bundled script, run from the repo root:

```sh
S=.claude/skills/test-deploy/scripts/shell.sh
$S status                  # which shell is running
$S dev                     # run the checkout (refuses while the deployed shell runs)
$S dev --stop-deployed     # only once the user has agreed to stop the deployed shell
$S restart                 # stop the checkout shell and run it again (a fresh start, not a live reload)
$S log [lines]             # the checkout shell's log
$S errors                  # only the errors since the last reload (nothing printed: clean)
$S layers                  # each monitor's layer surfaces: which monitors got a bar
$S deploy                  # copy master into ~/.config/olShell
$S deployed                # stop the checkout, run the deployed copy again
$S ipc <target> <fn> [args]   # an IPC call to whichever shell runs (the checkout's, else the deployed one's)
$S backup                  # copy both shells' config/*.json to ~/.cache/olshell-backups/
```

`dev` and `deploy` back up both shells' settings files first. A test once wiped the user's live settings, so run `backup` yourself before anything else that resets or bulk-changes settings. The script unsets `QS_CONFIG_PATH`, which the running shell exports: with it set, `quickshell list --all` fails, and a bare `qs ipc call` reaches the deployed copy.

## Testing a change

1. `$S status`. If the checkout is already running, use it.
2. If the deployed shell is running, **ask the user** before stopping it, then run `$S dev --stop-deployed`.
3. Quickshell reloads live when a `.qml` file changes. An in-place `sed -i` may not trigger the reload, so `touch shell.qml` afterwards, and check the log shows a reload.
4. Drive the change with IPC (`$S ipc <target> <function> …`: it picks the running shell and unsets `QS_CONFIG_PATH`, which the harness's own shell has set to the deployed copy, so a bare `quickshell -p . ipc call` can reach the wrong shell or none; and don't keep `quickshell -p . ipc call` in a zsh variable, which doesn't word-split), then run `$S errors` (it prints the `ReferenceError`, `TypeError`, `Unable to assign` and `Cannot` lines since the last reload; nothing means clean) and read `$S log` for warnings from the files you changed. `$S layers` shows which monitors got a bar, after a change to where the bar is built. `settings get` prints a number: for a choice or text setting, use `getChoice`.
5. Don't take screenshots or send synthetic input. The user looks at the shell themselves, so tell them what to check and where.
6. When done, and unless the user wants to keep testing, `$S deployed` gives them their everyday shell back.

Take care of the runtime state while testing: `config/*.json` is the user's (a profile they saved lives in `Profiles.json`), so never `rm` or overwrite one to clean up after a test. Remove only what the test created, through the feature's own IPC calls (mind that removing the current profile applies Factory, which resets the settings), and run `$S backup` before anything bulk. Don't edit files while a `restart` is in progress: a shell asked to quit while it reloads after a change (from about half a second to two seconds after it) often crashes, and Quickshell's crash handler starts it again beside the new one. `shell.sh` waits until the files have been quiet for 3 seconds before stopping a shell, so a restart right after an edit is safe through it.

## Deploying

Deploy only when the user asks. The `deploy` skill's `deploy.sh --deploy` does the whole sequence below (commit, merge, deploy, switch, check); the steps are here for doing it by hand.

1. `deploy` copies **master**, so the change must be committed and merged first. Feature work happens on a branch, merged into master with a `Merge <branch>: <what it does>` commit. Ask before merging if the user hasn't said to.
2. `$S deploy`. It leaves the deployed copy's settings files alone, and lists files in the deployed copy that a deploy no longer copies (removed from master, or kept out by `.gitattributes`: `.claude/`, `CLAUDE.md`, `.gitignore`, `.gitattributes`); ask before deleting them.
3. `$S deployed`, which stops the checkout shell and starts the deployed one. It waits a moment first (a merge or branch switch makes a running checkout shell reload, during which `quickshell list` can miss it), ends the checkout by its process if `quickshell kill` didn't, and checks at the end that the checkout isn't running. Still check `$S status` shows only the deployed shell. To stop a shell by hand use its pid from `ps`, never `pkill -f quickshell...`: the pattern also matches the command line running it.
4. The shell points Hyprland's `QS_CONFIG_PATH` at its own folder about a second after it starts. To confirm the shortcuts reach the deployed copy:
   ```sh
   hyprctl eval "hl.exec_cmd(\"sh -c 'env | grep QS_ > /tmp/qs-env'\")"; cat /tmp/qs-env
   ```
