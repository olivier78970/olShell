## Widget click actions

The CPU, RAM, storage, Gmail (a plugin), network-speed, network connection, Bluetooth, printer, volume and window title (a plugin, [plugins/activeWindow](../plugins/activeWindow), turned off from the settings' **Plugins** category) widgets are *configurable*: a left click runs a command you choose, and a right click opens a dropdown menu where the widget has one (the connection, Bluetooth, printer and volume widgets). The other widgets (the panel buttons, the clock, the tray, the screenshot, zoom and lock buttons...) have a fixed action.
Every widget follows the same rules: a left click runs its action (opens its application or panel, or does its one job: locking, a screenshot...), a middle click, where there is one, runs an alternative action (another application or panel, or a toggle such as do not disturb), a right click, where there is one, opens a menu, and hovering may show a popup; the wheel adjusts the volume or the zoom.
In the settings' **Bar widgets** category, the **Widgets** tab lists each of them (**CPU**, **RAM**, **Disk**, **Gmail**, **Network**, **Network connection**, **Bluetooth**, **Printer**, **Volume**, **Window title**) and shows the click action under the picked one: the command (a program and its arguments, run without a shell; empty does nothing) a **run it in a terminal** check box and an **open its window floating, in the middle of the screen** check box (on for the terminal commands, off for the others; Hyprland sizes that window like the terminal ones, 60% × 70% of the monitor). The defaults are `btop` (CPU, RAM, network speed, in a terminal), `gdu --no-cross /` (storage, in a terminal: it stays on the filesystem of `/`), nothing for Gmail (a click then opens Gmail in the browser), `nm-connection-editor` (network connection), `blueman-manager` (Bluetooth), `pavucontrol` (volume) and nothing (window title).
A command `webapp:<name>` (e.g. `webapp:Gmail`, the name in any case) opens that [web app](#web-apps) instead, or switches to its window when it is open; the terminal and floating check boxes don't apply to it and are greyed out (a name no web app has does nothing, or for the Gmail widget opens Gmail in the browser).
Typing `webapp:` in the field opens a list of the web apps whose names contain what follows: Up/Down move through it, Enter or a click picks one, Tab only fills it in.
A command that runs in a terminal runs in the **Terminal** of the settings' **Default apps** (see [Default apps](#default-apps)), alacritty by default, a plain terminal with its own colors. With the floating option on, its window (or the application's own window) opens the way the launcher opens a terminal application, through [services/TerminalApps.qml](../services/TerminalApps.qml): floating and centered on the focused monitor (60% × 70% of it by default). With it off, the command is started as it is, by [services/WidgetActions.qml](../services/WidgetActions.qml), and Hyprland places the window as it would any other.
While the application is open, a click switches to its window instead of starting another one: a terminal one has a window class of its own (`quickshell-cpu`, `quickshell-disk`...), and for the others the program's name must be the window's class (it is for `blueman-manager`, `nm-connection-editor` and `pavucontrol`); an application with another class is started again on each click.

## Audio mixer

Clicking the volume widget runs its [click action](#widget-click-actions), [pavucontrol](https://freedesktop.org/software/pulseaudio/pavucontrol/) by default (a click while it is open switches to its window); a middle click mutes or unmutes the output (the OSD shows it), and a right click opens a menu to mute or unmute it or open the volume mixer.
It's an ordinary window of its own, in the shell's colors through the olShell GTK theme (see [GTK](theming.md#gtk)).
Scrolling over the volume widget adjusts the volume.

## Launcher

The apps icon in the middle of the bar, or `quickshell -p . ipc call launcher toggle` (bind it to a key), opens a search box over the installed applications (their `.desktop` entries;
one that runs in a terminal, such as yazi or htop, opens in the **Terminal** of the settings' **Default apps** (see [Default apps](#default-apps)), alacritty by default, in a floating window centered on the focused monitor, sized by `appTerminalWidth` and `appTerminalHeight` in [config/Apps.qml](../config/Apps.qml)).
Type to filter: matches names first (exact, prefix, word prefix, anywhere), then generic name, keywords, category and description, and finally letters in order (`ffx` finds Firefox).
The tabs show their icon only, their name in a tooltip on hover. As an application grid (the **Application grid** setting, `launcher toggleGrid` or the dock's grid button), the launcher opens on the applications and hides the tabs.
**Tab / Shift+Tab** switch tabs (keeping what you typed; so do **Alt+1…6** and a click); **↑/↓**, **Ctrl+N / Ctrl+P** (or **Ctrl+J / Ctrl+K**) and **Page Up / Down** move the selection, **Enter** launches it, **Escape** or a click outside closes.
Hovering moves the selection too and a click launches; resting the pointer on an entry for half a second shows a tooltip with the real process name (e.g.
"Fichiers" → `nautilus`), its full command and its desktop-entry id.
With an empty search the list is alphabetical, after the applications (and games) last opened from the launcher, the latest first and selected, so **Enter** opens it again;
how many is the **History length** setting of the **Launcher** category (`launcherHistory`, 0 to 10, 3 by default;
0 turns it off), and the history is remembered across restarts (`config/LauncherState.json`).
The **All** tab groups what it finds under headings: the best applications, then the best games (the Games tab's, left out of its applications), web apps, files and the web; with an empty search, the ones last opened under **Recently opened**, then every other application, then every other game.
The web tab opens what you typed if it looks like an address, then offers a search with each web search engine set in the settings' **Launcher** category, in their order: by default the default browser's own default engine, then YouTube and Wikipedia; the web section of the All tab has the same.
The **Web apps** tab lists the web apps switched on in the settings' **Web apps** category (see [Web apps](#web-apps)), in their order, with their site's icon; typing filters them by name, then address.
Enter opens one, or switches to its window when it is already open.
There each engine has a row with a check box (offered or not), its name and its address (click one, or press **Enter** on it, to type in it;
**Enter** saves, **Escape** cancels;
an address must start with `http://` or `https://` and have `%s` where the search goes, or the field stays open), ‹ › arrows to move it and a bin to remove it;
on the keys, **←/→** move between these and **Shift+←/→** move the engine.
**Add** (the row under them) adds one and starts typing its name.
The browser's engine can be turned off and moved but not removed; its row names the engine found.
The list is `launcherEngines` in `config/Settings.json`, and from a script: `settings engines` (prints it as JSON), `settings addEngine <name> <url>`, `settings removeEngine <index>`, `settings moveEngine <index> <steps>` and `settings engineOn <index> <1|0>` (index from 0, in the list's order).
The apps added to the themed apps (settings' **Theme** category) go the same way: `settings matugenApps` (prints them as JSON), `settings addMatugenApp <name> <template> <output> <command>` (`""` for no command), `settings removeMatugenApp <index>` and `settings matugenAppOn <index> <1|0>`.
The apps with an opacity of their own (Appearance's **App opacity** tab) too: `settings appOpacities` (prints them as JSON), `settings setAppOpacity <class> <focused> <not focused>` (Hyprland's window class, opacities from 0.1 to 1;
adds the app if it has none yet) and `settings linkAppOpacity <class> <focused 1|0> <not focused 1|0>` (follow the general window opacity, or not) and `settings removeAppOpacity <class>`.
The browser's default engine is read from the browser's profile each time the launcher opens by [scripts/default-search-engine.py](../scripts/default-search-engine.py), for Firefox and the browsers built on it (Zen, LibreWolf, Floorp, Waterfox) and for the Chromium-based ones.
When it can't be read (another browser, or a built-in engine the script doesn't know), DuckDuckGo is used in its place (`webSearchFallback` in [config/Apps.qml](../config/Apps.qml)).
The **Games** tab lists only the applications in the Game category (`Categories=Game;` in their desktop entry): the games' shortcuts made by Faugus, Heroic or Steam, and other games installed as applications; a game without a desktop entry doesn't show.
The launchers and tools that put themselves in that category too (Steam, Heroic, Faugus, GOverlay) are left out: `notGames` in [config/Apps.qml](../config/Apps.qml), by desktop entry id (the file name without `.desktop`), lists them.
The settings panel's **Launcher** category sets the tab it opens on (`launcherTab`) how many results it shows at once at most (`launcherResults`, 3 to 20; the rest scroll) and how many recently opened applications it lists first (`launcherHistory`).
The launcher is as tall as the results it shows, up to that many, and its top stays put as it grows and shrinks.

## Dock

The dock is a pill along an edge of the main monitor, of every monitor or of the focused one, following the focus (**Monitors**), listing every open application or only those with a window on its monitor (**Applications**), as long as its icons or as its whole edge (**Size**) (the bottom, or the edge picked in **Dock position**, never the bar's, or a corner, at that end of the top or bottom edge, or, vertical, of the left or right edge; on the left or right edge its icons are in a column), shown while **Show the dock** is on (Settings, Dock). Its first button opens the launcher as an icon grid (a middle click opens it as the settings say); it's there while **Show the app grid button** is on and the launcher widget is enabled. After a thin line come the **pinned applications** (Settings, Dock, Pinned applications), in their order, open or not, a thin line, and an icon for each other open application, in the order they opened, its windows gathered with a dot for each on the screen edge's side (up to three), in the accent color while one of them has the focus. A click on a pinned application that isn't open starts it. A click on an open one focuses its window, going to its workspace, and leaves the pointer on the dock; clicked again while it has the focus, it goes to the application's next window. A middle click opens a new window of the application, a web app's too. With **Applications** on **This monitor's**, a click on a web app that is only open on another monitor opens a new window of it rather than switching to the other one, so each monitor can have its own. A right click opens its menu, titled with the application's name and, with no gap set, flush with the dock, curving out of it as the bar's menus do with curved joins on (past an end of the dock, the curve runs from the menu into the dock's end, and the dock's corner under the menu is squared off), once the hovered icon has shrunk back from its zoom (the icons stay unzoomed while it's open): its open windows by title when it has two or more (those the dock counts, the focused one marked; a click switches to it), then **New window** (a new window of it, as a middle click opens; for a web app too), **Pin to the dock** for one that isn't pinned (not for one without a desktop entry, which couldn't be started again), **Unpin from the dock** for one that is, and **Close** while it has windows (those the dock counts, so only this monitor's with **Applications** on **This monitor's**; each application may still ask before closing, as with the close shortcut); a click elsewhere than the menu and the dock closes it, and while auto-hiding, the pointer away from both for the hide delay closes it and hides the dock. Drag an icon along the dock to move it: a pinned application moves among the pinned ones, and an open application that isn't pinned dropped among them (or right after the last one) is pinned there; the other icons make room as it moves, and a drop where it started changes nothing. With **Over the windows** on, the dock floats over the windows, which keep the whole screen (and with auto-hide, it comes back over them without moving them). Otherwise windows keep clear of the dock, as they do of the bar, unless **Auto-hide the dock** is on: it then hides exactly as the bar does, sliding off the screen and fading once the pointer has been away from it for the **Hide delay**, the windows taking its room, and coming back as soon as the pointer is at the edge it stands against (anywhere along it), the windows making room again. The pointer resting on the dock or at that edge keeps it shown. A panel opening (the launcher, the settings...) or a bar widget's menu hides it, and it stays hidden while the panel or menu is open.

A web app's window (see [Web apps](#web-apps)) gets an icon of its own, its site's favicon, rather than joining its browser's; it can be pinned like an application (its menu, or dragged among the pinned ones), and a click on it pinned and closed opens the web app. Like the web apps widget, the dock only knows the windows opened since the shell last started.
From a script: `settings dockPinned` (prints the pinned applications' desktop entry ids as JSON, a web app's as `webapp:` and its address), `settings pinDockApp <id>`, `settings unpinDockApp <id>` and `settings moveDockPinned <index> <steps>`.

## App switcher

`quickshell -p . ipc call switcher toggle` opens a panel listing Hyprland's open windows, the most recently focused first, each with its icon, title, app and workspace, and the previously focused one selected.
**↑/↓**, **Tab / Shift+Tab** (or **←/→**) move the selection, **Enter** or a click switches to the window (on its workspace), **Escape** or a click outside closes.
It is placed like the other panels (the settings' **Panels** category, `switcherPlacement`), and lists the windows in a column of rows or side by side as cards, each a large icon (or a live picture of the window) with the title and, a line each, the app and workspace under it (on a card the title wraps onto two lines before it's cut).
The **App switcher** tab of that category sets its direction, which windows it lists (all, the focused workspace's or the focused screen's), whether it gathers them by app (the key above Tab, ² on a French keyboard, then goes through the selected app's windows), what it shows with each window (title, app, workspace), its icon size, how many windows show at once before it scrolls, whether releasing the shortcut switches, and the pictures (see the table above).

Bound to a shortcut in the Hyprland config, e.g. `hl.bind("SUPER + TAB", hl.dsp.exec_cmd("qs ipc call switcher toggle"))`, it works like Alt+Tab with that shortcut, whatever it is: it finds the shortcut in the config each time it opens (with [scripts/list-shortcuts.py](../scripts/list-shortcuts.py)), then pressing it again while holding its modifier moves on (with **Shift** added, back), and releasing the modifier switches to the selected window.
So `toggle` only closes it when its shortcut has no modifier; otherwise **Escape** does, or `switcher close`.

`switcher next` and `switcher prev` step the same way (the first opens it on the previously focused window, the second on the last one), for binds of your own; releasing Super, Alt or Ctrl switches then, or the `toggle` shortcut's modifiers once it is known.
The panel only sees that release once it has the keyboard, so a very quick press can be over before it does: bind `switcher confirm`, which switches to the selected window, to the modifier's release in Hyprland too.

## Keyboard shortcuts

`quickshell -p . ipc call shortcuts toggle` (bind it to a key) opens a panel centered on the screen listing the shortcuts of the Hyprland config that use the **Super** key, keyboard and mouse (media keys, Print Screen and other keys without Super are left out), grouped (applications, shell, windows, workspaces) and described in the shell's language: "Go to workspace 1", "Open the launcher" for a shell IPC call, "Open zen-browser" with its full command under it.
Type to filter (keys, description or command); **↑/↓** and **Page Up / Down** scroll, **Escape** or a click outside closes.
A bind's own `description` option, if it has one, is shown instead.

A Lua config binds each shortcut to a Lua function, so Hyprland itself (`hyprctl binds`) only knows its keys: [scripts/list-shortcuts.py](../scripts/list-shortcuts.py) reads what they do from the config's `hl.bind(...)` calls instead, each time the panel opens, following its `require(...)`s and resolving its string variables (`terminal`, `mainMod`...).
Binds it can't read (built in a loop, say) are counted against Hyprland's own list of Super binds, and the panel says how many are missing.

## Emoji

The emoji button (󰞅), in the middle of the bar by default, or `quickshell -p . ipc call emoji toggle` (bind it to a key) opens a panel with every emoji, by Unicode's groups: smileys, people, animals, food, travel, activities, objects, symbols and flags, one tab each, plus a **Recent** tab of the emoji copied since the shell started.
Click an emoji, or select it and press **Enter**, to copy it to the clipboard and close the panel. Type to search every group by the emoji's names and keywords in English, French and Spanish at once (all the words typed must match, accents don't count: `heart`, `coeur` and `corazón` all find ❤️), each emoji being named in the shell's language; the arrows move the selection, **Tab** and **Shift+Tab** change group, **Escape** or a click outside closes.
`emoji copy "<emoji>"` copies one the same way, and `emoji recent` lists the recent ones as JSON.

The emoji panel is a plugin, [plugins/emoji](../plugins/emoji), turned off with everything it adds from the settings' **Plugins** category (see [plugins.md](plugins.md)). The list is [plugins/emoji/emoji.tsv](../plugins/emoji/emoji.tsv), with a name and keywords column per language, made by `.claude/scripts/emoji-data.py` from Unicode's `emoji-test.txt` (Emoji 16.0, without the skin-tone variants) and CLDR's translated names and keywords (an emoji CLDR doesn't translate keeps its English name); the emoji are drawn by the system's emoji font (Noto Color Emoji, `noto-fonts-emoji`).

## Web apps

The web apps widget (a globe, first on the left of the bar) opens the launcher on its **Web apps** tab, and a right click opens a menu of web apps, each with its site's icon: sites that each open in a window of their own.
They are opened with the **Command** at the top of the **Web apps** settings, `%s` in it standing for the address (added at the end without one): by default `zen-browser -P webapp --new-window %s`, Zen browser's `webapp` profile, kept apart from the everyday profile with its own logins and add-ons (`chromium --app=%s` would open them as Chromium app windows instead).
The command is split into words as a shell would (quotes group words) but run without one.
In the menu, a dot after a web app's name means its window is open.
Clicking a web app whose window is still open switches to that window (on its workspace) instead of opening it again: the first window that opens in the 15 seconds after a web app is launched is taken as its own, until it is closed.
Windows opened before the shell last started aren't known, so the next click opens a new one.
The launcher's **Web apps** tab lists them too.
They are managed in the **Web apps** category of the settings, where they are added, named, given their address, ordered, switched off (left out of the menu) and removed.
The button before a web app's arrows (󰖲, highlighted when on) makes it open in a floating window, centered and sized like a floating terminal application, wherever it is opened from (the widget, its menu, the launcher, a click action, IPC).
The icon is the site's favicon (the largest one its page names, else its `/favicon.ico`), found by [scripts/favicon.py](../scripts/favicon.py) when a web app is added or its address changes, and kept per site in `~/.cache/olShell/favicons` (delete a file there to have it looked for again at the next start;
a site with none is looked for again at each start).
With the default command, the profile has to exist: create it once with `zen-browser -P` (the profile manager) and name it `webapp`.
Over IPC, `quickshell -p . ipc call webApps open <name>` opens one by name (bind it to a key) and `webApps list` prints them as JSON, with whether each one's window is open.

## Default apps

The settings' **Default apps** category picks the application of each kind the system opens things with: the web browser, the mail client, the file manager, the text editor, the terminal, the image viewer, the video player, the music player, the PDF viewer, the archive manager and the torrent client.
Each one is a dropdown of the installed applications of that kind: those whose desktop entry opens the kind's main types (web links for the browser, folders for the file manager, `text/plain` for the text editor...), or is in its category (`TextEditor` for Visual Studio Code, which lists no text types).
The shell makes them the system's defaults at startup and whenever one changes, through [scripts/default-apps.py](../scripts/default-apps.py), which holds the MIME types of each kind: it sets each of them in `[Default Applications]` of `~/.config/mimeapps.list` (what `xdg-open`, `gio open` and the applications follow), keeping the file's other lines, and writes the file only when something changes. A default changed elsewhere (in a file manager's "Open with", or with `xdg-mime`) is put back to the settings' one at the next start.
The terminal has no MIME type: it is the first line of `~/.config/xdg-terminals.list` (read by `xdg-terminal-exec`), and the terminal the shell runs terminal applications and the widgets' terminal actions in. Only the terminals the shell knows how to start are offered (alacritty, kitty, foot, ghostty and wezterm, in `terminals` in [config/Apps.qml](../config/Apps.qml), with the options each takes).
The mail client can also be a web app whose site composes a mail from a `mailto:` link (Gmail and Outlook, in `webMailCompose` in [config/Apps.qml](../config/Apps.qml)), listed as "Gmail (web app)"; by default it is the web app named Gmail. The shell then writes a desktop entry, `~/.local/share/applications/olshell-webapp-mail.desktop`, that hands the link to the running shell (`quickshell -p . ipc call defaultApps openMail <web app> <mailto: link>`), which opens the web app on the new mail; with no shell running, the mail opens in the browser. Without a web app of that name, the mail client is left as it is.
A saved application that isn't installed any more is marked "not installed" and left out of the system's defaults.

## Clock popup

Clicking the clock opens a popup (a click on the clock again, anywhere outside the popup, or **Escape** closes it;
**Tab / Shift+Tab** switch tabs), placed like the other panels (the settings' **Panels** category, **Placement** tab, **Clock**: against the bar's middle by default, on the screen of the clock clicked), with a tab bar: **Agenda** (the default tab: a month calendar, weeks starting on Monday with ISO week numbers;
the arrows browse months, "Aujourd'hui" jumps back, today is highlighted;
no events yet) **Performances** (see the next section) and **Media**: a card for every app that speaks MPRIS, one under another in the order they appeared (scrolling past a few) (music and video players, browsers...), with the track's cover, title, artist and album, its progress with the elapsed and total times (click or drag the bar to seek, when the app allows it;
a browser often doesn't give the track's length, e.g. Firefox and Zen for YouTube, and the bar then stays empty with dashes for the times;
when it gives it at the start of a track and drops it part way through, as they do for some YouTube videos, the bar carries on from what it last gave, counting the time itself while the track plays, without seeking), shuffle, previous, play/pause, next and repeat (off, the playlist, the track;
shuffle and repeat only when the app supports them), the app's own volume (when it has one;
click its icon to mute the app, and again to give it back its volume), and a button bringing the app to the front;
a browser is a single app, showing whichever of its tabs it treats as its active media. playerctld, which only stands in for the others, is left out.
And **Weather**: the conditions now (icon, temperature, what it's like, the felt temperature, humidity and wind, with the place and the time it was fetched), the next 12 hours, and the next 7 days, each with its chance of rain and its low and high placed on a bar spanning the week's range, colored from the low's temperature to the high's (blue below 0 °C, then cyan, green, yellow and orange, red above 32 °C).
It comes from [Open-Meteo](https://open-meteo.com) (free, no key), in the unit and for the place set in the settings (**Panels**, **Clock** tab), fetched every half hour while the tab is on and again when the unit or the place changes; if it fails, the tab says why and has a **Retry** button.
`quickshell -p . ipc call weather now` prints it as JSON, `weather refresh` fetches it again.
The Weather tab is a plugin, [plugins/weather](../plugins/weather) (see [plugins.md](plugins.md#a-tab-of-the-clock-panel), the example of a clock panel tab), turned off with its service and calls from the settings' **Plugins** category; its settings are keyed `weather.showTab`, `weather.unit` and `weather.location`.
And **Clocks**: the local time, large, by an analog clock with a seconds hand and today's date, then a card for each place set in the settings (**Panels**, **Clock** tab), one to a row: an analog clock, the place, its time with a sun or a moon (day from 6 to 20 o'clock), and as pills whether it's today, tomorrow or yesterday there and how far ahead or behind it is, with its time zone's abbreviation;
a card is tinted warm by day and deep blue by night;
with no place yet, the local time shows alone, with a button opening those settings.
The shell's JavaScript can't convert between time zones, so [timezones.py](../plugins/worldClocks/timezones.py) gives each zone's offset (from the system's time zone data, daylight saving time included), asked again every ten minutes.
From a script: `worldClocks list` (prints them as JSON), `worldClocks add <name>`, `worldClocks remove <index>` and `worldClocks move <index> <steps>`.

Only the **Agenda** is part of the clock panel itself: **Performances**, **Media**, **Weather** and **Clocks** are plugins ([plugins/performance](../plugins/performance), [plugins/media](../plugins/media), [plugins/weather](../plugins/weather), [plugins/worldClocks](../plugins/worldClocks)), each turned off with everything it adds from the settings' **Plugins** category, and more tabs can come from other plugins (see [plugins.md](plugins.md#a-tab-of-the-clock-panel)). Their check boxes in the **Tabs** row are their settings `performance.showTab`, `media.showTab`, `weather.showTab` and `worldClocks.showTab`, and the places are `worldClocks.places`.
The popup is as wide as its tab bar needs (520 px at least) and as tall as the tab being shown.
To add a feature, append an entry to `tabs` and a page to the `StackLayout` in [ClockPanel.qml](../modules/Clock/ClockPanel.qml).

## Wallpapers

The picker lists images from the folders of the "Wallpaper folders" setting (by default `~/Pictures/wallpapers/`). Under the carousel it shows the copyright text of the selected picture and a button opening its link when a `<name>.json` description sits next to it (the Bing pictures' `bing-<date>.json`, see "Bing wallpapers" in the Settings table). With the Bing wallpapers setting on, a button applies the picture of the day, the picture with the most recent date in its name in the Bing folder: the carousel moves to it and the monitor remembers `pod` instead of the file, so at startup, and when a newer picture is downloaded, it shows the newest one. Any other picture is remembered by its file name.
Both locations, and the config directory root (`$XDG_CONFIG_HOME`), are set in [config/Paths.qml](../config/Paths.qml).

The pictures are shown in a carousel: by default the selected one large and in front, three on each side stacked behind it, overlapping, turned slightly toward it, smaller and darker the further they are, sliding into place as you browse.
The **Wallpaper** category of the settings changes its style (a cover flow, a gentle tilt, a flat fan, a fanned deck of cards, or side by side) and how many wallpapers show on each side.
Left/Right or the mouse wheel browse without changing anything; **Enter**, clicking a picture, "Image du jour" or "Aléatoire" (top right, next to it: a random wallpaper other than the one in use) applies it (awww sets it, matugen regenerates the palette).
**Escape** or a click outside closes the panel.

A wallpaper is applied to the focused monitor only (awww's `--outputs`), and remembered per monitor in `config/ThemeState.json`, so each monitor gets its own back at startup; the theme colors follow the main monitor's wallpaper, and a monitor without its own (one connected since) shows the main monitor's; the lock screen shows each screen's own. Applying goes through [scripts/apply-wallpaper.py](../scripts/apply-wallpaper.py), which runs `awww img`. awww draws nothing unless its daemon (`awww-daemon`) is running, so the script starts it, detached from the shell, when it isn't, which means nothing has to start it at login: the shell applies the last wallpaper (the one remembered in `config/ThemeState.json`) as soon as it starts, so the wallpaper is back at login (the `applyLast` IPC call does the same on demand, see [IPC](ipc.md#ipc));
the shell no longer uses waypaper, so waypaper's own config is not updated and `waypaper --restore` would restore an older image.
The transition's type and duration (a 2 s fade by default) are [settings](settings.md#settings); the image fill and the transition's smoothness are the `wallpaperOptions` of [config/Apps.qml](../config/Apps.qml), any `awww img` options.

## Zoom

The magnifier icon in the bar zooms the whole screen through Hyprland's own `cursor:zoom_factor`, around the pointer.
The wheel over the icon zooms in and out, a click zooms back out, and while zoomed the factor shows next to the icon and in an OSD.
In the settings' **Bar widgets** category, its **Zoom** tab sets the maximum zoom, the zoom step (one wheel notch, or one `zoomIn` / `zoomOut` call) and **Block apps while zoomed**: the screen is then look-only, the apps underneath don't react to the pointer or keys (the wheel zooms, a click or Escape zooms out, Hyprland's own keybinds still work).
It can be driven from Hyprland keybinds with the `zoom` calls of [IPC](ipc.md).
Zoom is a plugin, [plugins/zoom](../plugins/zoom) (see [plugins.md](plugins.md)), turned off with its OSD and calls from the settings' **Plugins** category; its settings are keyed `zoom.max`, `zoom.step` and `zoom.blocksInput`.

