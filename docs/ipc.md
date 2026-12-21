## IPC

Bind these to keys, e.g. from Hyprland:

```sh
quickshell -p . ipc call wallpapers wallpapersToggle   # open/close the wallpaper panel
quickshell -p . ipc call wallpapers applyPod           # apply the Bing picture of the day (the newest one in the Bing folder; the monitor remembers "pod" and follows it)
quickshell -p . ipc call wallpapers applyRandom        # apply a random wallpaper other than the current one, to the focused monitor
quickshell -p . ipc call wallpapers applyLast          # apply the focused monitor's wallpaper again (e.g. after a new picture of the day was downloaded)
quickshell -p . ipc call launcher toggle               # open/close the application launcher
quickshell -p . ipc call launcher toggleGrid           # open/close it as an icon grid, whatever the setting says
quickshell -p . ipc call shortcuts toggle              # open/close the keyboard shortcuts panel
quickshell -p . ipc call chatai toggle                 # open/close the chat AI panel
quickshell -p . ipc call emoji toggle                  # open/close the emoji panel (the emoji plugin)
quickshell -p . ipc call emoji copy "🎉"               # copy an emoji to the clipboard as the panel does (also: recent, the copied ones as JSON)
quickshell -p . ipc call cube toggle                   # open/close the workspace cube (the cube plugin)
quickshell -p . ipc call chatai ask "<question>"       # open it and ask (also: cancel, clear, answer, providers, select <id>, selectModel <id> <model>, selectDefault)
quickshell -p . ipc call switcher toggle               # open the app switcher, or move on while open (also: next, prev, confirm, close)
quickshell -p . ipc call settings toggle               # open/close the settings panel
quickshell -p . ipc call plugins list                  # the plugins found, as JSON: what each adds, on or off, loaded, any problem, and its repository's web page (also: enable <id>, disable <id>, errors, install <git URL or folder>, which installs a plugin and restarts the shell, remove <id>, which removes a user plugin for good, updates, the user plugins whose repository has a release tag newer than their version, checkUpdates, which looks again now, and update <id>, which updates one and restarts the shell, see plugins.md)
quickshell -p . ipc call profiles apply "<name>"       # switch to a saved configuration (also: list, save "<name>", remove "<name>")
quickshell -p . ipc call webApps open "<name>"         # open a web app (also: list)
quickshell -p . ipc call defaultApps openMail "<web app>" "<mailto: link>"  # open a mailto: link in a web app (what the mail client entry calls)
quickshell -p . ipc call loginScreen list             # the SDDM themes installed, the login screen's marked "*", each with its check (ok or why it wouldn't show at login, and its QML errors and warnings); yours, from ~/.local/share/olShell/sddm-themes, included (also: current, preview <theme>, closePreview, apply <theme>, remove <theme> for a theme of yours, which asks for the administrator password)
quickshell -p . ipc call notifications toggle          # open/close the notification center
quickshell -p . ipc call clock toggle                  # open/close the clock panel (on the focused screen)
quickshell -p . ipc call weather now                   # the clock panel's weather as JSON (also: refresh; the weather plugin)
quickshell -p . ipc call worldClocks list              # the clocks tab's places as JSON (also: add <name>, remove <index>, move <index> <steps>; the world clocks plugin)
quickshell -p . ipc call notifications dnd 1           # do not disturb on (0: off); also toggleDnd, clear, count
quickshell -p . ipc call themes themesToggle       # open/close the theme panel
quickshell -p . ipc call lock lock                # lock the screen (`lock status` prints 1 while locked)
quickshell -p . ipc call power toggle              # open/close the power panel
quickshell -p . ipc call power logout              # ask to confirm logging out (also: restart, shutdown, firmware for the UEFI setup)
quickshell -p . ipc call power suspend             # suspend at once, with no confirmation
quickshell -p . ipc call printers jobs              # the print jobs waiting or printing, one per line: id, printer, size in kB, CUPS state, name (also: hold <id> to suspend a job, release <id> to let it print again, cancel <id>, cancelAll, settings to open system-config-printer)
quickshell -p . ipc call agent usage                # each agent (the default one first), its plan, then its limits: window in minutes, percent used and when it resets, or for opencode, Kilo Code and pi the services each is connected to (also: open, to run the default agent's command line in a terminal; desktop, to start the default agent's desktop app: Claude Desktop, ChatGPT, Grok Desktop, Antigravity or OpenCode Desktop)
quickshell -p . ipc call hyprwhspr status             # hyprwhspr's state: ready, recording, processing, unloaded, starting, stopping, stopped, failed or missing (also: record to start or stop a recording, cancel to drop it, on / off to enable and start or stop and disable the service, unload / reload for the model alone, restart while the service runs or has failed)
quickshell -p . ipc call volume increase 0.05
quickshell -p . ipc call volume decrease 0.05
quickshell -p . ipc call volume mute
quickshell -p . ipc call zoom zoomIn               # zoom the screen in by the zoom step (zoomOut: out; zoomInBy <step>, zoomOutBy <step>: by a step of its own)
quickshell -p . ipc call workspaces focus 1         # go to the focused monitor's 1st workspace, counting those the Hyprland config binds to it (moveWindow 1: move the active window there; list: its ids as JSON)
quickshell -p . ipc call zoom set 2                # zoom to a factor, 1 being none (`zoom get` prints it, `zoom reset` goes back to 1)
```

Volume changes from any source (these calls, media keys, pavucontrol...) also show the OSD.
