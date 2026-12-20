---
name: debug-qml
description: Find why an olShell change misbehaves at runtime - a QML error that doesn't show at load, a binding that gives undefined, an item with the wrong size, a Hyprland rule that vanishes, a setting that doesn't save or apply - starting from the shell's log. Use it whenever something in the shell doesn't work as expected, logs a warning, or a feature works at first and then stops, even if the user doesn't say "debug".
---

# Debugging the shell at runtime

QML checks very little when a file loads: a wrong name, a missing import or a bad binding only fails when that code runs, and then as one line in the log. So start from the log, not from the code.

## The loop

1. `shell.sh status`, then the checkout shell running (`test-deploy` skill).
2. Reproduce the problem over IPC (`shell.sh ipc <target> <function>`), not with the mouse or screenshots.
3. `shell.sh errors`: the `ReferenceError`, `TypeError`, `Unable to assign` and `Cannot` lines since the last reload. Nothing printed means the log has no error; the cause is then in the logic or in state.
4. Read the file and line the error names (`@modules/Foo.qml[51:5]`), and what the property it assigns is bound to.
5. Fix, and watch that the shell reloaded (`shell.sh log 20` shows "Reloading configuration"). A fix that doesn't reload: `touch shell.qml` (a `sed -i` doesn't always trigger it). Rerun `errors`. Don't edit while a `restart` is running.

## What the errors usually mean

- **`ReferenceError: X is not defined`** in a `config/` file for a name from `services/`: `config/` doesn't import `qs.services`. Move the logic into `config/` and let the service read it. In any other file, a missing `import qs.<dir>`.
- **`Unable to assign [undefined] to ...`** right after something was hidden, disabled or switched: a binding was evaluated while its item was being destroyed. Harmless if it appears once at teardown; a real bug if it repeats while the item is alive (a property read from an item that isn't there yet, or `null`).
- **`TypeError: Property 'x' of object ... is not a function`**: the code calls something that is a property or doesn't exist on that singleton; check the name in the service.
- **An item with the wrong size or place after a setting changed**: anchors that flip with a setting leave a stale size. Bind `x`, `y`, `width` and `height` instead of switching anchors to `undefined`.
- **A Hyprland rule that works, then stops**: the config was reloaded (matugen does it shortly after login) and wiped the rules set at runtime with `hyprctl eval` (the Lua config refuses `hyprctl keyword`). Reapply on `Hyprland.rawEvent` `configreloaded`. A layer rule matching too many windows: namespace and class patterns are regexes, so anchor them with `^...$`.
- **A setting that doesn't save, doesn't reset or isn't in a profile**: its key is missing from the JsonAdapter in `Settings.qml`, or it has no row (`add-setting` skill, `check-setting.sh <key>`).
- **A panel that opens in the wrong place or on the wrong monitor**: `multi-monitor` skill.
- **IPC call "target not found"**: the service or module that owns the target isn't instantiated yet (a closed panel's calls must not need the panel; a service with a target needs its startup reference in `shell.qml`).
- **"Quickshell has crashed" in the log, at a restart** (a stack with `QQuickRepeater::clear`, a window made or text set during `qdeclarativeelement_destructor`): the shell was asked to quit while it reloaded after a file change (from about half a second to two seconds after it). `shell.sh` waits for the files to settle before stopping a shell; anything else stopping it should too. The crash handler then starts the old shell again: check `quickshell list --all` shows one instance.
- **The change isn't in the running shell**: the deployed copy runs, not the checkout (`shell.sh status`).
- **Every keybinding dead, while `shell.sh ipc` still works**: a layer surface holding the keyboard with `WlrKeyboardFocus.Exclusive` (Hyprland then skips the binds, and may keep doing so after it goes back to on demand); restart the shell after removing it. To check the binds' own path, run their command through Hyprland: `hyprctl eval "hl.exec_cmd(\"sh -c 'qs ipc call launcher toggle > <file> 2>&1'\")"`.

## A panel that closes by itself, or loses the keyboard

Panels drawn in the bar (attached, or against the screen frame) rely on the bar's `HyprlandFocusGrab` and its full-screen `clickCatcher` (`modules/Bar/Bar.qml`); the others on their own backdrop. What goes wrong usually depends on where the pointer is, so note it (`hyprctl cursorpos`) and open the panel over IPC with the pointer inside or outside it.

- **Which path closed it**: `console.trace()` in the State's `onVisibleChanged` when it turns false. The stack names it: `launchCurrent`, Escape (`ModalPanel` `Keys.onPressed`), the grab's `onCleared`, `catcherArea`'s `onPressed`, the workspace switch.
- **Which window has the keyboard**: an `Item { Window.onActiveChanged: console.log(…, Window.active) }` in each window concerned (the bar, the click catcher, the panel's frame window).
- **Known causes**: hiding and showing a surface under the pointer while the grab is active (the click catcher's `remap()`) makes Hyprland refocus: the grab ends (the panel closes), or the keyboard goes to the window behind or to a surface that takes no keys. So nothing a panel's typing changes may remap it (see `placementHeight` / `reachHeight` in `add-panel`). Tried and rejected: the click catcher out of the grab, two catchers swapped, `Exclusive` keyboard focus on the bar.
- **Hyprland and Quickshell's own rules**: read their source at the running version rather than guess (`hyprctl version`, then `git clone --depth 1 --branch v<version> https://github.com/hyprwm/Hyprland.git` into the scratchpad): `src/protocols/FocusGrab.cpp`, `src/managers/SeatManager.cpp` (`refocusGrab`, `setGrab`), `src/managers/input/InputManager.cpp` (`mouseMoveUnified`), `src/desktop/view/LayerSurface.cpp` (map, unmap). Quickshell's grab is `src/wayland/hyprland/focus_grab/` in `quickshell-mirror/quickshell`. Hyprland's log can't be turned on at runtime: it opens its file at start.

## Before saying it works

`shell.sh errors` prints nothing, the IPC calls give the expected values, and the user has been told what to look at and where.
