## Settings

The gear icon in the left part of the bar, or `quickshell -p . ipc call settings toggle` (bind it to a key), opens a settings panel where the look of the shell can be adjusted live; every change applies immediately and is remembered in `config/Settings.json` (git-ignored; the language is remembered as before).
The fields holding a file or a folder (the wallpaper folders, the agent's working folder, the chat AI's folders, a plugin to install, the screenshot folder, the cube's pictures) end with a folder button opening the system file picker (the desktop portal's, else zenity's); the settings panel hides while it is open. For a list of folders, the folder picked is added to the list. A cross before the button empties the field (a folder that can't be empty, like the agent's working folder or the screenshot folder, goes back to its default instead, and shows no cross while it holds its default).

The settings, with their range:

| Category | Setting | Range | Default |
|---|---|---|---|
| Appearance | Widget radius | 0 – 30 px | 5 |
| Appearance | Widget opacity | 0 – 100 % (fades pill backgrounds only, not their text/icons; the bar's pills only in the Individual widgets style) | 90 % |
| Appearance | Widget spacing | 0 – 40 px | 15 |
| Appearance | Border width | 0 – 6 px | 2 |
| Appearance | Screen frame (a band of the bar's color, with its border, along every edge of each screen, this thick; on the bar's side it starts past the bar and the gap between elements, where an attached panel starts, or at the screen's edge while the bar auto-hides; with no gap it joins the bar like an attached panel, the bar's corners against it squared and, with curved joins on, curves (by the borders radius) from the frame into the bar's ends where the bar's margins leave room; windows keep clear of it, and the panels placed against a screen edge (left or right halfway down, or against the edge opposite the bar) stand off it as attached panels do off the bar: the gap between elements away, or with none flush, squared against it and with curved joins on curving from it; panels are placed and sized within the area inside it, the centered ones centered in it, and the notification pop-ups not drawn in the bar stand off it too; its inner corners are rounded by the borders radius) | Off, 1 – 60 px | Off |
| Appearance | Frame on the bar's side (the frame's band past the bar, which the panels, menus and notification pop-ups attached to the bar then open from as they would from the bar: the gap between elements away from it, or with none flush, squared against it and with curved joins on curving from it; off, it runs along the three other edges only, its side bands up to the bar's edge plus the gap, joining the bar there like an attached panel: square, or with curved joins on and no gap, curving into it by the borders radius, and from the band's end into the bar's end where the bar's margin there is narrower than the frame; greyed out with no frame) | check box | on |
| Appearance | Curve radius (of the curved joins between the bar and what's attached to it, between the dock and an icon's menu, and between a submenu and its menu; only with curved joins on, no gap and no border) | 0 – 60 px | 5 |
| Appearance | Same as the widget radius (the curves follow the widget radius above, instead of their own) | check box | on |
| Animations (General tab) | Animate (the auto-hiding bar sliding in and out; the bar widgets' popups and menus, and the panels attached to the bar, slide out from under the bar, or from under their menu, and fade in; the other panels fade in while growing from slightly smaller; all go back the same way as they close; the wallpaper and theme cards slide to the next one and the hovered card grows; off, they snap) | check box | on |
| Animations (General tab) | Animation duration (only while animating) | 50 – 600 ms | 160 ms |
| Animations (Hyprland tab) | Animate windows and workspaces (Hyprland's own animations on or off) | check box | on |
| Animations (Hyprland tab) | Duration: a multiplier on the duration of every animation the Hyprland config sets (×2 makes them last twice as long, ×0.5 half as long; ×1 leaves the config's) | ×0.25 – ×4 | ×1 |
| Animations (Hyprland tab) | Same as the shell's animation duration (every Hyprland animation then takes the General tab's animation duration; the multiplier above has no effect) | check box | off |
| Animations (Hyprland tab) | Windows opening and closing, and Switching workspaces: the style of those animations, or the Hyprland config's | As in the Hyprland config / Pop in / Slide / Grow from a line, and As in the Hyprland config / Slide / Slide vertically / Fade / Slide and fade / Slide vertically and fade | As in the Hyprland config |
| Appearance (Blur tab) | Blur: radius, passes, vibrancy, contrast, brightness, noise, and x-ray (blur only the wallpaper, not the windows behind; for the shell's surfaces through its layer rule, since Hyprland's own option only reaches floating windows). Hyprland's own blur options (`decoration.blur`), set live while the blur is on (greyed out while it's off; turning the blur off disables Hyprland's blur for the windows too); they are global, so transparent windows get them too, and they replace the Hyprland config's values while the shell runs | 1 – 20 px / 1 – 8 / 0 – 100 % / 0 – 200 % / 0 – 200 % / 0 – 20 % / on or off | 3 px / 3 / 17 % / 89 % / 100 % / 1.2 % / off |
| Appearance (Blur tab) | Blur variant (Hyprland's `decoration.blur.variant`, set live with the other blur options and greyed out while the blur is off: Kawase, Hyprland's default, or an effect that may use much more GPU and CPU: acrylic, like liquid glass; aurora light streaks; rain drops on a window pane; a fluid simulation; cracked frost; haze; heat shimmer; prism; ripples on click; water ripples). Needs Hyprland 0.57 or later | Kawase / Acrylic / Aurora / Drops / Fluid jar / Frost / Haze / Heat shimmer / Prism / Ripple / Water | Kawase |
| Appearance (Blur tab) | Acrylic aberration (how far the colors separate in the acrylic lens, relative; Hyprland's `decoration.blur.acrylic.aberration`). This row and the five below show only while the blur variant is Acrylic | 0 – 25 % | 2.5 % |
| Appearance (Blur tab) | Acrylic edge width (the width of its curved edge, `bulb`) | 4 – 256 px | 48 px |
| Appearance (Blur tab) | Acrylic clarity (how much of the sharp backdrop shows through, `clarity`) | 0 – 100 % | 82 % |
| Appearance (Blur tab) | Acrylic refraction (how far its lens shifts what is behind it at most, `refraction`) | 0 – 48 px | 24 px |
| Appearance (Blur tab) | Acrylic tint (`tint`'s color, a dot opening a color picker) | a `#rrggbb` color | `#eef5ff` |
| Appearance (Blur tab) | Acrylic tint strength (`tint`'s alpha: how much light it absorbs) | 0 – 100 % | 8 % |
| Appearance (Blur tab) | Aurora color 1 (a dot opening a color picker; Hyprland's `decoration.blur.aurora.color1`; shown only while the blur variant is Aurora) | a `#rrggbb` color | `#f0a0ff` |
| Appearance (Blur tab) | Aurora color 1 strength (How much the first curtain's color adds; Hyprland's `decoration.blur.aurora.color1` alpha; shown only while the blur variant is Aurora) | 0 – 100 % | 16 % |
| Appearance (Blur tab) | Aurora color 2 (a dot opening a color picker; Hyprland's `decoration.blur.aurora.color2`; shown only while the blur variant is Aurora) | a `#rrggbb` color | `#4dffff` |
| Appearance (Blur tab) | Aurora color 2 strength (How much the second curtain's color adds; Hyprland's `decoration.blur.aurora.color2` alpha; shown only while the blur variant is Aurora) | 0 – 100 % | 48 % |
| Appearance (Blur tab) | Aurora intensity (How strongly the aurora's colors show; Hyprland's `decoration.blur.aurora.intensity`; shown only while the blur variant is Aurora) | 0 – 100 % | 35 % |
| Appearance (Blur tab) | Aurora speed (The animation's speed; 0 freezes it; Hyprland's `decoration.blur.aurora.speed`; shown only while the blur variant is Aurora) | 0 – 10 | 1.0 |
| Appearance (Blur tab) | Drops speed (The animation's speed; 0 stops it; Hyprland's `decoration.blur.drops.speed`; shown only while the blur variant is Drops) | 0 – 10 | 3.0 |
| Appearance (Blur tab) | Fluid color (a dot opening a color picker; Hyprland's `decoration.blur.fluid_jar.color`; shown only while the blur variant is Fluid jar) | a `#rrggbb` color | `#3399ff` |
| Appearance (Blur tab) | Fluid color strength (The fluid color's opacity; Hyprland's `decoration.blur.fluid_jar.color` alpha; shown only while the blur variant is Fluid jar) | 0 – 100 % | 80 % |
| Appearance (Blur tab) | Fluid distortion (How much the fluid bends what is behind it; Hyprland's `decoration.blur.fluid_jar.distortion`; shown only while the blur variant is Fluid jar) | 0 – 10 | 8.0 |
| Appearance (Blur tab) | Fluid fill level (How full of fluid the window is; Hyprland's `decoration.blur.fluid_jar.fill_amount`; shown only while the blur variant is Fluid jar) | 0 – 100 % | 50 % |
| Appearance (Blur tab) | Fluid mass (The fluid's inertia; Hyprland's `decoration.blur.fluid_jar.mass`; shown only while the blur variant is Fluid jar) | 0.1 – 10 | 1.4 |
| Appearance (Blur tab) | Fluid precision (The simulation's precision: 2 is a good compromise, 4 is expensive, 8 extreme; Hyprland's `decoration.blur.fluid_jar.precision`; shown only while the blur variant is Fluid jar) | 0.5 – 8 | 2.0 |
| Appearance (Blur tab) | Fluid speed (The animation's speed; Hyprland's `decoration.blur.fluid_jar.speed`; shown only while the blur variant is Fluid jar) | 0 – 10 | 3.7 |
| Appearance (Blur tab) | Fluid turbulence (How turbulent the fluid is inside; Hyprland's `decoration.blur.fluid_jar.turbulence`; shown only while the blur variant is Fluid jar) | 0 – 5 | 1.2 |
| Appearance (Blur tab) | Haze sheen (How strong the haze's pearly sheen is; Hyprland's `decoration.blur.haze.intensity`; shown only while the blur variant is Haze) | 0 – 100 % | 35 % |
| Appearance (Blur tab) | Haze iridescence (How much the haze's sheen shifts color; Hyprland's `decoration.blur.haze.iridescence`; shown only while the blur variant is Haze) | 0 – 100 % | 70 % |
| Appearance (Blur tab) | Heat shimmer speed (The animation's speed; 0 stops it; Hyprland's `decoration.blur.heat_shimmer.speed`; shown only while the blur variant is Heat shimmer) | 0 – 10 | 1.0 |
| Appearance (Blur tab) | Ripple duration (How long a ripple lasts; Hyprland's `decoration.blur.ripple.duration`; shown only while the blur variant is Ripple) | 0.05 – 5 s | 0.45 s |
| Appearance (Blur tab) | Ripple radius (How far a ripple spreads, at most; Hyprland's `decoration.blur.ripple.radius`; shown only while the blur variant is Ripple) | 1 – 1000 px | 400 px |
| Appearance (Blur tab) | Ripple strength (How far a ripple shifts what is behind it, at most; Hyprland's `decoration.blur.ripple.strength`; shown only while the blur variant is Ripple) | 0 – 32 px | 30 px |
| Appearance (Blur tab) | Ripple wave width (Hyprland's `decoration.blur.ripple.width`; shown only while the blur variant is Ripple) | 1 – 200 px | 32 px |
| Appearance (Blur tab) | Water damping (How slowly the ripples fade; Hyprland's `decoration.blur.water.damping`; shown only while the blur variant is Water) | 0 – 100 % | 95 % |
| Appearance (Blur tab) | Water duration (How long the ripples last, at most; Hyprland's `decoration.blur.water.duration`; shown only while the blur variant is Water) | 0.5 – 60 s | 12.0 s |
| Appearance (Blur tab) | Water pointer radius (The size of the ripple the pointer makes; Hyprland's `decoration.blur.water.radius`; shown only while the blur variant is Water) | 1 – 1000 px | 20 px |
| Appearance (Blur tab) | Water speed (How fast the ripples spread; Hyprland's `decoration.blur.water.speed`; shown only while the blur variant is Water) | 0 – 10 | 0.76 |
| Appearance (Blur tab) | Water strength (How far the ripples shift what is behind them, and how strongly the pointer stirs the water; Hyprland's `decoration.blur.water.strength`; shown only while the blur variant is Water) | 0 – 32 px | 32 px |
| Appearance (Blur tab) | Glass refraction (How far the glass shifts what is behind it, at most (aurora, drops, heat shimmer and prism); Hyprland's `decoration.blur.glass.refraction`; shown only while the blur variant is Aurora, Drops, Heat shimmer, Prism) | 0 – 20 px | 20 px |
| Appearance (Blur tab) | Glass relief (How strong the glass's relief shading is (aurora, drops, heat shimmer and prism); Hyprland's `decoration.blur.glass.roughness`; shown only while the blur variant is Aurora, Drops, Heat shimmer, Prism) | 0 – 100 % | 100 % |
| Appearance (Blur tab) | Glass pattern size (The size of the glass's pattern (aurora, drops, heat shimmer and prism); Hyprland's `decoration.blur.glass.size`; shown only while the blur variant is Aurora, Drops, Heat shimmer, Prism) | 4 – 512 px | 40 px |
| Appearance (Hyprland tab) | Hyprland's window look, which the shell sets live, replacing the Hyprland config's values: synced with the shell, the window border width and corner radius (each its own, or with the link button after its name the same as the shell's border width and widget radius; the radius less the window border, since Hyprland draws the border outside the corner, so a window's outer edge matches a widget's) and the gap between windows (`gaps_in`, its own, or with that button the same as the shell's gap between elements); Hyprland only, the gap around the windows (`gaps_out`) and, on one Opacity line, the opacity of the focused window and of the others (which fades a whole window, text included, unlike the widget opacity), each its own, or with the link button after it the same as the shell's opacity; the corners are always circular (`rounding_power` 2), like the shell's; and a check box giving the borders the shell's colors (the focused window's the text color, the others' the color of the shell's outlines, in place of the Hyprland config's `active_border` and `inactive_border`; turning it off reloads the Hyprland config to bring its colors back) | border 0 – 10 px; radius 0 – 30 px; gaps 0 – 40 px and 0 – 80 px; opacities 10 – 100 % | 2 px; 10 px; 3 px and 5 px; 100 %; borders in the shell's colors on |
| Appearance (Hyprland tab) | Window titles in a tab above each window: a small tab with the window's title, edged like the window (the same border width and colors, the focused window's title brighter), sits against one side of every window, past its rounded corner, drawn behind the windows so it never hides anything; the gaps on that side grow by the tab's height so tiled windows leave room for it, and a floating window's tab shows wherever nothing else is behind that window. Place of the title tabs: top or bottom, on the left, in the middle or on the right, or turned to run along the right or left side, at its top, in its middle or at its bottom; and Height of the title tabs (both greyed out while the tabs are off) | check box; Top left / Top center / Top right / Bottom left / Bottom center / Bottom right / Right top / Right center / Right bottom / Left top / Left center / Left bottom; 14 – 36 px | off; Top left; 20 px |
| Appearance (App opacity tab) | Opacity per application: an app picked among those with a window open gets its own opacity when focused and when not, replacing the Hyprland tab's window opacities (its Opacity line, laid out the same way) for its windows (a Hyprland window rule per app, set live, open windows included, and set again after every Hyprland config reload). Each app is one line, sorted by name: its icon and name, the two sliders, each with a link button making it follow the Hyprland tab's opacity instead, and a button putting it back on the general opacities; on the keyboard, ← → move the slider the keys are on (on a button, go to the thing before or after it), Space or Enter goes from a slider to its link button and switches the link (on the last button, removes the app), Delete removes the selected app | 10 – 100 % each | none |
| Text | Font size | 10 – 32 px | 18 |
| Text | Font weight | Thin / Extra light / Light / Normal / Medium / Semi bold / Bold / Extra bold / Black (100 – 900) | Normal |
| Text | Letter spacing | -2 – 6 px | 0 |
| Text | Capitalization | As typed / UPPERCASE / lowercase / Small caps | As typed |
| Text | Font style | Italic, underline, outline (each on / off) | all off |
| Text | Interface font | the installed Nerd Font families | 0xProto Nerd Font |
| Text | GTK and Qt apps use the interface font: the shell's font family is applied to GTK (gsettings) and to qt5ct / qt6ct, with the **Terminal font** for their monospace font; turning it off restores the default font (see [GTK](theming.md#gtk) and [Qt](theming.md#qt)) | on or off | off |
| Text | Font size of GTK and Qt apps (greyed out while the sync is off) | 8 to 24 pt | 11 pt |
| Text | Terminal font | the installed Nerd Font families; used for the monospace font of GTK and Qt apps and for alacritty, see [Font of GTK and Qt apps](theming.md#font-of-gtk-and-qt-apps) | 0xProto Nerd Font |
| Text | Font size of the terminal (alacritty), always applied to `~/.config/alacritty/font.toml` (see [Alacritty](theming.md#alacritty)) | 6 to 32 pt | 11 pt |
| Top bar | Bar on all monitors | on / off (check box); off, only the monitor picked below has a bar (the others' bars are not built, so their memory is freed), and the panels that open against the bar are centered on the other monitors | on |
| Top bar | Monitor of the bar | dropdown of the connected monitors; the one that keeps its bar while "Bar on all monitors" is off (disabled while it is on); the main monitor while none is picked or the picked one isn't connected | main monitor |
| Top bar | Auto-hide the bar | on / off (check box); tucks the bar away until the pointer reaches the edge of the screen it's anchored to | off |
| Top bar | Hide delay | 0 – 3000 ms; how long the pointer has to be away before it tucks away again | 500 ms |
| Top bar | Bar position (on the left or right edge the widgets stack in a column: the left zone at the top, the right one at the bottom; CPU, RAM, disk, volume and network speed show as rings around their icon filled to their value (the figures in their popup), the other widgets their figure under their icon, the clock its hours over its minutes, the window title only its icon (the title on hover); each widget's **Layout** in the Bar widgets settings keeps this look on a top or bottom bar, or the top-bar look on a side bar; popups and attached panels open beside the bar) | Top / Bottom / Left / Right | Top |
| Top bar | Bar thickness (its width on the left or right edge) | 28 – 72 px | 40 |
| Top bar | Top bar top margin | 0 – 100 px | 5 |
| Top bar | Top bar bottom margin | 0 – 100 px | 0 |
| Top bar | Top bar left margin | 0 – 300 px | 5 |
| Top bar | Top bar right margin | 0 – 300 px | 5 |
| Top bar | Bar style | Individual widgets (each pill has its own background) / Full bar (one background behind every widget, the pills' own go transparent) | Individual widgets |
| Top bar | Top bar opacity | 0 – 100 % (only in the Full bar style) | 60 % |
| Dock (General tab) | Show the dock (a pill along an edge of the main monitor, or of the monitors picked in **Monitors**: a button opening the launcher as an icon grid, then an icon per open application, with a dot per window; a click focuses the application's window, or its next window when it has the focus already, and a middle click opens a new one. Windows keep clear of it) | on / off (check box) | on |
| Dock (General tab) | Show the app grid button (the dock's first button, opening the launcher as an icon grid; only while the launcher widget is enabled) | on / off (check box) | on |
| Dock (General tab) | Over the windows (the dock floats over them, which keep the whole screen, rather than keeping its room free from them; with auto-hide on, it comes back over the windows without moving them) | on / off (check box) | off |
| Dock (General tab) | Auto-hide the dock (as the bar's: it slides off the screen and fades, the windows taking its room, and comes back as soon as the pointer is at the edge it stands against, the windows making room again) | on / off (check box) | off |
| Dock (General tab) | Hovered icon highlight (a tinted rectangle behind the icon under the pointer, following its zoom, its corners rounder as the corner radius setting is larger) | on / off (check box) | on |
| Dock (General tab) | Monitors (the monitors with a dock: every one, each dock with its own applications list and auto-hide; only the main monitor; or only the focused one, the dock following the focus from monitor to monitor) | All / Main / Focused | Main |
| Dock (General tab) | Applications (the open applications a dock shows: those with a window anywhere, or only those with a window on its own monitor, its window dots and clicks then counting only those windows; pinned applications always stay) | All / This monitor's | All |
| Dock (General tab) | Size (the dock's length: as long as its icons, or the whole length of its edge but for the dock's margins, its icons then centered on it, or at the end a corner **Dock position** names) | Compact / Full | Compact |
| Dock (General tab) | Dock position (the edge of the screen it stands against, centered on it, or a corner: at that end of the top or bottom edge, the left or right margin then its distance from the side, or, vertical, at that end of the left or right edge, in a column, the top or bottom margin then its distance from that end; on the left or right edge its icons are in a column, their window dots on the edge's side. The positions on the bar's edge aren't offered while the bar is on the dock's monitor, but for the vertical corners, which run the other way; one saved before the bar moved there is taken on the opposite edge) | Top / Bottom / Left / Right / Top left / Top right / Bottom left / Bottom right / Top left, vertical / Top right, vertical / Bottom left, vertical / Bottom right, vertical | Bottom |
| Dock (General tab) | Hide delay (how long the pointer has to be away from the dock before it slides away; disabled while auto-hide is off) | 0 – 3000 ms | 500 ms |
| Dock (General tab) | Icon size | 24 – 72 px | 40 px |
| Dock (General tab) | Hovered icon zoom (how large the icon under the pointer grows, away from the screen edge; the dock lengthens with it, the icons keeping their spacing) | 100 % (off) – 200 % | off |
| Dock (General tab) | Icon spacing (the space between the icons; its link button makes it follow the widget spacing (Appearance, General tab) instead, the slider then disabled) | 0 – 24 px, or linked to the widget spacing | 4 px, not linked |
| Dock (General tab) | Top margin (as the bar's, each margin is on its side of the screen: the one on the dock's edge is its distance from that edge, the opposite one the room kept between it and the windows, and the dock is centered between the other two) | 0 – 100 px | 0 |
| Dock (General tab) | Bottom margin | 0 – 100 px | 8 |
| Dock (General tab) | Left margin | 0 – 300 px | 0 |
| Dock (General tab) | Right margin | 0 – 300 px | 0 |
| Dock (Pinned applications tab) | Pinned applications: a row per application pinned to the dock, with a Remove button; applications and web apps are pinned from their icon's menu on the dock (a right click, Pin to the dock) or by dragging their icon among the pinned ones (pinned ones come first on the dock, in this order, and stay while closed; a click starts one that isn't open) | applications | none |
| Bar widgets (Layout tab) | The bar's layout, arranged by dragging (see below): a lane per zone of the bar (left, center, right) with its groups in bar order, each group one cell holding its widgets, a lane of the widgets that are off and a lane of the ones that are disabled. Drag a widget into a group to join it, between groups (or into an empty lane) to start a group of its own, or to Off to turn it off; drag a group by its handle (󰇛) to move it with its widgets and mode, or to Off; a line shows where the drop goes. Each group's button switches it between shown (󰈈), shown on hover (󰍽) and hidden (󰈉). The settings button can't be turned off | — | the original layout |
| Bar widgets (Widgets tab, CPU) | Widget icon | Automatic (by the bar's side: vertical on a left or right bar, horizontal on a top or bottom one) / Vertical (a ring around the icon filled to the usage, the figures in the popup) / Horizontal (the figures beside the icon) | Vertical |
| Bar widgets (Widgets tab, RAM) | Widget icon | Automatic (by the bar's side: vertical on a left or right bar, horizontal on a top or bottom one) / Vertical (a ring around the icon filled to the usage, the figures in the popup) / Horizontal (the figures beside the icon) | Vertical |
| Bar widgets (Widgets tab, Disk) | Widget icon | Automatic (by the bar's side: vertical on a left or right bar, horizontal on a top or bottom one) / Vertical (a ring around the icon filled to how full the disk is, the figures in the popup) / Horizontal (the figures beside the icon) | Vertical |
| Bar widgets (Widgets tab, Gmail) | Notify new emails (watches the inbox: a notification for each new mail, the unread count on the Gmail widget; see [Gmail](system.md#gmail)) / Gmail address / App password (kept in the keyring, not in the settings) | On or off / an address / a password | Off / none / none |
| Bar widgets (Widgets tab, Network) | Widget icon | Automatic (by the bar's side: vertical on a left or right bar, horizontal on a top or bottom one) / Vertical (a ring around each arrow filled to its speed against the last minute's highest (at least 1 MiB/s), the figures in the popup) / Horizontal (the figures beside the arrows) | Vertical |
| Bar widgets (Widgets tab, Volume) | Widget icon | Automatic (by the bar's side: vertical on a left or right bar, horizontal on a top or bottom one) / Vertical (a ring around the icon filled to the volume) / Horizontal (the figure beside the icon) | Vertical |
| Bar widgets (Widgets tab, Window title) | Widget icon | Automatic (by the bar's side: vertical on a left or right bar, horizontal on a top or bottom one) / Vertical (only the icon, the title on hover) / Horizontal (the icon and the title) | Automatic |
| Bar widgets (Widgets tab, Clock) | Clock: date (each choice shown as today's date written that way, in the current language) | Long (Sunday, September 27, 2026) / Short (Sun, Sep 27) / Numeric (09/27/2026) / No date | Long |
| Bar widgets (Widgets tab, Clock) | Clock: show seconds (without them the clock, and the bar, only update once a minute) | check box | on |
| Bar widgets (Widgets tab, CPU) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `btop` |
| Bar widgets (Widgets tab, CPU) | Click action: run it in a terminal | check box | on |
| Bar widgets (Widgets tab, CPU) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | on |
| Bar widgets (Widgets tab, RAM) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `btop` |
| Bar widgets (Widgets tab, RAM) | Click action: run it in a terminal | check box | on |
| Bar widgets (Widgets tab, RAM) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | on |
| Bar widgets (Widgets tab, Disk) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `gdu --no-cross /` |
| Bar widgets (Widgets tab, Disk) | Click action: run it in a terminal | check box | on |
| Bar widgets (Widgets tab, Disk) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | on |
| Bar widgets (Widgets tab, Gmail) | Click action: the command a left click runs (a program and its arguments, a mail app such as `thunderbird`; empty opens Gmail in the browser) | text | empty |
| Bar widgets (Widgets tab, Gmail) | Click action: run it in a terminal | check box | off |
| Bar widgets (Widgets tab, Gmail) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | off |
| Bar widgets (Widgets tab, Network) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `btop` |
| Bar widgets (Widgets tab, Network) | Click action: run it in a terminal | check box | on |
| Bar widgets (Widgets tab, Network) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | on |
| Bar widgets (Widgets tab, Network connection) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `nm-connection-editor` |
| Bar widgets (Widgets tab, Network connection) | Click action: run it in a terminal | check box | off |
| Bar widgets (Widgets tab, Network connection) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | off |
| Bar widgets (Widgets tab, Bluetooth) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `blueman-manager` |
| Bar widgets (Widgets tab, Bluetooth) | Click action: run it in a terminal | check box | off |
| Bar widgets (Widgets tab, Bluetooth) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | off |
| Bar widgets (Widgets tab, Printer) | Always shown: keep the printer widget on the bar while the print queue is empty (else it only shows while there are jobs; see [Printer](system.md#printer)) | check box | off |
| Bar widgets (Widgets tab, Printer) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `system-config-printer` |
| Bar widgets (Widgets tab, Printer) | Click action: run it in a terminal | check box | off |
| Bar widgets (Widgets tab, Printer) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | off |
| Bar widgets (Widgets tab, Agent) | Default agent: the agent whose command line a left click on the agent widget runs, Claude Code (`claude`), Codex (`codex`), Grok Build (`grok`), Antigravity (`agy`), opencode (`opencode`), Kilo Code (`kilo`) or pi (`pi`); one that isn't installed shows *(not installed)* in the list and can't be picked (see [Agent](system.md#agent)) | Claude Code / Codex / Grok Build / Antigravity / opencode / Kilo Code / pi | Claude Code |
| Bar widgets (Widgets tab, Agent) | Action (left click): what a left click on the agent widget does with the default agent: run its command line in a terminal, start its desktop app, or nothing (see [Agent](system.md#agent)) | CLI / Desktop App / None | CLI |
| Bar widgets (Widgets tab, Agent) | Alternative action (middle click): the same for a middle click | CLI / Desktop App / None | Desktop App |
| Bar widgets (Widgets tab, Agent) | Working folder: the folder a left click on the agent widget starts the default agent's command line in (`~` is the home folder; see [Agent](system.md#agent)) | text | the home folder |
| Bar widgets (Widgets tab, Agent) | Floating window: open the agent's terminal floating, in the middle of the screen (else tiled, where Hyprland puts it) | check box | on |
| Bar widgets (Widgets tab, Volume) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | `pavucontrol` |
| Bar widgets (Widgets tab, Volume) | Click action: run it in a terminal | check box | off |
| Bar widgets (Widgets tab, Volume) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | off |
| Bar widgets (Widgets tab, Window title) | Click action: the command a left click runs (a program and its arguments; empty does nothing) | text | empty |
| Bar widgets (Widgets tab, Window title) | Click action: run it in a terminal | check box | off |
| Bar widgets (Widgets tab, Window title) | Floating window: open the action's window floating, in the middle of the screen (a terminal one always gets a window of its own; a tiled one opens where Hyprland puts it) | check box | off |
| Monitors | Monitor positions, modes, scales, mirroring, color depths and HDR: the connected monitors drawn to scale, arranged by dragging (they stick to each other's edges and middles, and a drop over another monitor is refused; the main monitor, the one the automatic theme follows, is fixed). Set with `hyprctl eval` (`services/MonitorLayout.qml`) and kept in `Settings.json` (so they are part of the profiles and of the page's Reset, and applying a profile moves the monitors), and put back at startup, after a Hyprland config reload and when a monitor is plugged in; a monitor never moved keeps the config's place. The focused monitor is outlined. | drag | Hyprland config |
| Monitors | *Only what a monitor can do is offered* (`scripts/monitor-caps.py` reads each monitor's EDID): the scale lists only the values that give a whole size on the desktop, color depth shows only for a monitor declaring 10 bits or more (or already using it), HDR only for one declaring HDR (or already using it), mirroring only with two monitors or more, brightness only for a monitor the shell can set; a row with nothing to choose is left out | | |
| Monitors | Resolution of the focused monitor (a dropdown of its modes, resolution and refresh rate as Hyprland lists them, e.g. 2560×1440 @ 299.99 Hz; the mode picked is kept like the positions, and the other monitors move to keep their place around it: those past its right or bottom edge shift by the change in size, and those alongside it stay aligned to its start, end or middle as they were; the main monitor stays put) | choice | Hyprland config |
| Monitors | Scale of the focused monitor (a dropdown, 75 % to 300 %, plus its current scale if it is another; kept like the positions, and the other monitors move around it as for the resolution) | choice | Hyprland config |
| Monitors | Mirroring of the focused monitor (a dropdown: off, or showing one of the other monitors; kept like the positions; for a monitor others show, it reads "Shown by …" and Off stops them). A monitor that mirrors another leaves the editor, as Hyprland puts it over the other one | choice | Off |
| Monitors | Color depth of the focused monitor (8-bit or 10-bit; kept like the positions) | choice | Hyprland config |
| Monitors | HDR of the focused monitor (off: Hyprland's `auto` color preset, on: `hdr`; only worth turning on for a monitor that supports it, and its `supports_hdr` is set in the Hyprland config; kept like the positions) | choice | Hyprland config |
| Monitors | Brightness of the focused monitor (a slider, 0 – 100 %; over DDC/CI with `ddcutil` for an external monitor, which needs the `i2c-dev` module and a user allowed to open `/dev/i2c-*`, or through the backlight with `brightnessctl` for a laptop's screen; `scripts/monitor-brightness.py`; the monitor keeps it itself, so it isn't saved. With HDR on, monitors ignore it, so the slider sets how bright ordinary content looks instead (Hyprland's `sdrbrightness`, 100 % being six times its default), saved like the positions; left out for a monitor offering neither; a monitor that takes the command and ignores it, which the helper notices by reading the value back, gets the slider disabled with a tooltip saying so) | 0 – 100 % | The monitor's own |
| Monitors | Identify (a button, with two monitors or more): shows each monitor's name, description and resolution in a pill on its own screen for four seconds | action | |
| Monitors | The layout editor's power buttons: the button in a monitor's rectangle turns that monitor off in Hyprland, and the monitors turned off (`disabledMonitors`) are listed under the view with a button turning each back on, at its saved place and mode or else Hyprland's preferred. The last monitor on has no button | buttons | none off |
| Wallpaper | Monitor for the automatic theme (a dropdown of the connected monitors): the monitor whose wallpaper the Automatic theme's colors follow (the others' wallpapers change nothing for them); the first monitor Hyprland lists by default | each connected monitor | the first one |
| Wallpaper | Wallpaper transition | Fade / None / From left / From right / From top / From bottom / Wipe / Wave / Grow / From center / To center / From anywhere / Random | Fade |
| Wallpaper | Transition duration | 0.5 – 10 s | 2 s |
| Wallpaper | Carousel style (how the wallpaper panel lays out the wallpapers: the selected one large and in front, the others overlapping behind it, smaller and darker the further they are, turned toward it in 3D (Cover flow, or a little: Gentle tilt), facing you (Flat fan) or fanned out and dropping like a hand of cards (Deck of cards); or all side by side, the selected one grown (Side by side)) | Cover flow / Gentle tilt / Flat fan / Deck of cards / Side by side | Gentle tilt |
| Wallpaper | Wallpapers on each side of the selected one in the wallpaper panel (stacked, fewer spread out more and overlap less) | 1 – 5 | 3 |
| Wallpaper | Bing's picture of the day: downloaded into the Bing folder below at startup and when turned on (`scripts/bing-picture.py`, which also fetches the 7 days before when it is missing, and saves the description next to each picture as `bing-<date>.json` and announces a new picture in a notification with its description and a button opening the link), listed with the other wallpapers, and never applied by itself (the wallpaper panel's picture-of-the-day button applies the newest one) | on / off | off |
| Wallpaper | Bing wallpaper folder: where the picture of the day goes, and a folder the wallpaper panel lists while Bing's picture is on (turned off, the row is disabled) | path | `~/Pictures/bingWallpapers` |
| Wallpaper | Wallpaper folders: the folders the wallpaper panel lists pictures from (jpg, png, webp), separated by commas, `~` for the home folder | text | `~/Pictures/wallpapers` |
| Theme (General tab) | Mode (dark or light: the Automatique palette, matugen's `--mode`, and the fixed themes that have a light version; for a light theme the olShell GTK theme is built on adw-gtk3 instead of adw-gtk3-dark, see [GTK](theming.md#gtk); disabled for a theme with no light version and for the custom theme) | Dark / Light | Dark |
| Theme (General tab) | Widget background (the color of the shell's widgets, popups and panels: for Automatique one of matugen's surface colors, `surface_container_lowest` to `_highest`, needing no matugen run; for the other themes their own, moved toward the background or the text) | Closest to the background / Close to the background / Normal / Raised / Most raised | Normal |
| Theme (General tab) | Carousel style of the theme panel (as for the [wallpaper panel](#settings)'s) | Cover flow / Gentle tilt / Flat fan / Deck of cards / Side by side | Gentle tilt |
| Theme (General tab) | Themes on each side of the selected one in the theme panel | 1 – 5 | 3 |
| Theme (Automatic theme tab) | Palette style (how matugen builds the palette from the wallpaper, its `--type`) | Tonal (calm) / Content (close to the wallpaper) / Fidelity (closest to the wallpaper) / Vibrant / Expressive / Fruit salad / Rainbow / Neutral / Monochrome | Tonal |
| Theme (Automatic theme tab) | Starting color (which of the wallpaper's colors the palette is built around: every color of it, not only the accent) | Most saturated / Most common / Least saturated / Darkest / Lightest | Most saturated |
| Theme (Automatic theme tab) | Contrast (matugen's `--contrast`; its values below 0 make the text too dim to read, so they're left out) | Standard – +100 % | Standard |
| Theme (Automatic theme tab) | Background lightness (matugen's `--lightness-dark` or `--lightness-light`, scaled to what stays usable in the mode: from about -0.1 to +0.2 in dark, -0.2 to +0.05 in light; further, the background and the pills turn the same pure black or white) | -100 % (darker) – +100 % (lighter) | Standard |
| Theme (Automatic theme tab) | Accent color (which of the palette's colors the shell uses as its accent, each shown in its color; the shell only, the other apps keep theirs, and it needs no matugen run) | Primary / Secondary / Tertiary | Primary |
| Theme (Fixed themes tab) | Accent color (the theme's own accents, as color dots; kept from one theme to the next by the color it is, e.g. purple is Catppuccin's mauve and Dracula's purple, and a theme without that color uses its own) | The theme's own / blue / purple / pink / red / orange / yellow / green / cyan, those the theme has | The theme's own |
| Theme (Fixed themes tab) | Exact colors in the other apps (a fixed or custom theme's apps get its background, text, widget, border and accent colors, instead of the palette matugen builds around its accent; see [Theming with matugen](theming.md#theming-with-matugen)) | check box | on |
| Theme (Custom theme tab) | Background, widget background, border, text and accent (typed as `#rrggbb`, or picked by clicking the color dot before each: a square of saturation and brightness for a hue picked on a bar, applied as you drag, or **From the screen**, which runs hyprpicker (`screenColorPicker` in [config/Apps.qml](../config/Apps.qml)) to click a color anywhere, the settings panel hiding meanwhile and coming back where it was, with the picker closed; a mistyped color keeps the one there was), and **Copy its colors** (start from the theme in use) | any color | Catppuccin Mocha's |
| Theme (Other apps tab) | Other apps themed with the shell (with any theme; one turned off keeps the colors it last got, and turning one on colors it now; see [Theming with matugen](theming.md#theming-with-matugen)) | Hyprland / Zen / Brave / Alacritty / GTK / Qt / Starship, each on or off | all on |
| Theme (Other apps tab) | Added apps (each an app with a matugen template of your own: on / off, its name, the template file, the file matugen writes from it and a command run after, e.g. to reload the app; **Add** adds one and a bin removes it; an app without a template or an output file, or whose template can't be read, is left out of the runs instead of making them fail; the template uses matugen's syntax, and can use the shell's own data too, see [Theming with matugen](theming.md#theming-with-matugen)) | any | none |
| Notifications | Pop-up duration | 2 – 30 s | 4 s |
| Notifications | Pop-ups at once | 1 – 8 | 4 |
| Notifications | Notification position (a list of small screens with a block where the pop-ups go, and the name) | Top right / Top center / Top left / Right center / Left center / Bottom right / Bottom center / Bottom left | Top right |
| Notifications | Do not disturb | check box | off |
| OSD (General tab) | Position of every OSD that follows it (a list of small screens with a block where the popup goes, and the name; also the volume pill on the lock screen, when the volume OSD follows it) | Bottom center / Bottom left / Bottom right / Center / Left center / Right center / Top center / Top left / Top right | Bottom center |
| OSD (General tab) | Distance from the edge (from the edges it is placed against; at the top or bottom on the bar's side, from the bar; disabled while the position is Center) | 0 – 400 px | 60 px |
| OSD (Volume tab) | Same as every OSD (follow the General tab's position and distance; off: the two below) | check box | on |
| OSD (Volume tab) | Position, its own (also the volume pill on the lock screen) | as in the General tab | Bottom center |
| OSD (Volume tab) | Distance from the edge, its own | 0 – 400 px | 60 px |
| OSD (Caps Lock / Num Lock tab) | Same as every OSD (as for the volume) | check box | off |
| OSD (Caps Lock / Num Lock tab) | Position, its own | as in the General tab | Bottom right |
| OSD (Caps Lock / Num Lock tab) | Distance from the edge, its own | 0 – 400 px | 60 px |
| Lock screen | Lock after (minutes without keyboard or mouse input) | never, 1 – 60 min | 8 min |
| Lock screen | Stay awake in fullscreen (while the focused window is fullscreen, a game or a film, the screen neither locks nor blanks by itself) | check box | on |
| Launcher | Default tab (the one the launcher opens on, as a list; the application grid always opens on the applications) | All / Applications / Games / Files / Web / Web apps | All |
| Launcher | Results shown (the most the list shows at once, the launcher shrinking to fewer; more scroll) | 3 – 20 | 10 |
| Launcher | History length (the applications and games last opened from the launcher, listed first with an empty search; 0: none) | 0 – 10 | 3 |
| Launcher | Application grid (the launcher opens on the applications, without its tabs, and shows them as icons in a grid, their names underneath, rather than a list, searching or not; Tab and Alt+1…6 don't switch tabs; the web apps widget still opens it on the web apps; Left / Right move along a row) | on / off | off |
| Launcher | Grid icon size (the icons of the application grid; the launcher widens or narrows to fit them. It also applies when the grid is opened with launcher toggleGrid, so it can be set while the grid is off) | 24 – 128 px | 48 px |
| Launcher | Grid columns (how many icons the application grid shows across; the launcher widens or narrows to fit them, at least 400 px wide and at most as wide as the screen allows. It also applies when the grid is opened with launcher toggleGrid, so it can be set while the grid is off) | 3 – 10 | 6 |
| Launcher | Grid rows (how many rows of the application grid show at once, the rest scrolling; the launcher grows or shrinks to fit them, up to what the screen allows. It also applies when the grid is opened with launcher toggleGrid, so it can be set while the grid is off) | 1 – 10 | 4 |
| Launcher | Web search engines (on / off, name, address with `%s` where the search goes, order; add and remove) | any; the browser's default engine can be turned off and moved, not removed | the browser's default engine, YouTube, Wikipedia |
| Web apps | Command opening a web app: a program and its arguments, `%s` standing for the address (added at the end without one); run without a shell, quotes grouping words | any; empty puts the default back | `zen-browser -P webapp --new-window %s` |
| Web apps | Web apps (on / off, the off ones left out of the bar widget's menu; name, web address, order; add and remove; whether each opens in a floating window) | any name, an `http(s)://` address | none |
| Default apps | Web browser (http and https links, HTML files) | dropdown of the installed applications of that kind | Brave |
| Default apps | Mail client (`mailto:` links); also the web apps whose site can compose a mail (Gmail, Outlook) | dropdown of the installed applications of that kind | the Gmail web app |
| Default apps | File manager (folders) | dropdown of the installed applications of that kind | Files (Nautilus) |
| Default apps | Text editor (plain text, Markdown, JSON, scripts, source files) | dropdown of the installed applications of that kind | Visual Studio Code |
| Default apps | Terminal (`xdg-terminals.list`, and the shell's own terminal applications and widget actions); among alacritty, kitty, foot, ghostty and wezterm | dropdown of the installed applications of that kind | Alacritty |
| Default apps | Image viewer | dropdown of the installed applications of that kind | Image Viewer (Loupe) |
| Default apps | Video player | dropdown of the installed applications of that kind | mpv |
| Default apps | Music player | dropdown of the installed applications of that kind | mpv |
| Default apps | PDF viewer | dropdown of the installed applications of that kind | Papers |
| Default apps | Archive manager (zip, tar, 7z, rar...) | dropdown of the installed applications of that kind | File Roller |
| Default apps | Torrent client (magnet links, `.torrent` files) | dropdown of the installed applications of that kind | qBittorrent |
| Panels (Placement tab) | All panels: puts every panel in the place picked, changing each of the rows below it (which can then be changed one by one again); shows that place while they all share it, and **Different places** otherwise | the choices below | — |
| Panels (Placement tab) | Placement of each panel: launcher, settings, keyboard shortcuts, wallpapers, themes, power, notification actions, app switcher, clock, notification center, chat AI, and the plugins' panels, such as emoji (a list of small screens with a block where the panel goes, and the name). Against the bar, the panel opens on the bar's screen (the one clicked, or the focused one when opened by a shortcut), flush with the bar, at that end of it or in its middle (on a left or right bar, "left" is its top end and "right" its bottom one, and the same along the opposite edge); halfway down the left or right edge, it sits as far from that edge as the bar is from it; against the opposite edge, it sits as far from that edge and from the sides as the bar is from its own (the bar's margins), mirroring it; centered, it opens over the screen | Center of the screen / Middle left / Middle right / Bar, on the left / Bar, in the middle / Bar, on the right / Opposite edge, on the left / in the middle / on the right | the bar's middle for the wallpapers, themes, power, clock, notification center, chat AI and emoji; the center of the screen for the others |
| Panels (Panels tab, Power) | Ask for confirmation before a power action: when on (the default; `powerConfirm`), logging out, restarting, restarting into the firmware setup and shutting down ask first; when off they run at once, from the power panel or by IPC. Locking and suspending never ask | check box | on |
| Panels (Panels tab, App switcher) | direction (the windows in a column of rows, or side by side as cards) | Vertical / Horizontal | Vertical |
| Panels (Panels tab, App switcher) | windows shown (every window, those of the focused workspace, or those of the focused screen) | All / This workspace / This screen | All |
| Panels (Panels tab, App switcher) | one entry per app (its windows gathered, with how many there are as a badge on the icon's corner when more than one; the key above Tab, ² on a French keyboard, goes through the selected app's windows, Shift going back) | check box | off |
| Panels (Panels tab, App switcher) | shown with each window (under its icon on a card, beside it in a row): its title, and under it, a line each, its app and its workspace; each on or off, the card or row shrinking to what's left | Title / App / Workspace | all on |
| Panels (Panels tab, App switcher) | icon size | 24 – 96 px | 40 px |
| Panels (Panels tab, App switcher) | windows shown at once (rows or cards; more scroll, with an arrow and how many are out of view on each edge that has some) | 3 – 20 | 8 |
| Panels (Panels tab, App switcher) | switch when the shortcut is released (off: the switcher stays open, and Enter or a click switches) | check box | on |
| Panels (Panels tab, App switcher) | window pictures instead of icons (a live picture of each window on its card, its icon in a corner; only in the horizontal direction) | check box | off |
| Panels (Panels tab, Clock) | Tabs shown in the clock panel (with a single one, its tab bar is left out; with none, the agenda shows; nothing is fetched for the weather while its tab is off) | Agenda / Performance / Media / Weather / Clocks, each on or off | all on |
| Panels (Panels tab, Clock) | Weather: temperature unit (the wind in km/h or mph with it) | Celsius (°C) / Fahrenheit (°F) | Celsius |
| Panels (Panels tab, Clock) | Clocks: the places whose time the clocks tab shows, a row each with **Remove**, and **Add a place**: type a town and press Enter, and it's searched for (Open-Meteo's place search, as for the weather), which gives its time zone, and added at the end; the row says so if nothing was found | any | none |
| Panels (Panels tab, Clock) | Weather: place (a town or a place's name, e.g. `Lyon` or `Lyon, France`, searched for with Open-Meteo's place search; empty for automatic, from the internet address with ipinfo.io) | any | automatic |
| Chat AI | The tools the AI may use, each on or off: for files, list folders, find files, search in files and read files; for the web, search (Anthropic, OpenAI and xAI, billed per search) and read pages (Anthropic only). With none of the file tools it can't see your files, with none of the web ones it can't reach the web | List folders / Find files / Search in files / Read files; Search / Read pages | all on |
| Chat AI | The shell: read its documentation (this documentation, searched and read a part at a time) and its current settings, and run its commands (the IPC calls, all but those that can't be undone, see [Chat AI](chat-ai.md#chat-ai)) | Read its documentation and settings / Run its commands | documentation on, commands off |
| Chat AI | Inclusion: what it can read besides the home folder, folders or files or wildcards (comma-separated, e.g. `/data, ~/*.md`; a bare name is looked for in the home folder) | any | none |
| Chat AI | History length (the questions the question box's ↑/↓ keys step through; 0: none) | 0 – 200 | 50 |
| Chat AI | Usage line along the bottom of the panel: what the last question used | on / off | on |
| Chat AI | Hint shown in the panel while it is empty, before a first question and after clearing it (how it works, its keys) | on / off | on |
| Chat AI | Icons in the panel's title showing which access options of the AI are on (its tools) | on / off | on |
| Chat AI | Exclusion: paths, file and folder names or wildcards it can't read, on top of the built-in secrets (comma-separated, e.g. `*.sqlite, ~/Private`) | any | none |
| Chat AI | Default provider (asked when the panel opens, until another is picked there; its model is the one on its own row) | a provider | the first provider that can be asked |
| Chat AI | Providers: Anthropic, OpenAI, xAI and Google (API key, model), and those added (name, address, API key, model; removable) | a model from the provider's own list | Anthropic, OpenAI, xAI and Google, no key |
| Plugins (Bundled and User plugins tabs) | Each plugin found (see [plugins.md](plugins.md)), the bundled ones on the **Bundled** tab and those of `userPlugins/` on the **User plugins** tab, on or off, with what it adds under its name (bar widget, panel, clock tab, or service); the tooltip says what it does, or why it didn't load. Off, its widgets leave the bar but keep their place for when it is on again, and its IPC calls go. A user plugin has a trash icon beside its check box (or the Delete key), clicked twice to confirm, removing it from both shells and forgetting its settings; its own folder is kept. The **User plugins** tab starts with an **Install a plugin** field taking a git URL or a plugin's folder, confirmed with **Install**, which installs it in both shells, puts its widgets on the bar and restarts the shell | on / off | on |
| General | Language | Automatic / English / Français / Español | Automatic |
| General | Screenshot folder (the screenshot plugin's `screenshot.dir`) | an absolute path (`~` is your home folder), typed in | `~/Pictures/Screenshots` |

**The bar's layout.** The **Layout** tab of the **Bar widgets** category shows the bar as three lanes, **Left**, **Center** and **Right**, each holding its groups in bar order, and a lane of the widgets that are **Off** (launcher, settings button, workspaces, window title, clock, wallpaper, theme, screenshot, zoom and keyboard shortcuts buttons, tray, CPU, RAM, disk, Gmail, network, network connection, Bluetooth, printer, volume, notifications, lock, power, chat AI, web apps, emoji, agent, dictation).
The widgets of a pill are split into **groups** by dividers: a group starts at the first widget of a pill and at each widget with a divider before it, and is drawn as one cell holding its widgets.
Drag a widget into a group to join it where you drop it, between groups (or into an empty lane) to start a group of its own there, or to **Off** to turn it off (turned on again from the IPC call, it goes back where it was);
drag a group by its handle (󰇛) to move it, with its widgets and mode, anywhere in a lane, or to **Off** to turn all its widgets off.
A line shows where the drop goes.

**Disabled.** A widget dropped on the **Disabled (not loaded)** lane is off the bar like an **Off** one, and its whole feature is unloaded too: the widget, its panel or popup, its service, its OSD and its IPC calls, which no longer exist (`ipc show` doesn't list them).
Drag it back into a lane, or run `settings widgetEnabled <widget> 1`, to load it again where it was.
A plugin's widget has one switch, its plugin: dropping it on **Disabled** turns the plugin off (its check box in the **Plugins** category unticks, and its other widgets leave the bar too), and the widgets of a plugin turned off show in that lane. Dragging one out, or ticking the plugin again, turns it back on: the widget dragged goes where it is dropped, the others back where they were.
The settings button can't be disabled.
What each widget takes with it:

- `launcher`, `theme`, `wallpaper`, `shortcuts`, `chatAi`, `emoji`, `power`, `clock`: their panel and its IPC target (`wallpaper` also stops the saved wallpaper being restored at startup, `clock` the `weather` calls, `power` its confirmation).
- `notifications`: the notification pop-ups, the center and the rules panel, and the notification server itself, which gives up the D-Bus name.
- `volume`: the volume OSD and the `volume` calls.
- `gmail`: the watching of the inbox (no more notifications) and the `gmail` calls.
- `printer`: the watching of the print queue and the `printers` calls.
- `agent`: the reading of the agents' usage limits and the `agent` calls.
- `hyprwhspr`: the watching of hyprwhspr and the `hyprwhspr` calls.
- `zoom`: the zoom OSD, its look-only shield and the `zoom` calls, and the screen goes back to no zoom.
- `screenshot`, `webApps`, `lock` (the lock screen and idle timer, and `lock` calls): their `screenshot`, `webApps` and `lock` calls.
- `workspaces` (its settings are the count and **Workspaces per monitor**, which shows on each screen's bar only the workspaces the Hyprland config binds to that screen, and makes the count slider set the count of the focused screen, with that screen's own active one highlighted), `activeWindow`, `tray`, `cpu`, `ram`, `disk`, `network`, `connection`, `bluetooth`: only the widget itself.
Each group's button switches its mode: shown (󰈈), off and never shown (󰈉, its widgets stay in the group so it can be turned on again), or shown only on hover (󰍽): while the pointer is over its pill its widgets slide open, and shut again half a second after you leave it (the group of a widget whose popup is showing, such as the clock, stays open until the popup closes, so the popup keeps its anchor).
A divider only shows when its widget does and something shown comes before it in the pill, so there is none at the start of a pill or for a widget with nothing to show (the window title when no window is open); On a bar along the top or bottom, the window title is shortened with an ellipsis (hover it to read it all) so its pill never runs into the next one: the left pill stops before the middle widgets, the middle one before the left and right ones.
a pill with nothing left in it disappears, a pill whose groups are all on hover keeps a small dots icon to hover, and a pill whose groups are all off is not drawn.
By default there is a divider before every widget except the launcher, the settings button, the clock and the tray, which is how the bar looked before this was adjustable.
The settings button can go anywhere but off, so this panel stays reachable by clicking.
The layout is saved as three lists (`barLeft`, `barCenter`, `barRight`), the widgets with a divider before them (`barDividers`) and the widgets starting a group shown only on hover (`barCollapsed`) or off (`barGroupsOff`), and the disabled widgets (`barDisabled`), in `config/Settings.json`; a widget listed twice or unknown is ignored.

Bar position picks which edge of the screen the bar is anchored to.
Either way, the top and bottom margins keep their own meaning: whichever is on the side the bar is anchored to is the gap between the bar and that edge, and the other becomes extra room kept free on the far side of the bar (the bar reserves its height plus this much, so windows start that much further away), on top of your compositor's own gaps;
at 0 the layout is what it was without the setting.
Popups that open from the bar's own widgets (the clock, the tray, a widget's tooltip) open upward instead of downward when the bar is at the bottom, so they always open toward the middle of the screen.
The text settings apply to all text and icons in the shell: the weight is what the font offers (a font without that weight uses the nearest it has), the outline is drawn in the accent color, and letter spacing and capitalization change the width of the text (so the bar's contents move).
The settings are grouped in categories, shown as a column of buttons on the left of the panel, each an icon with its name (appearance, text, top bar, bar widgets, wallpaper, notifications, OSD, lock screen, launcher, panels, chat AI, general); click one to show its settings, whose name is the panel's heading.
**Appearance** has three tabs under its name: **General** (the widgets' look, the gap and the curved joins), **Blur** (the blur and Hyprland's blur options) and **Windows** (Hyprland's window look, synced with the shell's on request).
**Bar widgets** has a **Layout** tab (the bar's layout, below) and a **Widgets** tab for the widgets with settings of their own: a dropdown lists them (**Workspaces**, **Window title**, **Clock**, **CPU**, **RAM**, **Disk**, **Gmail**, **Network**, **Network connection**, **Bluetooth**, **Printer**, **Volume**, **Zoom**) and the picked widget's settings show under it, with a **Reset** button and **defaults** row for that widget only;
so does **Panels**: **Placement** (where each panel opens) and a tab for each panel with settings of its own, named after it (**App switcher**, **Clock**);
click one, or press **Tab / Shift+Tab**, to switch.

The panel is 920 px wide, or wider (within the screen) when the widest row of the category needs it, as with the longer French names, so it follows the language, the font size and the font.
A category with more rows than fit (the widgets, mostly) scrolls: with the wheel, or by moving the selection with the keys, which keeps it in view.
Click or drag a slider (the font, the wallpaper transition and the pop-up position each open a list: click an entry to pick it, or scroll for more;
the fonts are drawn in their own font, the positions with a small screen icon), or use the keys: **↑/↓** select a row, **←/→** adjust it (**Shift** for bigger steps), **Page Up/Page Down** switch category, **Tab/Shift+Tab** go through everything on the page one by one (each button, check box and field of a row, then the next row, around at the ends), **Ctrl+Tab/Ctrl+Shift+Tab** switch tab (in the categories that have tabs), **Enter** opens the list of a font, transition or position row (then **↑/↓**, **Page Up/Page Down**, **Home/End** move in it, **Enter** picks, **Escape** closes just the list);
on the font style row, **←/→** move between the buttons and **Enter** (or **Space**) switches one, **Escape** closes.
**Search:** the field above the categories (click it, or press **Ctrl+F** or **/**) lists the rows of every page whose name, tooltip, check boxes, setting key or page name hold every word typed, case and accents aside ("theme" finds "Thème"), grouped by page under a title saying where it is ("Bar widgets › Widgets › Clock"); a page whose name matches also gets a row of its own first, the way to the pages of lists (profiles, search engines, web apps). **↓** or **Enter** goes from the field to the rows and **↑** on the first row goes back; **Enter** on a row, or a click on it (or on its page's title), opens its page with that row selected. **Escape** clears the search (a second one closes the panel), and so does picking a category. The search is cleared when the panel closes.
**Reset** (top right, next to the category's name) puts that category (or that tab) back to the settings of the current profile (see Profiles below; Factory means the built-in values, which are in [config/Defaults.qml](../config/Defaults.qml), which nothing writes to). For the General category that includes the language.

**Profiles:** the Profiles category (above General) saves the whole configuration under a name, to switch between looks later. A profile holds every setting, the language, the theme in use and the wallpapers (each monitor's own; a profile saved before this was kept leaves the wallpapers as they are, and Factory too). Type a name in the first row and press Enter to save (an existing name is replaced). Each saved profile has an **Apply** button and a **Delete** button (Left / Right to move between them; the Delete key also deletes), which asks first with **Confirm** and **Cancel** in the row (Escape cancels); deleting the current profile applies Factory. The profile saved or applied last (Factory while there is none) is marked "(current)" and has a **Save** button too, which saves the current settings into it (after the same Confirm / Cancel question), although the settings may have changed since it was applied. The first profile, **Factory**, is built in: every setting at its built-in value, the language automatic and the automatic theme. It can only be applied: it has no Delete or Save button, and no saved profile can be named "factory". Profiles are kept in `config/Profiles.json` (git-ignored); what you saved as "my defaults" before profiles existed (`config/UserDefaults.json`) became a profile named "defaults" the first time the shell started with this version; a setting a profile lacks (one added since) takes its built-in value when it is applied. Calls from a script: `profiles list` (JSON), `profiles save "<name>"`, `profiles apply "<name>"`, `profiles remove "<name>"`.
Neither the font size nor the icons (tray and active window) depend on the bar height, so a large font in a low bar can overflow the pills, and a very tall bar with big margins can make the bar's three groups collide.

Values live in [config/Settings.qml](../config/Settings.qml), which `Theme` reads, so to make another value adjustable add it there (its built-in default in [config/Defaults.qml](../config/Defaults.qml), limits, property), point `Theme` at it, and add a row (with its `category`) in [modules/Settings/SettingsPages.qml](../modules/Settings/SettingsPages.qml) and its label in [config/Translations.qml](../config/Translations.qml).

### From a script

Every call is `quickshell -p . ipc call settings <command> …`.

- `set <key> <value>`: a number setting (out-of-range values are clamped) or a yes/no one (1 or 0), see below.
- `choose <key> <value>`: a setting with a list of choices (a value not in the list is ignored), a color or a text, see below.
- `get <key>`, `getChoice <key>` (for the font family and capitalization too).
- A plugin's settings are keyed `<plugin>.<name>`, e.g. `choose emoji.placement center`; `map` lists them with the others. Plugins are turned on and off with the `plugins` IPC calls (see [plugins.md](plugins.md)).
- `open <page>`: open the settings panel on a page, named as for `resetPage` (their ids are in `map`), or on a category with tabs by its first tab's name.
- `map`: the settings panel's map as JSON: its pages (id and name, as `Category > Tab`), each setting's page and name there, and each bar widget's name, in the current language.
- `reset`: every category, the language and the theme, to the current profile.
- `resetPage <category>`: one page, to the current profile.
- `factoryReset`: applies the Factory profile (the built-in values for every category, the language and the theme), without asking.
- The bar's layout:
  - `place <widget> <zone> [position]`: zone `left`, `center`, `right` or `off`; position from 0, or -1 for the end.
  - `widgetShown <widget> <1|0>`: put a widget on the bar, back where it was, or take it off.
  - `widgetEnabled <widget> <1|0>`: enable a widget (loaded again, back where it was) or disable it (off the bar, and its feature and IPC calls unloaded). `place` on a disabled widget enables it. A plugin's widget is enabled or disabled with its plugin.
  - `move <widget> <steps>`: negative for earlier.
  - `divider <widget> <1|0>`: the divider before a widget.
  - `group <widget> <on|hover|off>`: the mode of the group that widget is in.
  - `moveGroup <widget> <steps>`: move the group that widget is in earlier or later in its pill.
  - `layout`: prints the layout and dividers as JSON.
- The web apps: `webApps` (prints them as JSON), `addWebApp <name> <url>`, `removeWebApp <index>`, `moveWebApp <index> <steps>`, `webAppOn <index> <1|0>`, `webAppFloating <index> <1|0>` (opens it in a floating window or not; index from 0).

**Keys, kinds and values.** `map` lists everything the calls above take, in the current language, so nothing here goes stale:

```sh
quickshell -p . ipc call settings map | jq -r '.settings | to_entries[] | "\(.key)  \(.value.kind)  \(.value.range // "")  \(.value.name)"'
quickshell -p . ipc call settings map | jq '.choices.barPosition'   # the values of a choice
quickshell -p . ipc call settings map | jq -r '.pages[].id'         # the pages resetPage and open take
quickshell -p . ipc call settings map | jq -r '.widgets | keys[]'   # the widgets place and the layout calls take
```

Each setting has a `kind`:

- `number` (`set`): clamped to its `range`; `fontWeight` is rounded to hundreds.
- `yes/no` (`set`, 1 or 0).
- `choice` (`choose`): a value not in its list in `choices` is ignored.
- `color` (`choose`): a `#rrggbb` color (`customBackground`, `customPill`, `customBorder`, `customText`, `customAccent`).
- `list`: the bar's layout, the web apps and the other lists, which have calls of their own (above) or are edited in the panel, not set with `set` or `choose`.
- `text` (`choose`):
  - `weather.location` (the weather plugin's): a place's name (`""` for automatic).
  - `gmail.address` (the Gmail plugin's): the Gmail address watched (`""` for none); its app password is typed in the settings, not set here.
  - `webAppCommand`: the command opening a web app, `%s` for its address (`""` for the default).
  - `cpuAction`, `ramAction`, `diskAction`, `networkAction`, `connectionAction`, `bluetoothAction`, `volumeAction`: the command a click on the widget runs (`""` for nothing), or `webapp:<name>` to open a web app; `<widget>ActionTerminal` (yes/no) runs it in a terminal. A plugin widget's are its own settings, e.g. the Gmail plugin's `gmail.action` (`""` opens Gmail in the browser), `gmail.actionTerminal` and `gmail.actionFloating`, the window title plugin's `activeWindow.action`, and the printer plugin's `printer.action`…
  - `chatAiDefaultProvider`: a chat AI provider's id (`anthropic`, `openai`, or an added one's), `""` for the first one that can be asked.
  - `fontFamily` and `monoFontFamily`: any installed font family, e.g. `settings choose fontFamily "DejaVu Sans Mono"`.
    The panel's list only has the Nerd Font families, since the icons are Nerd Font glyphs.
    Qt only reads the installed fonts when the shell starts, so restart the shell after installing or removing one.

`panelPlacement` is a choice of its own: it takes the panel placements (`center`, `center-left`, `center-right`, `bar-left`, `bar-center`, `bar-right`, `opposite-left`, `opposite-center`, `opposite-right`) and sets every panel's placement at once; `getChoice` gives theirs when they all match, `each` otherwise.

The wallpaper transition and its duration apply the next time a wallpaper is applied (they are the `awww img` `--transition-type` and `--transition-duration`), including when the shell restores the last one at startup.

## Localization

The shell speaks **English**, **French** and **Spanish**.
By default it follows the system language (`LC_ALL`, `LC_MESSAGES` or `LANG`; English if that isn't one of them).
The language can be chosen in the settings panel (General), and the choice is remembered in `config/LocaleState.json` (git-ignored).
It can also be set from a key binding or a script (`toggle` goes to the next language, English → French → Spanish):

```sh
quickshell -p . ipc call language set es      # or en, fr, or auto to follow the system again
quickshell -p . ipc call language toggle
quickshell -p . ipc call language get
```

Everything is switched at once: texts, dates and month/day names, decimal separators, and units (Gio / GiB). The week still starts on Monday in both.

The launcher's application names, descriptions and keywords follow the shell's language too, not the system's: every `.desktop` file carries all its translations (`Comment[fr]=...`), so [services/DesktopLocale.qml](../services/DesktopLocale.qml) reads them straight from the files (the user's and system's `applications` directories, in priority order) and picks the best one for the current language (`language_COUNTRY`, then `language`, then the untranslated text), instead of the single language Quickshell reads at startup.
Searching matches the translated name and keywords as well as the untranslated name ("files" still finds Fichiers).
The files are read again each time the launcher opens; an application with no readable file falls back to Quickshell's own text.

The texts are in [config/Translations.qml](../config/Translations.qml), one dictionary per language with dotted keys (`power.logout`); [config/I18n.qml](../config/I18n.qml) looks them up with `I18n.tr("key", args...)`, replacing `{0}`, `{1}`... and choosing between `one` / `other` forms for counts.
A key missing from a language falls back to English, then shows the key itself.
To add a language: add a dictionary with the same keys as `en` (including `format.locale`, `format.decimal`, `format.units`, `format.date.long`, `format.date.short`, `format.date.numeric`, `format.time`, `format.timeSeconds`) and list its code in `I18n.supported`.
Use `I18n.tr` for any new visible text rather than a literal.
