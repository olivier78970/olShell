## Performances

The **Performances** tab of the clock popup shows the machine's load at a glance, refreshed live:

- **Processeur** and **Mémoire**: a ring gauge with the current percentage (the CPU card adds frequency and core count, the memory card used / total), and a sparkline of the last samples.
- **Réseau**: instant download and upload speed with a sparkline of the last minute each. Only physical interfaces are counted (found through `/sys/class/net`), so a VPN or docker doesn't count the same traffic twice.
- **Stockage**: the main disk, the one mounted on `/`, with used / capacity and a usage bar.
  (`SystemStats.disks` lists every mounted disk, without pseudo file systems such as tmpfs and with a device mounted several times, e.g. btrfs subvolumes, listed once; the tab filters it to `/`.)
  Gauges and bars turn to `Theme.warningColor` above 90%.

The right part of the bar also has a disk widget (`DiskUsage`, after the RAM widget) showing how full the main disk, the one mounted on `/`, is, in percent (in the warning color above 90%); hovering it shows the used space over the capacity (e.g.
"825.8 GiB used / 915.3 GiB") and the space left ("89.5 GiB free": what can still be written, without the blocks the file system keeps for root).
It reads the same figures as the storage card above (`SystemStats.rootDisk`, refreshed every 20 s), and clicking it runs its [click action](panels-and-apps.md#widget-click-actions) (gdu on that disk by default).
It also has an instant download / upload speed widget (`NetworkSpeed`, between the disk and volume widgets), fed by the same network figures, refreshed every second.
Its numbers have fixed widths so the bar does not shift as they change.

### Network connection

The network connection widget (`ConnectionButton`, after the network speed widget by default; a layout saved before it existed doesn't have it until you drag it into a lane in the settings' Bar widgets Layout tab, or `settings place connection right`) does what nm-applet's tray icon does, drawn like the rest of the bar.
Its icon is the wired plug, or the Wi-Fi signal (four levels), while connected, in the warning color when the connection doesn't reach the internet; crossed out and dimmed while disconnected, and a network-off icon while networking is off.
Hovering it says what it's connected to (the wired connection's name, or the Wi-Fi network and its signal) and the IPv4 address.
A click runs its [click action](panels-and-apps.md#widget-click-actions) (`nm-connection-editor` by default) and a right click opens a menu with, at the right end of its title, a switch turning networking as a whole on or off (every connection, wired, Wi-Fi and VPN, is dropped while it is off), then, as in nm-applet: each wired device's connection (a click connects it) and **Disconnect**;
the Wi-Fi networks in range, under a heading with a switch turning the Wi-Fi on or off, the strongest eight first, with their signal and a padlock for the secured ones (the connected one lit;
a click connects: straight away to an open or known network, otherwise `nmcli --ask` asks for the password in a terminal) and **Disconnect**;
while the Wi-Fi is on, **Connect to a hidden Wi-Fi network…** (its name and password asked in a terminal) and **Create a new Wi-Fi network…** (NetworkManager's connection editor);
and, while connected, **Connection information** (a popup with each active connection's interface, IPv4 and IPv6 addresses, gateway and DNS, until a click elsewhere).
The Wi-Fi scans while the menu is open.
It reads Quickshell's Networking module, and NetworkManager through `nmcli` for what that module doesn't have ([services/NetworkManager.qml](../services/NetworkManager.qml)), so it works without nm-applet running.
The terminal it opens is the **Terminal** of the settings' **Default apps** (see [Default apps](panels-and-apps.md#default-apps)).

### Bluetooth

The Bluetooth widget (`BluetoothButton`, between the network connection and volume widgets by default; a layout saved before it existed doesn't have it until you drag it into a lane in the settings' Bar widgets Layout tab, or `settings place bluetooth right`) does what blueman's tray icon does, drawn like the rest of the bar.
Its icon is crossed out and dimmed while Bluetooth is off or there is no adapter, and shows a link while a device is connected.
Hovering it says whether Bluetooth is on and lists the connected devices, with their battery when they report it.
A click runs its [click action](panels-and-apps.md#widget-click-actions) (blueman's device manager by default); a right click opens a menu with, at the right end of its title, a switch turning Bluetooth on or off, then entries to make the adapter discoverable (or stop), list the paired devices (the connected ones first, with a link and their battery), each opening a submenu beside the menu when hovered or clicked, with **Connect** or **Disconnect** and **Forget** (which turns into **Click again to forget** for three seconds, since forgetting a keyboard or a mouse means pairing it again), send files to a device, and pair a device found nearby: **Add a device…** starts a scan and leaves the menu open (opening the menu alone never scans, since scanning takes airtime from the connected devices), giving way to a **Nearby devices** heading (**Searching for devices…** until one turns up) over the named devices found that aren't paired (eight at most); the scan stops as the menu closes or Bluetooth goes off, and the next opening shows **Add a device…** again. A click pairs one, then trusts and connects it, with blueman's agent asking for a PIN or a confirmation when the device needs one; it shows "…" while it pairs, and the menu stays open.
It reads BlueZ through Quickshell's Bluetooth module, so it works without blueman running; the windows it opens are blueman's (the plugins one through `blueman-applet`, over D-Bus).

The figures come from [services/SystemStats.qml](../services/SystemStats.qml), which the CPU and RAM widgets share, so they're polled once however many monitors there are: CPU every 2 s, memory every 3 s, network every second, disks every 20 s.

### Gmail

Watching a Gmail inbox (a notification for each new mail, the unread count on a bar widget) is a user plugin, in a repository of its own: link its folder, `olShellGmail`, into `userPlugins/` (see [plugins.md](plugins.md)), and its README says how to set it up.

### Printer

The printer widget (`PrinterButton`, in the right of the bar by default) shows a printer with the number of print jobs waiting or printing, and by default only while there is at least one (tick **Always shown** in the settings' **Bar widgets** category, **Widgets** tab, **Printer**, to keep it there with an empty queue).
It turns to the warning color, with an alert printer, while a printer with jobs is stopped (out of paper, jammed, paused).
A left click runs its click action, the printer settings (`system-config-printer`) by default; the same page sets another command (see [the widgets' click actions](panels-and-apps.md)).
Hovering it shows the printers, each ready, printing or stopped (with CUPS' reason), then the jobs with their size and status (and their printer, when there are several).
A right click opens a menu with the same contents as the popup, and two buttons on each job: 󰏤 suspends it (CUPS holds it in the queue; not while it is printing) and 󰐊 lets it print again, and 󰅖 cancels it after a second click (the first asks *Cancel?* beside it, and the second must come within three seconds; CUPS lets you suspend or cancel only your own jobs). The 󰅖 button at the right of the *Print jobs* line, above the jobs' buttons (which stand in columns at the right of the menu), cancels every job: a first click asks *Cancel all jobs?* beside it, and a second click within three seconds confirms.
Disabling the widget (the Layout tab's **Disabled** lane) also stops the watching and the `printers` calls.
The printer widget is a plugin, [plugins/printer](../plugins/printer) (see [plugins.md](plugins.md)), turned off with everything it adds from the settings' **Plugins** category; its settings are keyed `printer.alwaysShown`, `printer.action`… [Printers.qml](../plugins/printer/Printers.qml) runs [printers-watch.py](../plugins/printer/printers-watch.py), which asks CUPS for the queue every two seconds through `pycups` (the `python-pycups` package, which `system-config-printer` already needs), and cancels jobs with CUPS' `cancel` command.

### Agent

The agent widget (`AgentButton`, 󰫢) gives quick access to AI coding agents and their usage limits: Claude, Codex, Grok, Antigravity, opencode, Kilo Code and pi. It is off by default: drag it onto the bar from the **Off** lane of the settings' **Bar widgets** category, **Layout** tab.
A left click runs the default agent's command line in a terminal window (by default: the settings' **Action (left click)** list can make it start the desktop app instead, or do nothing): Claude Code (`claude`, the `claude-code` package) by default, Codex (`codex`, the `openai-codex` package), Grok Build (`grok`, installed with xAI's script: `curl -fsSL https://x.ai/cli/install.sh | bash`), Antigravity (`agy`, the `antigravity-cli` package), opencode (`opencode`, the `opencode` package), Kilo Code (`kilo`, the `kilo-bin` AUR package), or pi (`pi`, the `pi-coding-agent-bin` AUR package); the settings' **Bar widgets** category, **Widgets** tab, **Agent** picks the default agent in its **Default agent** list, and also sets the folder it starts in (the home folder by default) and whether the window floats in the middle of the screen (the default) or is tiled.
A middle click starts the default agent's desktop app by default (the **Alternative action (middle click)** list can make it run the command line instead, or do nothing; nothing either when the app isn't installed), or brings its window forward when it is already running: Claude Desktop (`claude-desktop`) for Claude, the ChatGPT app (`chatgpt`, the `chatgpt-desktop-bin` package) for Codex, Grok Desktop (`grok-desktop`) for Grok, or, when it isn't installed, the web app named **Grok** (any case) if there is one in the [web apps](panels-and-apps.md#web-apps), the Antigravity app (`antigravity`, the `antigravity` package) for Antigravity, OpenCode Desktop (`opencode-desktop`, the `opencode-desktop` package) for opencode; Kilo Code and pi have none.
A right click opens a menu with a section for each installed agent (its command, `claude`, `codex`, `grok`, `agy`, `opencode`, `kilo` or `pi`, on the PATH), the default one first, headed by its name (in bold, on a row highlighted in the accent color) with, at the right end, two buttons: one runs its command line in a terminal (from the working folder, floating or not, like a left click), the other starts its desktop app (like a middle click), whichever agent is the default; the desktop button shows only when the app's command is on the PATH (looked for again as the menu opens), or, for Grok, when the Grok web app exists. Below them come the plan of its login (Pro, Max 5x, Free, Plus, SuperGrok...), then each of its usage limits, named by its length (Claude's 5-hour and weekly limits; Codex's 5-hour and weekly ones, or a single 30-day one on the free plan; Grok's weekly or monthly allowance; Antigravity's 5-hour and weekly limits of each model group, named by the group, as `Gemini models · Weekly limit`), with a gauge of the share used (in the warning color from 80%), the percent used and the time until it resets. opencode, Kilo Code and pi have no plan or limits of their own, since they sign in to other makers' accounts (an Anthropic API key, Claude Agent, OpenAI...) whose limits their own agents' sections show: each one's section lists the services it is connected to instead (under **Connected to:**, each service on its own line in bold and the accent color, as **Anthropic**, or how to connect one when there is none). They are read as the menu opens (unless read less than 30 seconds before) and every minute while it stays open; when an agent isn't signed in, or its login has expired (running the agent renews it), its section says so. When its endpoint refuses for being asked too often (Anthropic's rate-limits these calls tightly), its section says so above the plan and limits last read, and the endpoint isn't asked again for 5 minutes, or longer if it asks to wait longer.
Disabling the widget (the Layout tab's **Disabled** lane) also stops the reading and the `agent` calls.
[services/Agents.qml](../services/Agents.qml) lists the agents, each an [AgentUsage](../services/AgentUsage.qml) running its script: [scripts/claude-usage.py](../scripts/claude-usage.py) reads Claude Code's login (`~/.claude/.credentials.json`) and asks Anthropic's usage endpoint, the one Claude Code's `/usage` reads; [scripts/codex-usage.py](../scripts/codex-usage.py) reads Codex's ChatGPT login (`~/.codex/auth.json`) and asks ChatGPT's Codex usage endpoint, the one Codex's `/status` reads; [scripts/grok-usage.py](../scripts/grok-usage.py) reads Grok Build's grok.com login (`~/.grok/auth.json`) and asks xAI's CLI proxy for its billing, the one Grok Build's `/usage` reads, and its settings, which name the plan; [scripts/antigravity-usage.py](../scripts/antigravity-usage.py) reads Antigravity's Google login, which `agy` keeps in the keyring (read with `secret-tool`, from the `libsecret` package), and asks Google's Code Assist for the plan and each model group's quota, as Antigravity does; [scripts/opencode-connections.py](../scripts/opencode-connections.py) reads opencode's database (`~/.local/share/opencode/opencode.db`, read only) for the name of each active connection, never its key, and sends nothing; [scripts/kilo-connections.py](../scripts/kilo-connections.py) does the same with Kilo Code's login file (`~/.local/share/kilo/auth.json`), keeping only each provider's name, and [scripts/pi-connections.py](../scripts/pi-connections.py) with pi's (`~/.pi/agent/auth.json`, or in the folder `PI_CODING_AGENT_DIR` names). Each token goes only to its own maker's endpoint, of whose answer only the plan and the limits are kept, and the shell never refreshes it, except Antigravity's: Google's access tokens last an hour, so the script gets a fresh one from the stored refresh token (which Google doesn't change) and keeps it in memory, without writing the login.

### Dictation

The dictation widget (`HyprwhsprButton`, 󰍬, off by default: drag it onto the bar in the Layout tab) controls [hyprwhspr](https://github.com/goodroot/hyprwhspr), the speech-to-text daemon, through its `hyprwhspr.service` user unit and its `hyprwhspr` command.
Its microphone turns to the warning color with a record dot (󰑊) while it records, to an hourglass (󰔟) while it transcribes (only known with hyprwhspr's mic-osd overlay on), to a sleeping sign (󰒲) while its model is unloaded, and is crossed out and dimmed while the service is stopped.
A left click starts a recording, or stops the one going on (hyprwhspr then transcribes it and types the text); while the service is stopped it enables and starts it, and while the model is unloaded it loads it back.
A right click opens a menu whose title has a switch at its right end: off stops and disables the service, which frees the model and the GPU with it and keeps it off after a restart; on enables and starts it again (or reloads the model), so it also comes back with the next session. Below are the state, Start / Stop recording, Cancel recording while it records, and Restart the service (only while it runs or has failed: a stopped service is turned on with the switch, which also enables it).
Disabling the widget (the Layout tab's **Disabled** lane) also stops the watching and the `hyprwhspr` calls.
The hyprwhspr widget is a plugin, [plugins/hyprwhspr](../plugins/hyprwhspr) (see [plugins.md](plugins.md)), turned off from the settings' **Plugins** category. [Hyprwhspr.qml](../plugins/hyprwhspr/Hyprwhspr.qml) runs [hyprwhspr-watch.py](../plugins/hyprwhspr/hyprwhspr-watch.py), which asks systemd about the unit every second and reads the signal files hyprwhspr keeps in `$XDG_RUNTIME_DIR/hyprwhspr` (the ones its Waybar module reads) four times a second.

## Screenshots

The camera button in the middle of the top bar takes a screenshot: a **left click** captures in the mode chosen last, a **right click** opens a menu to choose a mode (the current one is in the accent color), and choosing one remembers it and takes the screenshot at once (after a quarter of a second, so the menu is gone from the picture).
The modes:

- **Screen**: the focused monitor.
- **Rectangle**: draw the area with the mouse ([slurp](https://github.com/emersion/slurp)).
- **Window**: click one of the windows on show on any monitor's workspace.

The last row of the right-click menu, **Annotate with Satty**, switches an annotation step on or off (remembered; ticked and in the accent color when on).
With it on, each screenshot is also opened in [Satty](https://github.com/gabm/satty) once taken, to draw arrows, boxes, text, blur and so on: **Enter** there copies the annotated picture to the clipboard and saves it next to the original as `screenshot-<date>_<time>-edited.png`, then closes Satty (its toolbar has more save options).
The original is kept and copied first, so closing Satty without doing anything leaves you the plain picture; no notification is shown in that case, since Satty announces its own.
It needs `satty`; without it the switch does nothing.

The picture is saved as `~/Pictures/Screenshots/screenshot-<date>_<time>.png` (the folder is created;
the settings panel's General category has a **Screenshot folder** field to change it: click it or press **Enter**, type, **Enter** again to save, **Escape** to cancel;
`~` is your home folder, and anything that isn't an absolute path is refused and puts back the default), copied to the clipboard, and announced with a notification showing it.
Escape while choosing an area cancels.
Screenshots are a plugin, [plugins/screenshot](../plugins/screenshot) (see [plugins.md](plugins.md)); turning it off in the settings' **Plugins** category also takes away the `screenshot` calls your keybindings use. [screenshot.py](../plugins/screenshot/screenshot.py) does the work with `grim`, and [Screenshot.qml](../plugins/screenshot/Screenshot.qml) keeps the mode (the settings `screenshot.mode` and `screenshot.edit`, not in the settings panel; the folder, `screenshot.dir`, is) and answers the IPC calls:

```sh
quickshell -p . ipc call screenshot capture         # in the remembered mode (bind this to a key, e.g. Print)
quickshell -p . ipc call screenshot take window     # in another mode, without remembering it (screen, region or window; the argument is required)
quickshell -p . ipc call screenshot mode region     # remember a mode
quickshell -p . ipc call screenshot edit 1          # annotate with Satty afterwards (0: don't)
quickshell -p . ipc call screenshot dir ~/Shots     # where pictures go (no argument: print it)
```

The button is a bar widget like the others: it can be moved, turned off or given a divider from the settings panel's Bar widgets category.
It is in the middle of the bar by default; a layout saved before it existed doesn't have it until you put it in a pill there (or `settings place screenshot center -1`).
The clipboard copy and the notification are skipped if `wl-copy` or `notify-send` isn't installed.

## Notifications

olShell is a desktop notification server (the `org.freedesktop.Notifications` D-Bus service that `notify-send` and applications talk to), so it takes the place of mako, dunst or swaync: **only one of them can run**.
Stop the other one and keep it from starting again (for swaync: `systemctl --user mask swaync`, since it is started by D-Bus on the first notification, and remove any autostart line for it), otherwise whichever starts first keeps the name and olShell logs "Could not register notification server".

- **Pop-ups** appear on every screen, at the top right by default (the *Notification position* setting puts them in another corner, at the middle of the top or bottom edge or halfway down the left or right one;
  at the top they are under the bar, and the newest is always the one nearest the edge):  the icon (the notification's image, else its application icon), summary, body (basic markup and links work) and one button per action.
  They stay for the *Pop-up duration* setting, or the time the sender asked for; urgent ones stay until closed; a line along the bottom shows the time left, and the timer stops while the pointer is over the pop-up.
  At most *Pop-ups at once* are shown, the others wait their turn.
  **Click** a pop-up to run its default action (if it has one) and put it away into the center; the cross closes it for good.
- **The center** is opened by the bell in the bar (or `ipc call notifications toggle`): every notification received, by application (newest first), in a panel placed like the other panels (the settings' **Panels** category, **Placement** tab, **Notification center**: against the bar's middle by default, on the focused screen), with the time, a cross per notification and per application, and **clear all**.
  Clicking a notification with a default action runs it and closes it.
  **Escape** or a click outside closes it; opening it puts any pop-ups away, since it shows them.
- **The bell** is a bar widget like the others, just before the power button by default (a layout saved before it existed doesn't have it until you drag it into a lane in the settings' Bar widgets Layout tab, or `settings place notifications right`).
  The bell is accent-colored while the center has notifications, and red while one of them is urgent.
  Their number is written to the right of the bell: it goes down only when one is dismissed, not when its pop-up goes away.
  A **middle click** switches *do not disturb* on or off, and a **right click** opens a menu to clear the center or open the notification actions, with a switch at its top right letting notifications pop up, switched off for *do not disturb* (also in the center's header and the settings' Notifications category): the bell is crossed out and no pop-up shows, except for urgent notifications; everything still goes to the center.
- The history is kept in memory: it is lost when the shell restarts. A notification an application replaces (`notify-send -r`) or closes is updated or removed here too.

[services/Notifications.qml](../services/Notifications.qml) is the server and answers the IPC calls; [modules/Notifications/](../modules/Notifications) has the pop-ups, the center and the notification card.

## Power

The power icon at the end of the bar (or `quickshell -p . ipc call power toggle`, to bind to a key) opens a panel attached to the bar under it, like the theme and wallpaper pickers (centered along the focused screen's bar when opened by the IPC call), with six actions on two rows of three: **Lock**, **Suspend** and **Log out** above, **Restart**, **UEFI setup** and **Shut down** below.
**←/→** (or **Tab**) move between them, **↑/↓** switch rows, **Enter** or a click picks one, **Escape** or a click outside closes.
Picking one closes the panel; lock and suspend happen at once, the others ask for confirmation (Enter or **Confirm** runs it, Escape or **Cancel** drops it).
`ipc call power logout`, `restart` and `shutdown` skip the panel and go straight to that confirmation, so a script never powers the machine off unasked.
**Log out** first switches the monitors in HDR (or wide gamut) to plain sRGB, for the rest of the session only (the saved setting stays, and the next session starts in HDR), then ends the session a second later: Hyprland leaves a monitor's HDR signaling set when it exits, and the login screen that follows (SDDM's, on X11) would show in HDR, its colors far too bright. A Hyprland keybinding that ends the session itself skips this.
Logging out is Hyprland's exit; the others are `systemctl reboot` and `systemctl poweroff`.
The panel is [modules/Power/PowerPanel.qml](../modules/Power/PowerPanel.qml), the confirmation [components/PowerConfirmDialog.qml](../modules/Power/PowerConfirmDialog.qml) and the commands are in [config/PowerMenuState.qml](../config/PowerMenuState.qml).

## Lock screen

The padlock icon just before the power icon (or `quickshell -p . ipc call lock lock`, to bind to a key) locks the screen.
It is a Wayland session lock ([modules/Lock/LockScreen.qml](../modules/Lock/LockScreen.qml)): the compositor shows only the lock surfaces, one per monitor, with the time, the date and a password field over the current wallpaper, blurred and slightly darkened (the theme background when there is none), until the password is right.
Type it and press **Enter**; it is checked by PAM against your own login (the `login` stack, [services/Lock.qml](../services/Lock.qml)), so it is the password you log in with.
A wrong one says so and empties the field.
The **Lock screen** category of the settings has **Lock after**: the minutes without keyboard or mouse input before the screen locks by itself, from 1 to 60, or **never** (0); the default is 8 (`lockTimeout` in `config/Settings.json`; `settings set lockTimeout 5`).
Anything that inhibits idling (a video playing, for one) holds the timer off.
So does a fullscreen focused window while **Stay awake in fullscreen** is on (the default; `lockStayAwakeFullscreen`): games, played with a gamepad, give no input the compositor counts and seldom inhibit idling themselves.
The shell then inhibits idling itself, so an idle daemon such as hypridle doesn't blank the screen either.
`ipc call lock status` prints 1 while the screen is locked, else 0.
There is no unlock call, on purpose.

Reloading the shell (saving a file while developing it) while the screen is locked breaks the lock, and Hyprland then shows a lock-crashed message.
To get out, switch to a text console (Ctrl+Alt+F3), log in, and run `hyprctl --instance 0 'keyword misc:allow_session_lock_restore 1'` then `hyprctl --instance 0 dispatch exec hyprlock` (Hyprland's hyprlock takes the lock over and unlocks with your password);
or set `misc:allow_session_lock_restore = true` in your Hyprland config beforehand, so that starting the shell again is enough.

## Login screen (SDDM)

The settings' **Login screen** category picks the theme of SDDM, the login screen shown before the session starts. It shows the themes installed in SDDM's theme folder (`/usr/share/sddm/themes`) as a grid of their screenshots (the `Screenshot` of each one's `metadata.desktop`), under their names, the one in use with an **In use** badge: a click (or ←/→ on the row) picks one, outlined in the accent color. The list is read again each time the settings panel opens, so a theme just installed is offered.
The eye button in a screenshot's corner opens that theme in SDDM's greeter in test mode, without logging out (logging in and the power buttons do nothing there): fullscreen on the focused monitor, as at login (a Hyprland rule the shell sets as it opens: a theme may size itself to the screen rather than to its window, SphinxOS does, and a smaller window would crop it), which acts as a panel: Hyprland runs in a submap of its own meanwhile, `olshell-preview`, whose only binds are Super+Q (closing the preview) and Escape (leaving the submap, which closes the preview), so every other keybinding, Super+drag moving or resizing a window included, does nothing until it closes (a shell that stopped with the preview open leaves the submap when it next starts, and Escape leaves it without the shell), the greeter stays the active window (so Super+Q closes the preview rather than a window behind it), the settings panel hides while it is open, Escape or Super+Q close it, and the settings come back as they were; opening another panel closes it too, leaving the settings closed. The keys go to the shell meanwhile, not the greeter. Opening another theme's preview replaces it: `sddm-greeter-qt6` for a Qt 6 theme, `sddm-greeter` for a Qt 5 one, after the theme's `QtVersion`. Each time the list is read, every theme is checked (all at once, in about a second): its main QML file and the greeter for its Qt version must exist, and the greeter must load it, without a window, without falling back to SDDM's embedded theme. Under the grid, the picked theme shows what the check found: why it wouldn't show at login, then the errors and warnings its QML logs (an error doesn't keep a theme from showing: SDDM shows it without the part that failed, a virtual keyboard whose module isn't installed, say). The picked theme has an **Apply** button (Enter does the same) unless it is the one in use, it is still being checked, or the check found it wouldn't show (it can still be previewed); Apply makes it the login screen's through `pkexec`, which asks for the administrator password (in the shell's own authentication dialog, see below).
It is a system setting rather than one of the shell's: it isn't saved in `Settings.json`, so profiles and the category's Reset leave it alone. [scripts/sddm-theme.py](../scripts/sddm-theme.py) reads it after SDDM's order (`/usr/lib/sddm/sddm.conf.d`, `/etc/sddm.conf.d`, then `/etc/sddm.conf`, the last value winning) and writes `[Theme] Current` in `/etc/sddm.conf`, keeping its other lines, after copying it once to `/etc/sddm.conf.olshell.bak`. With SDDM's autologin on, the login screen only shows after logging out.
**Your own themes** live in `~/.local/share/olShell/sddm-themes` (one folder each, with its `metadata.desktop`), outside this repository, and the grid shows them with the system's (one with the id of a system theme stands for it). They are checked and previewed from there, but SDDM can't read your home folder at login, so **Apply** first copies the theme into SDDM's theme folder (its files root's, but for a `data/` folder, yours), then selects it; once your copy has changed, the theme in use has an **Update** button in place of its badge, which copies it again. Your themes, but the one in use, also have a remove button (bottom right of their screenshot), which deletes the theme's copy in SDDM's theme folder, asking for the administrator password, and once that is done your folder, without asking again: the password is the confirmation, asked even for a theme never applied (which has no copy). The system's themes can't be removed from here. **The olShell theme** (`~/.local/share/olShell/sddm-themes/olshell`) is the lock screen as a login screen: the main monitor's wallpaper, blurred and darkened a little, the time, the date, a welcome to the user with their login name under it, and the password field, in the shell's colors, font and corner radius, with the session picker (bottom left) and the suspend, restart and shut down buttons SDDM allows (bottom right). SDDM can't read your settings either, so the shell writes what it shows into its `data/` folder whenever it changes, in your copy and in the installed one, without a password: the wallpaper (`data/wallpaper`, also its screenshot in the grid) and `data/theme.conf` (the colors, the font, the radius, the time and date formats and the texts, in the shell's language).
Over IPC, `quickshell -p . ipc call loginScreen list` lists the themes, and `preview <theme>` and `apply <theme>` do what the eye button and **Apply** do.

## Authentication (polkit)

The shell is the session's polkit authentication agent ([services/Polkit.qml](../services/Polkit.qml), through Quickshell's Polkit module): when an application asks for administrator rights (`pkexec`, a package manager or a system settings window), a dialog ([modules/Polkit/PolkitDialog.qml](../modules/Polkit/PolkitDialog.qml)) shows over the dimmed screen with the application's icon, what it wants to do, who authenticates (a choice when several administrators can) and a password field.
**Enter** or **Authenticate** sends the password; a wrong one says so and empties the field for another try.
A panel open when the dialog appears (the settings, applying a login screen theme, say) steps aside while it is up, and comes back as it was once the request is over.
**Escape**, **Cancel** or a click outside refuses the request. polkit accepts a single agent per session, so no other one (polkit-gnome, polkit-kde-agent...) may be started with Hyprland; while the shell isn't running, nothing can ask for the password and those requests fail.

## Lock keys OSD

Switching Caps Lock or Num Lock on or off briefly shows a popup at the bottom of the screen, where the volume OSD appears by default (the settings panel's **OSD** category places them all at once in its General tab, or each in its own tab with **Same as every OSD** unticked), with the key's icon and its new state (accent-colored when on).
The state isn't announced at startup, only on changes.

[services/LockKeys.qml](../services/LockKeys.qml) runs [scripts/lock-keys-watch.py](../scripts/lock-keys-watch.py), which polls the lock LEDs the kernel exposes in `/sys/class/leds/*::capslock` and `*::numlock` (ten times a second, from one process) and reports each change.
A lock counts as on when any keyboard's LED is on, and keyboards plugged in later are picked up.
This works on any compositor but needs those LEDs to exist, which is the case for ordinary keyboards.
