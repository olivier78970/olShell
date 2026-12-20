# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

olShell is a [Quickshell](https://quickshell.org) (QML) desktop shell for Hyprland. README.md is a short overview with an index of `docs/`, the user documentation, which is kept current: the Settings table (`docs/settings.md`) and the IPC list (`docs/ipc.md`) are updated along with the code. Many paragraphs in `docs/` are a single line of thousands of characters, so don't read a file whole: find lines with `grep -n '<pattern>' docs/*.md | cut -c1-200`, then read only those. `docs/structure.md` is generated from the files' header comments (`.claude/scripts/structure.py`, rerun after adding, moving or removing a file, and write a file's header comment so its line says what it is).

## Skills and checks

The recurring changes each have a project skill (`.claude/skills/`) listing every place they touch. Use it rather than working from memory:

- **`add-setting`**: a new setting.
- **`add-panel`**: a new full-screen panel.
- **`add-bar-widget`**: a new bar widget.
- **`add-settings-tab`**: a new settings tab, or regrouping rows into tabs.
- **`add-service`**: a new service in `services/`, with or without IPC.
- **`add-plugin`**: a plugin, a feature in a folder of its own (`plugins/<id>`, or an external repository linked into `userPlugins/`), or a built-in feature moved into one.
- **`add-agent`**: an AI agent in the agent widget, new or swapped for another.
- **`test-deploy`**: running the checkout, reading its log, deploying.
- **`remove-feature`**: removing a setting, widget, panel or service (or undoing a change spread over several files), and proving nothing is left.
- **`multi-monitor`**: anything that depends on which monitor something is on (focused, main, a window's screen, per-monitor settings).
- **`debug-qml`**: a runtime error, a warning or a feature that misbehaves, starting from `shell.sh errors`.
- **`deploy`**: commit, merge, push and deploy, when asked (`.claude/skills/deploy/scripts/deploy.sh` does the sequence).

There is no build step, linter or test suite. The checks are scripts, run from the repo root:
- `.claude/scripts/check-all.sh`: runs all the checks below that apply to the change in one go (and the shell's errors); use it before saying a change is done.
- `scripts/plugins.py check`: every plugin's manifest, texts and panel States (`sync` regenerates `plugins/index.json` and `plugins/Imports.qml`).
- `.claude/scripts/structure.py --check`: `docs/structure.md` lists every file (run without `--check` to regenerate it).
- `.claude/scripts/check-translations.py`: en, fr and es have the same keys and placeholders, and every literal `I18n.tr` key exists. `.claude/scripts/add-translation.py <key> "<en>" "<fr>" "<es>" [--after <key>]` adds a text to all three dictionaries and runs it.
- The skills' own checkers: `check-setting.sh`, `check-panel.sh` (it also checks that every panel State is in `Panels.all` and opens through `Panels.open()`), `check-widget.sh`, `check-agents.py` (every agent of the agent widget is wired everywhere) and `check-clicks.py` (every bar widget follows the click rules: left the action, middle an alternative action, right a menu; see `add-bar-widget`).

## Running

The shell the user runs day to day is a **deployed copy** of master in `~/.config/olShell`, not this checkout, and only one shell may run at a time. Before testing, ask the user before stopping the deployed shell. Deploy only when asked. `.claude/skills/test-deploy/scripts/shell.sh` does the switching, the log and the deploy, and backs up the settings first.

Quickshell reloads live when a `.qml` file changes. An in-place `sed -i` may not trigger the reload, so `touch shell.qml` afterwards. Before handing the user a fix to test, prove the cause in the log (temporary `console.log`, see `debug-qml`): a fix built on a guess costs them a test round each time. Test through IPC (`.claude/skills/test-deploy/scripts/shell.sh ipc <target> <function> [args]`, which reaches the running shell whatever `QS_CONFIG_PATH` says) and the log, not screenshots: the user looks at the shell themselves. `shell.sh errors` prints only the errors logged since the last reload (a clean test prints nothing), and `shell.sh layers` counts each monitor's layer surfaces, to check which monitors got a bar.

## Architecture

The per-file tree is `docs/structure.md`.

- **Imports:** Quickshell turns every directory into a module, so files are imported as `qs.<path>` (`import qs.config`, `qs.services`, `qs.components`, `qs.modules.Bar.Widgets`), never by relative path.
- **`shell.qml`** instantiates every module. Singletons are created lazily, so a service that has to exist from startup (to own an IPC target or a D-Bus name, or to apply a saved state) gets a dummy `readonly property var x: Service.prop` reference in `shell.qml`.
- **`config/`** holds singletons for state and configuration. They can't use the `services/` singletons (`config/` doesn't import `qs.services`: a `Matugen.x` there is a `ReferenceError` at runtime, and nothing fails at load). Put the shared logic in `config/` and let the service read it (e.g. `Settings.activeMainMonitor`, which `Matugen.mainMonitor` reads).
  - Each full-screen panel has a `*State.qml` singleton with `visible` and `toggle()`. Panels grab the keyboard, so every one opens through `Panels.open()` (`config/Panels.qml`), which closes the other panels and waits for their closing animation first.
  - Settings flow `Defaults.qml` (factory values) → `Settings.qml` (reads the git-ignored `Settings.json`, clamps to `limits` / `choices`) → `Theme.qml` (what widgets bind to for the look). The settings panel's categories and rows are in `modules/Settings/SettingsPages.qml`.
  - Colors: `GeneratedColors.qml` gives the active palette, either a fixed preset from `ThemePresets.qml` or matugen's `GeneratedColors.json`. `Theme` derives the rest from it.
- **`services/`** holds singletons wrapping system state and processes (audio, notifications server, lock/PAM, screenshots, matugen, system stats, zoom, blur, the synced Hyprland window look, the chat AI). Most also expose an `IpcHandler`; so do the panels in `modules/`.
- **`modules/<Feature>/`** holds one feature each. Full-screen panels extend `components/ModalPanel.qml`, and the wallpaper and theme pickers extend `CarouselPanel.qml`. Most panels are only built while open: `shell.qml` instantiates their `*Module.qml`, which holds the panel's `IpcHandler` and a `LazyLoader`. So a closed panel's IPC calls must not need the panel, and anything a panel keeps between openings goes in its State or a service. Bar widgets live in `modules/Bar/Widgets/`, are registered by id in `modules/Bar/BarWidgets.qml`, and are placed from `Settings.layout` through `WidgetZone` / `WidgetSlot`.
- **Plugins** (`docs/plugins.md`): a feature can be a folder of its own, `plugins/<id>/` (bundled) or `userPlugins/<id>` (a git-ignored link to a repository of its own), with `plugin.json` (widgets, settings, rows), `Plugin.qml` (a `PluginBase`: widget components, panel States, IPC) and `translations.json`. `config/Plugins.qml` finds them and merges what they give into `Settings` (keys `<id>.<name>`), `I18n`, `Panels` and `BarWidgets`; `modules/Plugins/PluginHost.qml` loads them. A new plugin folder needs a shell restart.
- **`scripts/`** holds Python helpers the QML runs through `Process` (wallpaper apply, screenshots, the lock-key watcher, the Hyprland shortcuts parser, the TUI window launcher, the chat AI). User text goes to scripts as arguments, never spliced into a shell string.
- **`matugen/`**: `quickshell.toml` is a self-contained matugen config (template paths are relative to the file) run by `services/Matugen.qml`. It themes the shell itself (`config/GeneratedColors.json`) and also Hyprland, Zen, alacritty, GTK, Qt and starship. Those outputs land in `~/.config/...` from templates stored here, so edit the template here, not the generated file.

## Conventions

- **Visible text:** every string goes through `I18n.tr("dotted.key", args...)`. Add the key to all three dictionaries in `config/Translations.qml` (en, fr, es); `{0}` / `{1}` are the placeholders.
- **Git-ignored runtime state:** `config/*.json` files (Settings, Profiles, ThemeState, LocaleState, LauncherState, ChatAiState, GeneratedColors, NotificationActions). Back up `Settings.json` before anything that resets or bulk-changes settings.
- **Outside the project:** ask before editing the user's dotfiles (`~/.config/hypr` and the like); suggest the change instead.
- **Hyprland:** the user's config is Lua, which refuses `hyprctl keyword`: set options and rules at runtime with `hyprctl eval 'hl.…'` (see `services/Blur.qml`). Those dynamic rules are wiped when Hyprland reloads its config (matugen triggers a reload shortly after login). Reapply them on `Hyprland.rawEvent` `configreloaded`. Layer-rule namespace matches are regexes, so anchor them with `^...$`.
- **Icons:** Nerd Font glyphs are private-use characters that can vanish when written through a heredoc, leaving `""`. Write them as escapes (`"\U000F018D"` in a Python edit script), then check the line holds a glyph (`grep -n 'icon:' <file>`).
- **Shell:** `ls` is an eza alias that rejects some paths, so use `command ls`; zsh expands unquoted globs, so quote patterns (`grep --include='*.qml'`).
- **Comments:** comments explain what an item is for, in full sentences, above properties and functions. Match that density.
- **Branches:** classify the change before the first edit, and say which it is in one line. Small: one or two files, no new setting, panel, widget or service, no behavior question left open (a fix, a wording, a default). It is made directly on the current branch. Medium or big: anything that adds a setting, widget, panel or service (the `add-*` skills), touches three files or more, or changes how an existing feature behaves. It gets a new branch (`git switch -c <name>`) before any edit. When unsure, treat it as medium.
- **Commit messages:** a single imperative sentence describing the user-visible change, with no type prefix (e.g. "Add tabs to the launcher: all, applications, files and the web"). Features are built on a branch and merged into master with `Merge <branch>: <what it does>`.
