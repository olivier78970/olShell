pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// The look-and-feel values the user can adjust from the settings panel,
// saved in Settings.json. Theme reads them from here, so a change shows up
// everywhere at once. The language is handled by I18n.
Singleton {
  id: root

  // The built-in value of each setting (see Defaults.qml): what is used when
  // nothing has been saved, and to make up for a value that isn't valid.
  readonly property var defaults: Object.assign({}, Defaults.values, root.pluginDefaults)
  // The plugins' settings (see config/Plugins.qml), keyed "<plugin>.<name>":
  // their built-in values, their ranges and their choices, merged into
  // `defaults`, `limits` and `choices` so they work like the shell's own.
  readonly property var pluginDefaults: root.pluginSpecField("default")
  readonly property var pluginLimits: root.pluginSpecField("limits")
  readonly property var pluginChoices: {
    const choices = root.pluginSpecField("choices")
    // A choice list given by name is one of this file's lists.
    for (const key of Object.keys(choices)) if (typeof choices[key] === "string") choices[key] = root[choices[key]] ?? []
    return choices
  }

  // Field `field` of each plugin setting that has it, by key.
  function pluginSpecField(field) {
    const values = {}
    for (const key of Object.keys(Plugins.settingSpecs)) {
      const value = Plugins.settingSpecs[key][field]
      if (value !== undefined) values[key] = value
    }
    return values
  }

  // Whether `key` is a plugin's setting (they hold a dot; the shell's own don't).
  function isPluginKey(key) {
    return typeof key === "string" && key.includes(".")
  }

  // [minimum, maximum] of each setting, for the panel's sliders and to keep
  // a hand-edited file from breaking the layout.
  readonly property var limits: Object.assign({}, root.ownLimits, root.pluginLimits)
  readonly property var ownLimits: ({
    radius: [0, 30],
    curvedJoinsRadius: [0, 60],
    opacity: [0, 1],
    blurSize: [1, 20],
    blurPasses: [1, 8],
    blurNoise: [0, 0.2],
    blurContrast: [0, 2],
    blurBrightness: [0, 2],
    blurVibrancy: [0, 1],
    blurAcrylicAberration: [0, 0.25],
    blurAcrylicBulb: [4, 256],
    blurAcrylicClarity: [0, 1],
    blurAcrylicRefraction: [0, 48],
    blurAcrylicTintAlpha: [0, 1],
    blurAuroraColor1Alpha: [0, 1],
    blurAuroraColor2Alpha: [0, 1],
    blurAuroraIntensity: [0, 1],
    blurAuroraSpeed: [0, 10],
    blurDropsSpeed: [0, 10],
    blurFluidColorAlpha: [0, 1],
    blurFluidDistortion: [0, 10],
    blurFluidFill: [0, 1],
    blurFluidMass: [0.1, 10],
    blurFluidPrecision: [0.5, 8],
    blurFluidSpeed: [0, 10],
    blurFluidTurbulence: [0, 5],
    blurHazeIntensity: [0, 1],
    blurHazeIridescence: [0, 1],
    blurShimmerSpeed: [0, 10],
    blurRippleDuration: [0.05, 5],
    blurRippleRadius: [1, 1000],
    blurRippleStrength: [0, 32],
    blurRippleWidth: [1, 200],
    blurWaterDamping: [0, 1],
    blurWaterDuration: [0.5, 60],
    blurWaterRadius: [1, 1000],
    blurWaterSpeed: [0, 10],
    blurWaterStrength: [0, 32],
    blurGlassRefraction: [0, 20],
    blurGlassRoughness: [0, 1],
    blurGlassSize: [4, 512],
    windowBorderWidth: [0, 10],
    windowRounding: [0, 30],
    windowGapsIn: [0, 40],
    windowGapsOut: [0, 80],
    windowTitleTabHeight: [14, 36],
    windowActiveOpacity: [0.1, 1],
    windowShadowRange: [0, 60],
    windowShadowPower: [1, 4],
    windowShadowOpacity: [0, 1],
    windowInactiveOpacity: [0.1, 1],
    // Each app's own opacities in appOpacities (not a setting of its own).
    appOpacity: [0.1, 1],
    spacing: [0, 40],
    barHeight: [28, 72],
    animationDuration: [50, 600],
    hyprlandAnimationDuration: [0.25, 4],
    barAutoHideDelay: [0, 3000],
    barMarginTop: [0, 100],
    barMarginBottom: [0, 100],
    barMarginLeft: [0, 300],
    barMarginRight: [0, 300],
    panelGap: [0, 50],
    frameSize: [0, 60],
    frameRadius: [0, 60],
    barRadius: [0, 60],
    workspaceCount: [1, 20],
    borderWidth: [0, 6],
    fontSize: [10, 32],
    appFontSize: [8, 24],
    alacrittyFontSize: [6, 32],
    fontWeight: [100, 900],
    fontLetterSpacing: [-2, 6],
    wallpaperDuration: [0.5, 10],
    wallpaperSideCount: [1, 5],
    themeSideCount: [1, 5],
    notificationTimeout: [2, 30],
    notificationMax: [1, 8],
    lockTimeout: [0, 60],
    launcherResults: [3, 20],
    launcherHistory: [0, 10],
    launcherGridIconSize: [24, 128],
    dockIconSize: [24, 72],
    dockHoverZoom: [100, 200],
    dockSpacing: [0, 24],
    dockAutoHideDelay: [0, 3000],
    dockMarginTop: [0, 100],
    dockMarginBottom: [0, 100],
    dockMarginLeft: [0, 300],
    dockMarginRight: [0, 300],
    launcherGridColumns: [3, 10],
    launcherGridRows: [1, 10],
    chatAiHistory: [0, 200],
    switcherIconSize: [24, 96],
    switcherMaxShown: [3, 20],
    osdMargin: [0, 400],
    volumeOsdMargin: [0, 400],
    lockKeysOsdMargin: [0, 400],
    // matugen takes -1 to 1, but below 0 it turns the text a dim grey that is
    // hard to read on the background.
    matugenContrast: [0, 1],
    matugenLightness: [-1, 1]
  })

  // Where an OSD can be put on the screen: the vertical place, a dash, the
  // horizontal one.
  // How a picker's carousel can lay out its cards (see
  // components/CarouselCard.qml).
  readonly property var carouselStyles: ["coverflow", "gentle", "fan", "deck", "row"]
  readonly property var osdPositions: ["bottom-center", "bottom-left", "bottom-right", "center-center", "center-left", "center-right", "top-center", "top-left", "top-right"]

  // Where a full-screen panel opens: centered on the screen, or only
  // vertically against its left or right edge, attached to the bar at its
  // left end, in its middle or at its right end, or the same against the
  // screen's opposite edge.
  readonly property var panelPlacements: ["center", "center-left", "center-right", "bar-left", "bar-center", "bar-right", "opposite-left", "opposite-center", "opposite-right"]

  // The values a setting can only take one of, in the order the panel lists
  // them. The wallpaper transitions are those of `awww img
  // --transition-type` ("simple" is left out: "fade" is the same, tunable, and
  // "none" already changes the wallpaper at once). The matugen schemes are
  // those of `matugen image --type` (without the "scheme-" prefix), and the
  // sources are the colors of `--prefer`, plus "dominant" (the image's most
  // common color, `--source-color-index 0`). The accents and pill levels are
  // matugen's primary / secondary / tertiary colors and its
  // surface_container_* ones ("normal" is surface_container).
  readonly property var choices: Object.assign({}, root.ownChoices, root.pluginChoices)
  readonly property var ownChoices: ({
    barPosition: ["top", "bottom", "left", "right"],
    dockMonitors: ["all", "main", "focused"],
    dockApps: ["all", "monitor"],
    dockSize: ["compact", "full"],
    dockPosition: ["top", "bottom", "left", "right", "top-left", "top-right", "bottom-left", "bottom-right", "left-top", "right-top", "left-bottom", "right-bottom"],
    barStyle: ["widgets", "full"],
    cpuLayout: ["auto", "vertical", "horizontal"],
    ramLayout: ["auto", "vertical", "horizontal"],
    diskLayout: ["auto", "vertical", "horizontal"],
    volumeLayout: ["auto", "vertical", "horizontal"],
    networkLayout: ["auto", "vertical", "horizontal"],
    hyprlandWindowStyle: ["config", "popin", "slide", "gnomed"],
    windowTitleTabPosition: ["topLeft", "topCenter", "topRight", "bottomLeft", "bottomCenter", "bottomRight", "rightTop", "rightCenter", "rightBottom", "leftTop", "leftCenter", "leftBottom"],
    hyprlandWorkspaceStyle: ["config", "slide", "slidevert", "fade", "slidefade", "slidefadevert"],
    launcherTab: ["all", "apps", "games", "files", "web", "webApps"],
    clockDate: ["long", "short", "numeric", "none"],
    fontCaps: ["none", "upper", "lower", "small"],
    notificationPosition: ["top-right", "top-center", "top-left", "center-right", "center-left", "bottom-right", "bottom-center", "bottom-left"],
    osdPosition: root.osdPositions,
    volumeOsdPosition: root.osdPositions,
    lockKeysOsdPosition: root.osdPositions,
    panelPlacement: ["each"].concat(root.panelPlacements),
    launcherPlacement: root.panelPlacements,
    settingsPlacement: root.panelPlacements,
    shortcutsPlacement: root.panelPlacements,
    wallpaperPlacement: root.panelPlacements,
    themePlacement: root.panelPlacements,
    powerPlacement: root.panelPlacements,
    notificationActionsPlacement: root.panelPlacements,
    switcherPlacement: root.panelPlacements,
    clockPlacement: root.panelPlacements,
    notificationCenterPlacement: root.panelPlacements,
    chatAiPlacement: root.panelPlacements,
    switcherOrientation: ["vertical", "horizontal"],
    switcherScope: ["all", "workspace", "monitor"],
    blurVariant: ["kawase", "acrylic", "aurora", "drops", "fluid_jar", "frost", "haze", "heat_shimmer", "prism", "ripple", "water"],
    agentDefault: ["claude", "codex", "grok", "antigravity", "opencode", "kilo", "pi"],
    agentClick: ["cli", "desktop", "none"],
    agentMiddleClick: ["cli", "desktop", "none"],
    wallpaperCarousel: root.carouselStyles,
    themeCarousel: root.carouselStyles,
    wallpaperTransition: ["fade", "none", "left", "right", "top", "bottom", "wipe", "wave", "grow", "center", "outer", "any", "random"],
    matugenScheme: ["tonal-spot", "content", "fidelity", "vibrant", "expressive", "fruit-salad", "rainbow", "neutral", "monochrome"],
    matugenSource: ["saturation", "dominant", "less-saturation", "darkness", "lightness"],
    themeMode: ["dark", "light"],
    matugenAccent: ["primary", "secondary", "tertiary"],
    themePill: ["lowest", "low", "normal", "high", "highest"],
    themeAccent: ["default"].concat(ThemePresets.accentNames)
  })

  // The colors, which only take a "#rrggbb" color: the custom theme's, and
  // the acrylic blur's tint.
  readonly property var colorKeys: ["customBackground", "customPill", "customBorder", "customText", "customAccent", "blurAcrylicTint", "blurAuroraColor1", "blurAuroraColor2", "blurFluidColor"]

  function validColor(value) {
    return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value.trim())
  }

  // Corner radius of every rounded item, in pixels.
  readonly property int radius: root.valid("radius", file.adapter.radius)
  // Opacity of pills, popups and panels (0 to 1).
  readonly property real opacity: root.valid("opacity", file.adapter.opacity)
  // Space between the widgets of a pill.
  readonly property int spacing: root.valid("spacing", file.adapter.spacing)
  // Whether every monitor has a bar; off, only barMonitor does (the other
  // bars are not built, so their memory is freed).
  readonly property bool barAllMonitors: root.valid("barAllMonitors", file.adapter.barAllMonitors)
  // The name of the monitor that keeps its bar while barAllMonitors is off, or
  // "" for the main monitor.
  readonly property string barMonitor: root.valid("barMonitor", file.adapter.barMonitor)
  // The monitor that has the bar without barAllMonitors: barMonitor while it
  // is connected, else the main monitor, so there is always one bar.
  readonly property string activeBarMonitor: root.barMonitor !== "" && Hyprland.monitors.values.some(monitor => monitor.name === root.barMonitor)
    ? root.barMonitor : root.activeMainMonitor
  // Whether the monitor `name` has a bar.
  function barShownOn(name) {
    return root.barAllMonitors || name === root.activeBarMonitor
  }
  // Whether the bar tucks itself away until the pointer reaches the edge of
  // the screen it's anchored to.
  readonly property bool barAutoHide: root.valid("barAutoHide", file.adapter.barAutoHide)
  // Whether the shell animates (the bar widgets' popups and the panels coming
  // and going, the auto-hiding bar sliding in and out), and how long one
  // animation takes, in ms.
  readonly property bool animations: root.valid("animations", file.adapter.animations)
  readonly property int animationDuration: root.valid("animationDuration", file.adapter.animationDuration)
  // Hyprland's animations, on top of its config's (see
  // services/HyprlandAnimations.qml): whether they run, how many times as
  // long as the config's they last (2: twice as long, 0.5: half), and the
  // style of the
  // windows' and the workspaces' (one of choices; "config" keeps the
  // config's).
  readonly property bool hyprlandAnimations: root.valid("hyprlandAnimations", file.adapter.hyprlandAnimations)
  readonly property real hyprlandAnimationDuration: root.valid("hyprlandAnimationDuration", file.adapter.hyprlandAnimationDuration)
  // Whether every Hyprland animation takes the shell's animation duration
  // instead (the multiplier above then has no effect).
  readonly property bool hyprlandAnimationSame: root.valid("hyprlandAnimationSame", file.adapter.hyprlandAnimationSame)
  readonly property string hyprlandWindowStyle: root.valid("hyprlandWindowStyle", file.adapter.hyprlandWindowStyle)
  readonly property string hyprlandWorkspaceStyle: root.valid("hyprlandWorkspaceStyle", file.adapter.hyprlandWorkspaceStyle)
  // How long, in milliseconds, the pointer has to be away from the bar (and
  // its margins) before it's tucked away again.
  readonly property int barAutoHideDelay: root.valid("barAutoHideDelay", file.adapter.barAutoHideDelay)
  // Which edge of the screen the bar is on. The top/bottom margins keep
  // their meaning either way: whichever is on the side the bar is anchored
  // to is the gap between the bar and that edge, and the other becomes
  // extra room kept free on the far side of the bar, before windows start.
  readonly property string barPosition: root.valid("barPosition", file.adapter.barPosition)
  readonly property int barHeight: root.valid("barHeight", file.adapter.barHeight)
  readonly property int barMarginTop: root.valid("barMarginTop", file.adapter.barMarginTop)
  readonly property int barMarginBottom: root.valid("barMarginBottom", file.adapter.barMarginBottom)
  readonly property int barMarginLeft: root.valid("barMarginLeft", file.adapter.barMarginLeft)
  readonly property int barMarginRight: root.valid("barMarginRight", file.adapter.barMarginRight)
  // Space between elements flush against each other: the bar and the panels
  // attached to it (the clock and notification panels, the wallpaper and theme
  // pickers), its widgets' menus and tooltips, and the notification pop-ups
  // under it; a submenu and its menu; and the pop-ups between themselves. 0 keeps them flush, their borders
  // overlapping (and lets them join with curves, see curvedJoins).
  readonly property int panelGap: root.valid("panelGap", file.adapter.panelGap)
  // The thickness of the frame drawn along the screen's edges (see
  // modules/Frame/ScreenFrame.qml), in pixels: 0 draws none.
  readonly property int frameSize: root.valid("frameSize", file.adapter.frameSize)
  // Whether that frame also runs along the bar's side of the screen (past
  // the bar), or only along the three others, up to the bar.
  readonly property bool frameBarSide: root.valid("frameBarSide", file.adapter.frameBarSide)
  // The radius of that frame's inner corners and of its curves into the bar,
  // in pixels, or with frameRadiusSame the widgets' own radius (see
  // Theme.frameRadius).
  readonly property int frameRadius: root.valid("frameRadius", file.adapter.frameRadius)
  readonly property bool frameRadiusSame: root.valid("frameRadiusSame", file.adapter.frameRadiusSame)
  // Whether surfaces flush against each other join with concave corners
  // (see components/Fillet.qml): the panels attached to the bar and the
  // widgets' menus and tooltips curve out of it (in the "full" bar style),
  // and submenus into their menu - all only with no gap set and no border
  // (borderWidth 0; see Theme.curvedJoins).
  readonly property bool curvedJoins: root.valid("curvedJoins", file.adapter.curvedJoins)
  // The radius of those curves, in pixels, or with curvedJoinsRadiusSame the
  // widgets' own radius (see Theme.joinRadius).
  readonly property int curvedJoinsRadius: root.valid("curvedJoinsRadius", file.adapter.curvedJoinsRadius)
  readonly property bool curvedJoinsRadiusSame: root.valid("curvedJoinsRadiusSame", file.adapter.curvedJoinsRadiusSame)
  // How many workspace indicators the bar's workspaces widget shows (1 to
  // this number).
  readonly property int workspaceCount: root.valid("workspaceCount", file.adapter.workspaceCount)
  // Whether the bar shows as many as the Hyprland config sets up instead
  // (see services/WorkspaceRules.qml's shownCount).
  readonly property bool workspaceCountFromHyprland: root.valid("workspaceCountFromHyprland", file.adapter.workspaceCountFromHyprland)
  // Whether each bar's workspaces widget shows only the workspaces the
  // Hyprland config binds to that bar's monitor, and that monitor's own
  // active workspace (see services/WorkspaceRules.qml's idsForMonitor).
  readonly property bool workspacesPerMonitor: root.valid("workspacesPerMonitor", file.adapter.workspacesPerMonitor)
  // With workspacesPerMonitor, the workspace count of the monitors that have
  // one of their own, by monitor name; the others use workspaceCount. The
  // count slider sets the focused monitor's (see set()).
  readonly property var workspaceCountByMonitor: root.valid("workspaceCountByMonitor", file.adapter.workspaceCountByMonitor)

  // Where the monitors sit on the desktop and their mode, by monitor name
  // ({ x, y, mode, scale, mirror, bitdepth, hdr, sdr }, each optional), put back by services/MonitorLayout.qml;
  // what is missing here stays as the Hyprland config has it.
  readonly property var monitorPositions: root.valid("monitorPositions", file.adapter.monitorPositions)

  // The names of the monitors turned off, which Hyprland stops using (see
  // services/MonitorLayout.qml). The last monitor left on is never turned off.
  readonly property var disabledMonitors: root.valid("disabledMonitors", file.adapter.disabledMonitors)
  // The screens the shell draws on: Quickshell's, less those turned off in
  // the settings. Hyprland turns a monitor the shell turned off back on at
  // each config reload (matugen reloads it on every wallpaper change), until
  // MonitorLayout turns it off again a moment later: left in, it got a bar, a
  // dock and the rest, built and destroyed at once, which crashed Quickshell.
  // Every window made per screen (the Variants over the screens) uses this.
  readonly property var screens: Quickshell.screens.filter(screen => !root.disabledMonitors.includes(screen.name))

  // The workspace count of the monitor `name`.
  function workspaceCountFor(name) {
    return root.workspaceCountByMonitor[name] ?? root.workspaceCount
  }
  // "widgets": the bar itself is transparent and each widget pill has its
  // own background. "full": the bar has one continuous background instead
  // and the pills' own backgrounds are transparent. Either way, `opacity`
  // fades whichever background is actually drawn.
  readonly property string barStyle: root.valid("barStyle", file.adapter.barStyle)
  // The corner radius of the bar's own background in the "full" style, in
  // pixels, or with barRadiusSame the widgets' own radius (see Theme.barRadius).
  readonly property int barRadius: root.valid("barRadius", file.adapter.barRadius)
  readonly property bool barRadiusSame: root.valid("barRadiusSame", file.adapter.barRadiusSame)
  // Width of the outline around surfaces; 0 for none.
  readonly property int borderWidth: root.valid("borderWidth", file.adapter.borderWidth)
  // Whether that outline stays fully opaque instead of fading with the
  // widget opacity.
  readonly property bool borderOpaque: root.valid("borderOpaque", file.adapter.borderOpaque)
  // Whether Hyprland blurs what's behind every surface the widget opacity
  // can fade (the bar, pills, popups, panels, OSDs), see services/Blur.qml.
  readonly property bool blur: root.valid("blur", file.adapter.blur)
  // Hyprland's blur while it's on (its decoration.blur options, set live by
  // services/Blur.qml): its radius and number of passes, the noise, contrast,
  // brightness and vibrancy (color saturation) of what's blurred, and x-ray
  // (blur only the wallpaper behind, not the windows). They are global, so
  // they apply to transparent windows too, not just to the shell.
  readonly property int blurSize: root.valid("blurSize", file.adapter.blurSize)
  readonly property int blurPasses: root.valid("blurPasses", file.adapter.blurPasses)
  readonly property real blurNoise: root.valid("blurNoise", file.adapter.blurNoise)
  readonly property real blurContrast: root.valid("blurContrast", file.adapter.blurContrast)
  readonly property real blurBrightness: root.valid("blurBrightness", file.adapter.blurBrightness)
  readonly property real blurVibrancy: root.valid("blurVibrancy", file.adapter.blurVibrancy)
  readonly property bool blurXray: root.valid("blurXray", file.adapter.blurXray)
  // Hyprland's blur pattern (decoration.blur.variant, one of
  // choices.blurVariant): its default kawase, or an effect that may cost
  // much more GPU and CPU.
  readonly property string blurVariant: root.valid("blurVariant", file.adapter.blurVariant)
  // The acrylic variant's own options (decoration.blur.acrylic): the
  // chromatic separation in its lens (relative), the width of its curved
  // edge and its lens's largest displacement (pixels), how much of the sharp
  // backdrop passes through (0 to 1), and its tint ("#rrggbb") with its
  // alpha (0 to 1), which controls how much light it absorbs.
  readonly property real blurAcrylicAberration: root.valid("blurAcrylicAberration", file.adapter.blurAcrylicAberration)
  readonly property int blurAcrylicBulb: root.valid("blurAcrylicBulb", file.adapter.blurAcrylicBulb)
  readonly property real blurAcrylicClarity: root.valid("blurAcrylicClarity", file.adapter.blurAcrylicClarity)
  readonly property int blurAcrylicRefraction: root.valid("blurAcrylicRefraction", file.adapter.blurAcrylicRefraction)
  readonly property string blurAcrylicTint: root.valid("blurAcrylicTint", file.adapter.blurAcrylicTint)
  readonly property real blurAcrylicTintAlpha: root.valid("blurAcrylicTintAlpha", file.adapter.blurAcrylicTintAlpha)
  // The other variants' own options (decoration.blur.<variant>, and
  // decoration.blur.glass for aurora, drops, heat_shimmer and prism), named
  // after Hyprland's: colors as "#rrggbb" with their alpha (0 to 1) apart,
  // fractions, speeds and durations as they are, pixels whole.
  readonly property string blurAuroraColor1: root.valid("blurAuroraColor1", file.adapter.blurAuroraColor1)
  readonly property real blurAuroraColor1Alpha: root.valid("blurAuroraColor1Alpha", file.adapter.blurAuroraColor1Alpha)
  readonly property string blurAuroraColor2: root.valid("blurAuroraColor2", file.adapter.blurAuroraColor2)
  readonly property real blurAuroraColor2Alpha: root.valid("blurAuroraColor2Alpha", file.adapter.blurAuroraColor2Alpha)
  readonly property real blurAuroraIntensity: root.valid("blurAuroraIntensity", file.adapter.blurAuroraIntensity)
  readonly property real blurAuroraSpeed: root.valid("blurAuroraSpeed", file.adapter.blurAuroraSpeed)
  readonly property real blurDropsSpeed: root.valid("blurDropsSpeed", file.adapter.blurDropsSpeed)
  readonly property string blurFluidColor: root.valid("blurFluidColor", file.adapter.blurFluidColor)
  readonly property real blurFluidColorAlpha: root.valid("blurFluidColorAlpha", file.adapter.blurFluidColorAlpha)
  readonly property real blurFluidDistortion: root.valid("blurFluidDistortion", file.adapter.blurFluidDistortion)
  readonly property real blurFluidFill: root.valid("blurFluidFill", file.adapter.blurFluidFill)
  readonly property real blurFluidMass: root.valid("blurFluidMass", file.adapter.blurFluidMass)
  readonly property real blurFluidPrecision: root.valid("blurFluidPrecision", file.adapter.blurFluidPrecision)
  readonly property real blurFluidSpeed: root.valid("blurFluidSpeed", file.adapter.blurFluidSpeed)
  readonly property real blurFluidTurbulence: root.valid("blurFluidTurbulence", file.adapter.blurFluidTurbulence)
  readonly property real blurHazeIntensity: root.valid("blurHazeIntensity", file.adapter.blurHazeIntensity)
  readonly property real blurHazeIridescence: root.valid("blurHazeIridescence", file.adapter.blurHazeIridescence)
  readonly property real blurShimmerSpeed: root.valid("blurShimmerSpeed", file.adapter.blurShimmerSpeed)
  readonly property real blurRippleDuration: root.valid("blurRippleDuration", file.adapter.blurRippleDuration)
  readonly property int blurRippleRadius: root.valid("blurRippleRadius", file.adapter.blurRippleRadius)
  readonly property int blurRippleStrength: root.valid("blurRippleStrength", file.adapter.blurRippleStrength)
  readonly property int blurRippleWidth: root.valid("blurRippleWidth", file.adapter.blurRippleWidth)
  readonly property real blurWaterDamping: root.valid("blurWaterDamping", file.adapter.blurWaterDamping)
  readonly property real blurWaterDuration: root.valid("blurWaterDuration", file.adapter.blurWaterDuration)
  readonly property int blurWaterRadius: root.valid("blurWaterRadius", file.adapter.blurWaterRadius)
  readonly property real blurWaterSpeed: root.valid("blurWaterSpeed", file.adapter.blurWaterSpeed)
  readonly property int blurWaterStrength: root.valid("blurWaterStrength", file.adapter.blurWaterStrength)
  readonly property int blurGlassRefraction: root.valid("blurGlassRefraction", file.adapter.blurGlassRefraction)
  readonly property real blurGlassRoughness: root.valid("blurGlassRoughness", file.adapter.blurGlassRoughness)
  readonly property int blurGlassSize: root.valid("blurGlassSize", file.adapter.blurGlassSize)
  // Hyprland's window look, which the shell always sets (see
  // services/HyprlandWindows.qml): the windows' border width and corner
  // radius (each its own, or with *Same the shell's border width and widget
  // radius), the gaps between windows (or the shell's panelGap) and around
  // them, and the opacity of the focused window and of the others.
  readonly property int windowBorderWidth: root.valid("windowBorderWidth", file.adapter.windowBorderWidth)
  readonly property bool windowBorderSame: root.valid("windowBorderSame", file.adapter.windowBorderSame)
  // Whether the windows' borders take the shell's colors (the focused one the
  // text color, the others the color of the shell's outlines), replacing the Hyprland config's.
  readonly property bool windowBorderColors: root.valid("windowBorderColors", file.adapter.windowBorderColors)
  readonly property int windowRounding: root.valid("windowRounding", file.adapter.windowRounding)
  readonly property bool windowRoundingSame: root.valid("windowRoundingSame", file.adapter.windowRoundingSame)
  readonly property int windowGapsIn: root.valid("windowGapsIn", file.adapter.windowGapsIn)
  readonly property bool windowGapsInSame: root.valid("windowGapsInSame", file.adapter.windowGapsInSame)
  readonly property int windowGapsOut: root.valid("windowGapsOut", file.adapter.windowGapsOut)
  // Whether every window shows its title in a tab above its top edge, drawn
  // behind the windows (see modules/WindowTitles/WindowTitles.qml), and the
  // tab's height, which the gap above the tiled windows grows by.
  readonly property bool windowTitleTabs: root.valid("windowTitleTabs", file.adapter.windowTitleTabs)
  readonly property int windowTitleTabHeight: root.valid("windowTitleTabHeight", file.adapter.windowTitleTabHeight)
  // Where the tab sits: the side of the window (the first word) and the end
  // of that side it starts from, or its middle (the second); on the left and right sides
  // the tab is turned to run along the side.
  readonly property string windowTitleTabPosition: root.valid("windowTitleTabPosition", file.adapter.windowTitleTabPosition)
  // The side alone: top, bottom, left or right.
  readonly property string windowTitleTabSide: root.windowTitleTabPosition.match(/^(top|bottom|left|right)/)[1]
  readonly property real windowActiveOpacity: root.valid("windowActiveOpacity", file.adapter.windowActiveOpacity)
  // The windows' shadow (services/HyprlandWindows.qml): whether they have
  // one, how far it spreads, how fast it fades out (Hyprland's render power,
  // 1 to 4) and how dark it starts.
  readonly property bool windowShadow: root.valid("windowShadow", file.adapter.windowShadow)
  readonly property int windowShadowRange: root.valid("windowShadowRange", file.adapter.windowShadowRange)
  readonly property int windowShadowPower: root.valid("windowShadowPower", file.adapter.windowShadowPower)
  readonly property real windowShadowOpacity: root.valid("windowShadowOpacity", file.adapter.windowShadowOpacity)
  readonly property real windowInactiveOpacity: root.valid("windowInactiveOpacity", file.adapter.windowInactiveOpacity)
  // Whether each follows the shell's opacity (`opacity`) instead.
  readonly property bool windowActiveOpacitySame: root.valid("windowActiveOpacitySame", file.adapter.windowActiveOpacitySame)
  readonly property bool windowInactiveOpacitySame: root.valid("windowInactiveOpacitySame", file.adapter.windowInactiveOpacitySame)
  // Apps with an opacity of their own, replacing the two above for their
  // windows: { class, active, inactive, activeSame, inactiveSame } each (the
  // class as Hyprland gives it, the opacities from 0.1 to 1, and whether each
  // follows the windows' general one instead).
  readonly property var appOpacities: root.valid("appOpacities", file.adapter.appOpacities)
  // Text size in pixels, and the font of all text and icons (a font family
  // name; the icons are Nerd Font glyphs, so a Nerd Font is the safe choice).
  readonly property int fontSize: root.valid("fontSize", file.adapter.fontSize)
  readonly property string fontFamily: root.valid("fontFamily", file.adapter.fontFamily)
  readonly property string monoFontFamily: root.valid("monoFontFamily", file.adapter.monoFontFamily)
  readonly property bool appFontSync: root.valid("appFontSync", file.adapter.appFontSync)
  readonly property int appFontSize: root.valid("appFontSize", file.adapter.appFontSize)
  readonly property int alacrittyFontSize: root.valid("alacrittyFontSize", file.adapter.alacrittyFontSize)
  // Text style, applied to all text (and the icons, which are text too): the
  // weight (100 thin to 900 black, 400 normal, 700 bold; a font without that
  // weight uses the nearest it has), the space added between letters in
  // pixels, one of choices.fontCaps (as typed / all upper case / all lower
  // case / small capitals), and italic, underline and outline switches.
  readonly property int fontWeight: root.valid("fontWeight", file.adapter.fontWeight)
  readonly property real fontLetterSpacing: root.valid("fontLetterSpacing", file.adapter.fontLetterSpacing)
  readonly property string fontCaps: root.valid("fontCaps", file.adapter.fontCaps)
  readonly property bool fontItalic: root.valid("fontItalic", file.adapter.fontItalic)
  readonly property bool fontUnderline: root.valid("fontUnderline", file.adapter.fontUnderline)
  readonly property bool fontOutline: root.valid("fontOutline", file.adapter.fontOutline)
  // The bar's widgets, by id, in the order the settings panel lists them (the
  // bar draws them from modules/Bar/BarWidgets.qml), and the three places on
  // the bar they can be put in. Every widget is in at most one of them.
  readonly property var widgetIds: ["launcher", "settings", "workspaces", "clock", "wallpaper", "theme", "shortcuts", "tray", "cpu", "ram", "disk", "network", "connection", "bluetooth", "volume", "notifications", "lock", "power", "chatAi", "webApps", "agent"].concat(Plugins.widgetIds)
  readonly property var zones: ["left", "center", "right"]
  // Where each widget is: { left: [ids], center: [ids], right: [ids] }, the
  // widgets of a zone in the order they are drawn. Made from the saved lists
  // with what is not a known widget, or is a second copy, left out; the
  // settings button is put back at the start of the left if it went missing,
  // so the panel stays reachable by clicking.
  readonly property var layout: root.buildLayout(file.adapter.barLeft, file.adapter.barCenter, file.adapter.barRight)
  // The widgets that have a divider drawn before them, when something is shown
  // before them in their pill. A divider goes with its widget when it moves.
  readonly property var dividers: root.valid("barDividers", file.adapter.barDividers)
  // A group is the widgets between two dividers (a widget starts one when it
  // is first in its pill or has a divider before it), and is named by the
  // widget that starts it. Each group is shown ("on"), shown only while the
  // pointer is over its pill ("hover") or never ("off"); these two lists have
  // the widgets that start the "hover" and the "off" groups (a group in neither
  // is "on"). Listing a widget that doesn't start a group (any more) does nothing.
  readonly property var groupModes: ["on", "hover", "off"]
  readonly property var collapsed: root.valid("barCollapsed", file.adapter.barCollapsed)
  readonly property var hiddenGroups: root.valid("barGroupsOff", file.adapter.barGroupsOff)
  // The widgets that are disabled: off the bar, and their feature (panel, service,
  // OSD, IPC calls) isn't loaded at all. The settings button can't be one.
  readonly property var disabledWidgets: root.valid("barDisabled", file.adapter.barDisabled).filter(id => id !== "settings")
  // The plugins turned off, by id (see config/Plugins.qml).
  readonly property var disabledPlugins: root.valid("disabledPlugins", file.adapter.disabledPlugins)
  // How awww changes from one wallpaper to the next (one of choices.wallpaperTransition),
  // and how long it takes, in seconds.
  readonly property string wallpaperTransition: root.valid("wallpaperTransition", file.adapter.wallpaperTransition)
  readonly property real wallpaperDuration: root.valid("wallpaperDuration", file.adapter.wallpaperDuration)
  // How the wallpaper panel shows the wallpapers (one of
  // choices.wallpaperCarousel, see components/CarouselCard.qml), and how
  // many on each side of the selected one.
  readonly property string wallpaperCarousel: root.valid("wallpaperCarousel", file.adapter.wallpaperCarousel)
  readonly property int wallpaperSideCount: root.valid("wallpaperSideCount", file.adapter.wallpaperSideCount)
  // Whether Bing's picture of the day is downloaded into bingWallpaperFolder,
  // at startup and when this is turned on (see services/BingWallpaper.qml).
  readonly property bool bingWallpapers: root.valid("bingWallpapers", file.adapter.bingWallpapers)
  // The folder Bing's picture of the day is downloaded into, which the
  // wallpaper panel lists too while it is on.
  readonly property string bingWallpaperFolder: root.valid("bingWallpaperFolder", file.adapter.bingWallpaperFolder)
  // The folders the wallpaper panel lists pictures from, as typed
  // (comma-separated), and as a list of absolute paths (~ expanded).
  readonly property string wallpaperFolders: root.valid("wallpaperFolders", file.adapter.wallpaperFolders)
  readonly property var wallpaperFolderList: root.folderList(root.wallpaperFolders)
  // Every folder the wallpaper panel lists: those, and Bing's while it is on.
  readonly property var wallpaperListedFolders: root.bingWallpapers ? root.folderList(root.wallpaperFolders + "," + root.bingWallpaperFolder) : root.wallpaperFolderList
  // The same for the theme panel.
  readonly property string themeCarousel: root.valid("themeCarousel", file.adapter.themeCarousel)
  readonly property int themeSideCount: root.valid("themeSideCount", file.adapter.themeSideCount)
  // How matugen builds the "Automatique" palette from the wallpaper: the style
  // of the scheme (one of choices.matugenScheme) and which of the wallpaper's
  // colors it starts from (one of choices.matugenSource).
  readonly property string matugenScheme: root.valid("matugenScheme", file.adapter.matugenScheme)
  readonly property string matugenSource: root.valid("matugenSource", file.adapter.matugenSource)
  // How far matugen pushes the contrast between the "Automatique" colors, from
  // 0 (as designed) to 1 (the most).
  readonly property real matugenContrast: root.valid("matugenContrast", file.adapter.matugenContrast)
  // Whether the themes are dark or light (one of choices.themeMode): the
  // "Automatique" palette, and the fixed themes that have a light version.
  readonly property string themeMode: root.valid("themeMode", file.adapter.themeMode)
  // How much lighter (up to 1) or darker (down to -1) than designed the
  // "Automatique" background is (0 as designed; see services/Matugen.qml for
  // how far that goes in each mode).
  readonly property real matugenLightness: root.valid("matugenLightness", file.adapter.matugenLightness)
  // Which of the "Automatique" palette's colors the shell uses as its accent
  // (one of choices.matugenAccent). Only the shell: the other apps keep their
  // own use of the palette.
  readonly property string matugenAccent: root.valid("matugenAccent", file.adapter.matugenAccent)
  // How much the widgets' background stands out from the background, with
  // every theme (one of choices.themePill): for "Automatique" one of
  // matugen's surface colors, for the others their own, moved toward the
  // background or the text (see ThemePresets.withPillLevel).
  readonly property string themePill: root.valid("themePill", file.adapter.themePill)
  // The apps matugen colors along with the shell, with any theme (see
  // scripts/matugen-run.py). One turned off keeps the colors it last got.
  readonly property bool matugenHyprland: root.valid("matugenHyprland", file.adapter.matugenHyprland)
  readonly property bool matugenZen: root.valid("matugenZen", file.adapter.matugenZen)
  readonly property bool matugenBrave: root.valid("matugenBrave", file.adapter.matugenBrave)
  readonly property bool matugenAlacritty: root.valid("matugenAlacritty", file.adapter.matugenAlacritty)
  readonly property bool matugenGtk: root.valid("matugenGtk", file.adapter.matugenGtk)
  readonly property bool matugenQt: root.valid("matugenQt", file.adapter.matugenQt)
  readonly property bool matugenStarship: root.valid("matugenStarship", file.adapter.matugenStarship)
  // Apps added to those in the settings, each with a matugen template of its
  // own: [{ name, template (the template file), output (the file matugen
  // writes from it), hook (a shell command run after, or ""), on }]. One
  // without a template or an output is kept but not run.
  readonly property var matugenApps: root.valid("matugenApps", file.adapter.matugenApps)
  // The accent of the fixed themes, by the color it is (one of
  // choices.themeAccent; "default" is each theme's own, and so is a color the
  // theme doesn't have; see ThemePresets), and whether the other apps get
  // the exact colors of a fixed or custom theme rather than the palette
  // matugen builds around its accent.
  readonly property string themeAccent: root.valid("themeAccent", file.adapter.themeAccent)
  readonly property bool themeExactApps: root.valid("themeExactApps", file.adapter.themeExactApps)
  // The custom theme's five colors.
  readonly property string customBackground: root.valid("customBackground", file.adapter.customBackground)
  readonly property string customPill: root.valid("customPill", file.adapter.customPill)
  readonly property string customBorder: root.valid("customBorder", file.adapter.customBorder)
  readonly property string customText: root.valid("customText", file.adapter.customText)
  readonly property string customAccent: root.valid("customAccent", file.adapter.customAccent)
  // Notifications: how long a pop-up stays on screen (in seconds, unless the
  // sender asks for another time; urgent ones stay until closed), how many
  // pop-ups are shown at once, and do-not-disturb, which keeps everything but
  // urgent notifications out of sight (they still go to the center).
  readonly property int notificationTimeout: root.valid("notificationTimeout", file.adapter.notificationTimeout)
  readonly property int notificationMax: root.valid("notificationMax", file.adapter.notificationMax)
  readonly property bool notificationDnd: root.valid("notificationDnd", file.adapter.notificationDnd)
  // Where the pop-ups appear on the screen (one of choices.notificationPosition).
  readonly property string notificationPosition: root.valid("notificationPosition", file.adapter.notificationPosition)
  // Where the volume OSD and the lock keys OSD appear on the screen (one of
  // osdPositions each), and how far from the edges they are, in pixels (from
  // the edge of the area the bar leaves free on its side).
  readonly property string volumeOsdPosition: root.valid("volumeOsdPosition", file.adapter.volumeOsdPosition)
  readonly property int volumeOsdMargin: root.valid("volumeOsdMargin", file.adapter.volumeOsdMargin)
  readonly property string lockKeysOsdPosition: root.valid("lockKeysOsdPosition", file.adapter.lockKeysOsdPosition)
  readonly property int lockKeysOsdMargin: root.valid("lockKeysOsdMargin", file.adapter.lockKeysOsdMargin)
  // The same for every OSD at once, and whether each OSD follows it (rather
  // than its own position and distance above).
  readonly property string osdPosition: root.valid("osdPosition", file.adapter.osdPosition)
  readonly property int osdMargin: root.valid("osdMargin", file.adapter.osdMargin)
  readonly property bool volumeOsdSame: root.valid("volumeOsdSame", file.adapter.volumeOsdSame)
  readonly property bool lockKeysOsdSame: root.valid("lockKeysOsdSame", file.adapter.lockKeysOsdSame)
  // Where each full-screen panel opens (one of panelPlacements each, see
  // components/ModalPanel.qml's `placement`).
  readonly property string launcherPlacement: root.valid("launcherPlacement", file.adapter.launcherPlacement)
  readonly property string settingsPlacement: root.valid("settingsPlacement", file.adapter.settingsPlacement)
  readonly property string shortcutsPlacement: root.valid("shortcutsPlacement", file.adapter.shortcutsPlacement)
  readonly property string wallpaperPlacement: root.valid("wallpaperPlacement", file.adapter.wallpaperPlacement)
  readonly property string themePlacement: root.valid("themePlacement", file.adapter.themePlacement)
  readonly property string powerPlacement: root.valid("powerPlacement", file.adapter.powerPlacement)
  readonly property string notificationActionsPlacement: root.valid("notificationActionsPlacement", file.adapter.notificationActionsPlacement)
  readonly property string switcherPlacement: root.valid("switcherPlacement", file.adapter.switcherPlacement)
  readonly property string clockPlacement: root.valid("clockPlacement", file.adapter.clockPlacement)
  readonly property string notificationCenterPlacement: root.valid("notificationCenterPlacement", file.adapter.notificationCenterPlacement)
  readonly property string chatAiPlacement: root.valid("chatAiPlacement", file.adapter.chatAiPlacement)
  // Whether the app switcher lists the windows in a column ("vertical") or
  // side by side ("horizontal", one of choices.switcherOrientation).
  readonly property string switcherOrientation: root.valid("switcherOrientation", file.adapter.switcherOrientation)
  // Which windows it lists (one of choices.switcherScope): all of them, those
  // of the focused workspace, or those of the focused monitor.
  readonly property string switcherScope: root.valid("switcherScope", file.adapter.switcherScope)
  // Whether it lists each app once (its windows gathered, the most recently
  // focused first) rather than each window.
  readonly property bool switcherGroupApps: root.valid("switcherGroupApps", file.adapter.switcherGroupApps)
  // What it shows with each window's icon (under it on a card, beside it in
  // a row): its title, and under it, a line each, its app and its workspace.
  readonly property bool switcherShowTitle: root.valid("switcherShowTitle", file.adapter.switcherShowTitle)
  readonly property bool switcherShowApp: root.valid("switcherShowApp", file.adapter.switcherShowApp)
  readonly property bool switcherShowWorkspace: root.valid("switcherShowWorkspace", file.adapter.switcherShowWorkspace)
  // The size of its icons, in pixels, and how many windows it shows at once
  // before scrolling.
  readonly property int switcherIconSize: root.valid("switcherIconSize", file.adapter.switcherIconSize)
  readonly property int switcherMaxShown: root.valid("switcherMaxShown", file.adapter.switcherMaxShown)
  // Whether releasing its shortcut's modifier switches to the selected
  // window; without it, Enter or a click does.
  readonly property bool switcherReleaseSwitch: root.valid("switcherReleaseSwitch", file.adapter.switcherReleaseSwitch)
  // Whether the horizontal cards show a live picture of each window instead
  // of its icon.
  readonly property bool switcherPreviews: root.valid("switcherPreviews", file.adapter.switcherPreviews)
  // Which tabs the clock panel shows (with none, its agenda still does).
  readonly property bool clockShowAgenda: root.valid("clockShowAgenda", file.adapter.clockShowAgenda)
  // The name of the main monitor, whose wallpaper the Automatic theme's
  // colors follow ("" for the first monitor Hyprland lists).
  readonly property string mainMonitor: root.valid("mainMonitor", file.adapter.mainMonitor)
  // The main monitor in effect: mainMonitor, or the first one Hyprland lists
  // while none is chosen.
  readonly property string activeMainMonitor: root.mainMonitor !== "" ? root.mainMonitor
    : (Hyprland.monitors.values.length > 0 ? Hyprland.monitors.values[0].name : "")

  // The panels' placement settings, which panelPlacement sets all at once.
  readonly property var placementKeys: ["launcherPlacement", "settingsPlacement", "shortcutsPlacement", "wallpaperPlacement", "themePlacement", "powerPlacement", "notificationActionsPlacement", "switcherPlacement", "clockPlacement", "notificationCenterPlacement", "chatAiPlacement"]
    .concat(Object.keys(root.pluginChoices).filter(key => root.pluginChoices[key] === root.panelPlacements))
  // Where every panel opens, when they all open in the same place, or
  // "each" when they don't. Not saved: setting it sets each of them (see
  // set()).
  readonly property string panelPlacement: {
    const placements = root.placementKeys.map(key => root[key])
    return placements.every(placement => placement === placements[0]) ? placements[0] : "each"
  }
  // Minutes without input before the screen locks by itself (0: never).
  readonly property int lockTimeout: root.valid("lockTimeout", file.adapter.lockTimeout)
  // Whether a fullscreen focused window (a game, a film) keeps the screen from
  // locking or blanking by itself.
  readonly property bool lockStayAwakeFullscreen: root.valid("lockStayAwakeFullscreen", file.adapter.lockStayAwakeFullscreen)
  readonly property bool powerConfirm: root.valid("powerConfirm", file.adapter.powerConfirm)
  // The launcher: the tab it opens on (one of choices.launcherTab), and how
  // many results its list is tall enough to show at once (more scroll).
  readonly property string launcherTab: root.valid("launcherTab", file.adapter.launcherTab)
  readonly property int launcherResults: root.valid("launcherResults", file.adapter.launcherResults)
  // How many of the applications last opened the launcher lists first with
  // an empty search (0: none).
  readonly property int launcherHistory: root.valid("launcherHistory", file.adapter.launcherHistory)
  // Whether the dock (modules/Dock/Dock.qml) shows along the bottom of the
  // main monitor: a launcher button and the open applications.
  readonly property bool dock: root.valid("dock", file.adapter.dock)
  // The edge of the screen the dock stands against, centered on it, or a
  // corner: at that end of the top or bottom edge ("top-left"...), or of
  // the left or right edge, the dock in a column ("left-top"...).
  readonly property string dockPosition: root.valid("dockPosition", file.adapter.dockPosition)
  // The monitors with a dock: "all" of them, only the "main" one
  // (activeMainMonitor), or only the "focused" one, the dock following the
  // focus from monitor to monitor.
  readonly property string dockMonitors: root.valid("dockMonitors", file.adapter.dockMonitors)
  // The open applications a dock shows: those with a window anywhere
  // ("all"), or only those with a window on its own monitor ("monitor"),
  // its window dots and clicks then counting only those windows. Pinned
  // applications are always there.
  readonly property string dockApps: root.valid("dockApps", file.adapter.dockApps)
  // The dock's length: as long as its icons ("compact"), or the whole
  // length of its edge but for its margins ("full"), its icons then where
  // dockPosition puts them along it (centered, or at a corner's end).
  readonly property string dockSize: root.valid("dockSize", file.adapter.dockSize)
  // The names of the monitors with a dock (none while it is off): the
  // focused one falls back on the main one while Hyprland names none.
  readonly property var dockScreenNames: {
    if (!root.dock) return []
    if (root.dockMonitors === "all") return Hyprland.monitors.values.map(monitor => monitor.name)
    if (root.dockMonitors === "focused" && Hyprland.focusedMonitor) return [Hyprland.focusedMonitor.name]
    return [root.activeMainMonitor]
  }
  // Whether the dock position `position` is on the edge the bar takes on
  // monitor `name` (the main one when not given): the dock can't share it,
  // though a vertical corner ("left-top"...) touching the bar's edge runs
  // the other way and can.
  function dockOnBarEdge(position, name) {
    return root.barShownOn(name ?? root.activeMainMonitor) && position.split("-")[0] === root.barPosition
  }
  // The dock position in effect on monitor `name`: dockPosition, or the
  // same place on the opposite edge while that is the bar's there (the
  // saved one is kept for when the bar moves).
  function dockPositionOn(name) {
    if (!root.dockOnBarEdge(root.dockPosition, name)) return root.dockPosition
    const parts = root.dockPosition.split("-")
    parts[0] = ({ top: "bottom", bottom: "top", left: "right", right: "left" })[parts[0]]
    return parts.join("-")
  }
  // The dock position in effect on the main monitor (what the settings
  // show).
  readonly property string activeDockPosition: root.dockPositionOn(root.activeMainMonitor)
  // Whether the dock slides away until the pointer reaches its edge, and
  // how long the pointer has to be away from it before it does, in ms.
  readonly property bool dockAutoHide: root.valid("dockAutoHide", file.adapter.dockAutoHide)
  readonly property int dockAutoHideDelay: root.valid("dockAutoHideDelay", file.adapter.dockAutoHideDelay)
  // Whether the dock starts with its button opening the launcher as an icon
  // grid (only while the launcher widget is enabled, too).
  readonly property bool dockLauncher: root.valid("dockLauncher", file.adapter.dockLauncher)
  // The applications always on the dock, first, in this order, by their
  // desktop entry's id: started by a click while none of their windows is
  // open.
  readonly property var dockPinned: root.valid("dockPinned", file.adapter.dockPinned)
  // Whether the dock floats over the windows rather than keeping its room
  // free from them.
  readonly property bool dockOverWindows: root.valid("dockOverWindows", file.adapter.dockOverWindows)
  // The size of the dock's icons, in pixels.
  readonly property int dockIconSize: root.valid("dockIconSize", file.adapter.dockIconSize)
  // How large the dock's hovered icon grows, in percent of its size (100:
  // it doesn't).
  readonly property int dockHoverZoom: root.valid("dockHoverZoom", file.adapter.dockHoverZoom)
  // Whether the dock's hovered icon is highlighted.
  readonly property bool dockHoverHighlight: root.valid("dockHoverHighlight", file.adapter.dockHoverHighlight)
  // The space between the dock's icons, in pixels, or with dockSpacingSame
  // the widget spacing (`spacing`, the Appearance tab's).
  readonly property int dockSpacing: root.valid("dockSpacing", file.adapter.dockSpacing)
  readonly property bool dockSpacingSame: root.valid("dockSpacingSame", file.adapter.dockSpacingSame)
  // The dock's margins, as the bar's, each on its side of the screen: the
  // one on its edge's side from that edge, the opposite one between it and
  // the windows, and the two across, the dock centered between them.
  readonly property int dockMarginTop: root.valid("dockMarginTop", file.adapter.dockMarginTop)
  readonly property int dockMarginBottom: root.valid("dockMarginBottom", file.adapter.dockMarginBottom)
  readonly property int dockMarginLeft: root.valid("dockMarginLeft", file.adapter.dockMarginLeft)
  readonly property int dockMarginRight: root.valid("dockMarginRight", file.adapter.dockMarginRight)
  // Whether the applications and games tabs show an icon grid rather than a list.
  readonly property bool launcherAppGrid: root.valid("launcherAppGrid", file.adapter.launcherAppGrid)
  // The size of the grid's icons, in pixels.
  readonly property int launcherGridIconSize: root.valid("launcherGridIconSize", file.adapter.launcherGridIconSize)
  // How many columns the grid has.
  readonly property int launcherGridColumns: root.valid("launcherGridColumns", file.adapter.launcherGridColumns)
  // How many rows of the grid show at once, the rest scrolling.
  readonly property int launcherGridRows: root.valid("launcherGridRows", file.adapter.launcherGridRows)
  // The bar clock: how it shows the date (one of choices.clockDate: the day
  // and month spelled out, abbreviated, in figures, or no date), and whether
  // the time has seconds (without them the clock only changes once a minute).
  readonly property string clockDate: root.valid("clockDate", file.adapter.clockDate)
  readonly property bool clockSeconds: root.valid("clockSeconds", file.adapter.clockSeconds)
  // How a widget lays itself out: "vertical" (the side-bar look: the CPU, RAM,
  // disk, volume and network speed as a ring around their icon with their
  // figures in their popup, the window title as its icon only with the title
  // on hover), "horizontal" (the top-bar look: figures beside the icon, icon
  // and title), or "auto" (the look of the bar's side: vertical on a left or
  // right bar, horizontal on a top or bottom one).
  readonly property string cpuLayout: root.valid("cpuLayout", file.adapter.cpuLayout)
  readonly property string ramLayout: root.valid("ramLayout", file.adapter.ramLayout)
  readonly property string diskLayout: root.valid("diskLayout", file.adapter.diskLayout)
  readonly property string volumeLayout: root.valid("volumeLayout", file.adapter.volumeLayout)
  readonly property string networkLayout: root.valid("networkLayout", file.adapter.networkLayout)
  // The engines the launcher's web search offers, in order: each
  // { name, url, on } (%s in `url` is where the search goes), or
  // { browser: true, on } for the default browser's own default engine (see
  // services/WebSearch.qml), which is always in the list once. Those not `on`
  // are left out of the launcher.
  readonly property var launcherEngines: root.valid("launcherEngines", file.adapter.launcherEngines)
  // The web apps the bar's web apps widget opens, in order: each
  // { name, url, on, floating }, a site opened with webAppCommand (see
  // services/WebApps.qml), in a floating window when `floating`. Those not
  // `on` are left out of the widget's menu.
  readonly property var webApps: root.valid("webApps", file.adapter.webApps)
  // The command opening a web app: a program and its arguments, %s standing
  // for the app's address (added at the end when there is none). Run without
  // a shell (see services/WebApps.qml); empty puts the default back.
  readonly property string webAppCommand: root.valid("webAppCommand", file.adapter.webAppCommand)
  // The default applications, by kind (see services/DefaultApps.qml, which
  // applies them to ~/.config/mimeapps.list, and scripts/default-apps.py,
  // which lists the MIME types of each kind): each a desktop entry id. The
  // mail client may also be a web app, "webapp:<name>". The terminal is also
  // the one the shell runs terminal applications in (see config/Apps.qml).
  readonly property string defaultBrowser: root.valid("defaultBrowser", file.adapter.defaultBrowser)
  readonly property string defaultMail: root.valid("defaultMail", file.adapter.defaultMail)
  readonly property string defaultFileManager: root.valid("defaultFileManager", file.adapter.defaultFileManager)
  readonly property string defaultTextEditor: root.valid("defaultTextEditor", file.adapter.defaultTextEditor)
  readonly property string defaultTerminal: root.valid("defaultTerminal", file.adapter.defaultTerminal)
  readonly property string defaultImageViewer: root.valid("defaultImageViewer", file.adapter.defaultImageViewer)
  readonly property string defaultVideoPlayer: root.valid("defaultVideoPlayer", file.adapter.defaultVideoPlayer)
  readonly property string defaultMusicPlayer: root.valid("defaultMusicPlayer", file.adapter.defaultMusicPlayer)
  readonly property string defaultPdfViewer: root.valid("defaultPdfViewer", file.adapter.defaultPdfViewer)
  readonly property string defaultArchiveManager: root.valid("defaultArchiveManager", file.adapter.defaultArchiveManager)
  readonly property string defaultTorrentClient: root.valid("defaultTorrentClient", file.adapter.defaultTorrentClient)
  // What a click on a configurable bar widget runs (a program and its
  // arguments, empty for nothing), whether it runs in a terminal and whether
  // its window opens floating in the middle of the screen; see
  // services/WidgetActions.qml.
  readonly property string cpuAction: root.valid("cpuAction", file.adapter.cpuAction)
  readonly property bool cpuActionTerminal: root.valid("cpuActionTerminal", file.adapter.cpuActionTerminal)
  readonly property bool cpuActionFloating: root.valid("cpuActionFloating", file.adapter.cpuActionFloating)
  readonly property string ramAction: root.valid("ramAction", file.adapter.ramAction)
  readonly property bool ramActionTerminal: root.valid("ramActionTerminal", file.adapter.ramActionTerminal)
  readonly property bool ramActionFloating: root.valid("ramActionFloating", file.adapter.ramActionFloating)
  readonly property string diskAction: root.valid("diskAction", file.adapter.diskAction)
  readonly property bool diskActionTerminal: root.valid("diskActionTerminal", file.adapter.diskActionTerminal)
  readonly property bool diskActionFloating: root.valid("diskActionFloating", file.adapter.diskActionFloating)
  readonly property string networkAction: root.valid("networkAction", file.adapter.networkAction)
  readonly property bool networkActionTerminal: root.valid("networkActionTerminal", file.adapter.networkActionTerminal)
  readonly property bool networkActionFloating: root.valid("networkActionFloating", file.adapter.networkActionFloating)
  readonly property string connectionAction: root.valid("connectionAction", file.adapter.connectionAction)
  readonly property bool connectionActionTerminal: root.valid("connectionActionTerminal", file.adapter.connectionActionTerminal)
  readonly property bool connectionActionFloating: root.valid("connectionActionFloating", file.adapter.connectionActionFloating)
  readonly property string bluetoothAction: root.valid("bluetoothAction", file.adapter.bluetoothAction)
  readonly property bool bluetoothActionTerminal: root.valid("bluetoothActionTerminal", file.adapter.bluetoothActionTerminal)
  readonly property bool bluetoothActionFloating: root.valid("bluetoothActionFloating", file.adapter.bluetoothActionFloating)
  // The agent a left click on the agent widget runs the command line of
  // (choices.agentDefault: Claude Code, Codex, Grok Build, Antigravity, opencode, Kilo Code or pi),
  // the folder it starts it in, and whether its terminal window opens
  // floating in the middle of the screen (else tiled).
  readonly property string agentDefault: root.valid("agentDefault", file.adapter.agentDefault)
  // What a left click (the action) and a middle click (the alternative
  // action) on the agent widget do with the default agent
  // (choices.agentClick): run its command line ("cli"), start its desktop
  // app ("desktop"), or nothing ("none").
  readonly property string agentClick: root.valid("agentClick", file.adapter.agentClick)
  readonly property string agentMiddleClick: root.valid("agentMiddleClick", file.adapter.agentMiddleClick)
  readonly property string agentFolder: root.valid("agentFolder", file.adapter.agentFolder)
  readonly property bool agentFloating: root.valid("agentFloating", file.adapter.agentFloating)
  readonly property string volumeAction: root.valid("volumeAction", file.adapter.volumeAction)
  readonly property bool volumeActionTerminal: root.valid("volumeActionTerminal", file.adapter.volumeActionTerminal)
  readonly property bool volumeActionFloating: root.valid("volumeActionFloating", file.adapter.volumeActionFloating)
  // The AI providers the chat AI panel can ask, in order: the built-in ones,
  // { builtin: "anthropic" | "openai" | "xai" | "google", model } (their address and API are
  // fixed, see services/ChatAi.qml), always in the list once, and those
  // added, { id, name, url, model }, OpenAI-compatible servers (`url` their
  // base address, ending with the version: https://api.mistral.ai/v1). `model`
  // is an id from the provider's own list, "" until one is picked. Their API
  // keys are in the secret keyring, under the built-in name or the `id`,
  // never here.
  readonly property var chatAiProviders: root.valid("chatAiProviders", file.adapter.chatAiProviders)
  readonly property var chatAiBuiltins: ["anthropic", "openai", "xai", "google"]

  // Whether `provider` is a valid added provider: an id, a name and a web
  // address.
  function validChatAiProvider(provider) {
    const text = field => typeof field === "string" && field.trim().length > 0
    return provider !== null && typeof provider === "object" && text(provider.id) && text(provider.name)
      && typeof provider.url === "string" && /^https?:\/\/\S+$/.test(provider.url.trim())
  }

  // Changes `fields` ({ model } of any provider, { name, url } of an added
  // one) of provider `index`. Returns false, changing nothing, when that
  // doesn't make a valid provider.
  function setChatAiProvider(index, fields) {
    const list = root.chatAiProviders.map(provider => Object.assign({}, provider))
    if (index < 0 || index >= list.length) return false
    const provider = Object.assign(list[index], fields)
    if (!provider.builtin && !root.validChatAiProvider(provider)) return false
    root.set("chatAiProviders", list)
    return true
  }

  // Adds an OpenAI-compatible provider at the end of the list; false if it
  // isn't valid.
  function addChatAiProvider(name, url) {
    const provider = { id: "custom-" + Date.now(), name: name, url: url, model: "" }
    if (!root.validChatAiProvider(provider)) return false
    root.set("chatAiProviders", root.chatAiProviders.concat([provider]))
    return true
  }

  // Takes added provider `index` out of the list; the built-in ones can't be.
  function removeChatAiProvider(index) {
    if (root.chatAiProviders[index] === undefined || root.chatAiProviders[index].builtin) return
    root.set("chatAiProviders", root.chatAiProviders.filter((provider, other) => other !== index))
  }
  // The tools the AI may use, each on or off: list a folder, find files by
  // name, search text in files, read a file, and with Anthropic, search the
  // web (each search billed by it) and read web pages (see
  // scripts/ai-ask.py).
  readonly property bool chatAiListDir: root.valid("chatAiListDir", file.adapter.chatAiListDir)
  readonly property bool chatAiFindFiles: root.valid("chatAiFindFiles", file.adapter.chatAiFindFiles)
  readonly property bool chatAiSearchText: root.valid("chatAiSearchText", file.adapter.chatAiSearchText)
  readonly property bool chatAiReadFile: root.valid("chatAiReadFile", file.adapter.chatAiReadFile)
  readonly property bool chatAiWebSearch: root.valid("chatAiWebSearch", file.adapter.chatAiWebSearch)
  readonly property bool chatAiWebFetch: root.valid("chatAiWebFetch", file.adapter.chatAiWebFetch)
  // What it may do with the shell itself: search and read its documentation
  // (README.md and docs/), and run its IPC calls, all but those that can't be undone
  // (see IPC_BLOCKED in scripts/ai-ask.py).
  readonly property bool chatAiShellDocs: root.valid("chatAiShellDocs", file.adapter.chatAiShellDocs)
  readonly property bool chatAiShellIpc: root.valid("chatAiShellIpc", file.adapter.chatAiShellIpc)
  // Folders it may read besides the home folder, and paths or file name
  // patterns ("*.sqlite") it may not, on top of the built-in secrets (see
  // scripts/ai-ask.py); both comma-separated, "" for none.
  readonly property string chatAiFolders: root.valid("chatAiFolders", file.adapter.chatAiFolders)
  readonly property string chatAiExclude: root.valid("chatAiExclude", file.adapter.chatAiExclude)
  // How many past questions the chat AI keeps for the question box's arrow
  // keys (0: none).
  readonly property int chatAiHistory: root.valid("chatAiHistory", file.adapter.chatAiHistory)
  // The chat AI provider asked when the panel opens (its id, see
  // services/ChatAi.qml), "" for the first one that can be asked. Its model
  // is the one set on its own row.
  readonly property string chatAiDefaultProvider: root.valid("chatAiDefaultProvider", file.adapter.chatAiDefaultProvider)
  // Whether the line along the bottom of the chat AI panel, saying what the
  // last question used, is shown.
  readonly property bool chatAiShowUsage: root.valid("chatAiShowUsage", file.adapter.chatAiShowUsage)
  // Whether the chat AI panel shows its hint (how it works, its keys) while it
  // is empty: before a first question, and after clearing it.
  readonly property bool chatAiShowHint: root.valid("chatAiShowHint", file.adapter.chatAiShowHint)
  // Whether the chat AI panel's title row shows the icons of the AI's access
  // options (its tools), on or off.
  readonly property bool chatAiShowAccess: root.valid("chatAiShowAccess", file.adapter.chatAiShowAccess)

  // Whether `name` and `url` make a search engine: a name, and a web address
  // with %s in it.
  function validEngine(name, url) {
    return typeof name === "string" && name.trim().length > 0
      && typeof url === "string" && /^https?:\/\/\S+$/.test(url.trim()) && url.includes("%s")
  }

  // Changes `fields` ({ name, url, on }, any of them) of engine `index`.
  // Returns false, changing nothing, when that doesn't make a valid engine.
  function setEngine(index, fields) {
    const list = root.launcherEngines.map(engine => Object.assign({}, engine))
    if (index < 0 || index >= list.length) return false
    const engine = Object.assign(list[index], fields)
    if (!engine.browser && !root.validEngine(engine.name, engine.url)) return false
    root.set("launcherEngines", list)
    return true
  }

  // Adds an engine at the end of the list (on); false if it isn't valid.
  function addEngine(name, url) {
    if (!root.validEngine(name, url)) return false
    root.set("launcherEngines", root.launcherEngines.concat([{ name: name, url: url, on: true }]))
    return true
  }

  // Whether `name` and `url` make a web app: a name, and a web address.
  function validWebApp(name, url) {
    return typeof name === "string" && name.trim().length > 0
      && typeof url === "string" && /^https?:\/\/\S+$/.test(url.trim())
  }

  // Changes `fields` ({ name, url, on, floating }, any of them) of web app
  // `index`.
  // Returns false, changing nothing, when that doesn't make a valid web app.
  function setWebApp(index, fields) {
    const list = root.webApps.map(app => Object.assign({}, app))
    if (index < 0 || index >= list.length) return false
    const app = Object.assign(list[index], fields)
    if (!root.validWebApp(app.name, app.url)) return false
    root.set("webApps", list)
    return true
  }

  // Adds a web app at the end of the list (on); false if it isn't valid.
  function addWebApp(name, url) {
    if (!root.validWebApp(name, url)) return false
    root.set("webApps", root.webApps.concat([{ name: name.trim(), url: url.trim(), on: true, floating: false }]))
    return true
  }

  function removeWebApp(index) {
    root.set("webApps", root.webApps.filter((app, other) => other !== index))
  }

  // Moves web app `index` `steps` places later (negative: earlier).
  function moveWebApp(index, steps) {
    const list = root.webApps.slice()
    const target = Math.max(0, Math.min(list.length - 1, index + steps))
    if (index < 0 || index >= list.length || target === index) return
    list.splice(target, 0, list.splice(index, 1)[0])
    root.set("webApps", list)
  }

  // Changes `fields` ({ name, template, output, hook, on }, any of them) of
  // added app `index`. Returns false, changing nothing, when that leaves it
  // without a name.
  function setMatugenApp(index, fields) {
    const list = root.matugenApps.map(app => Object.assign({}, app))
    if (index < 0 || index >= list.length) return false
    const app = Object.assign(list[index], fields)
    if (typeof app.name !== "string" || app.name.trim().length === 0) return false
    root.set("matugenApps", list)
    return true
  }

  // Adds an app named `name`, on, with its files still to be set.
  function addMatugenApp(name) {
    root.set("matugenApps", root.matugenApps.concat([{ name: name, template: "", output: "", hook: "", on: true }]))
  }

  // Takes added app `index` out of the list.
  function removeMatugenApp(index) {
    root.set("matugenApps", root.matugenApps.filter((app, other) => other !== index))
  }

  // Changes `fields` ({ active, inactive, activeSame, inactiveSame }, any of
  // them) of app opacity `index`.
  function setAppOpacity(index, fields) {
    const list = root.appOpacities.map(app => Object.assign({}, app))
    if (index < 0 || index >= list.length) return
    Object.assign(list[index], fields)
    root.set("appOpacities", list)
  }

  // Gives the app of class `appClass` an opacity of its own, starting from the
  // windows' general ones (not twice the same app).
  function addAppOpacity(appClass) {
    if (typeof appClass !== "string" || appClass.length === 0 || root.appOpacities.some(app => app.class === appClass)) return
    root.set("appOpacities", root.appOpacities.concat([{ class: appClass, active: root.windowActiveOpacity, inactive: root.windowInactiveOpacity, activeSame: false, inactiveSame: false }]))
  }

  // Takes app opacity `index` out of the list: its windows go back to the
  // general opacities.
  function removeAppOpacity(index) {
    root.set("appOpacities", root.appOpacities.filter((app, other) => other !== index))
  }

  // Takes engine `index` out of the list; the browser's can't be.

  // Pins an application to the dock by its desktop entry's id: at place
  // `index` among the pinned ones (from 0), or at the end without one.
  function pinDockApp(id, index) {
    if (typeof id !== "string" || id.trim() === "" || root.dockPinned.includes(id.trim())) return
    const list = root.dockPinned.slice()
    const at = typeof index === "number" && index >= 0 ? Math.min(index, list.length) : list.length
    list.splice(at, 0, id.trim())
    root.set("dockPinned", list)
  }

  // Takes an application off the dock's pinned ones.
  function unpinDockApp(id) {
    root.set("dockPinned", root.dockPinned.filter(other => other !== id))
  }

  // Moves pinned application `index` `steps` places later (negative: earlier).
  function moveDockPinned(index, steps) {
    const list = root.dockPinned.slice()
    const target = Math.max(0, Math.min(list.length - 1, index + steps))
    if (index < 0 || index >= list.length || target === index) return
    list.splice(target, 0, list.splice(index, 1)[0])
    root.set("dockPinned", list)
  }


  function removeEngine(index) {
    if (root.launcherEngines[index] === undefined || root.launcherEngines[index].browser) return
    root.set("launcherEngines", root.launcherEngines.filter((engine, other) => other !== index))
  }

  // Moves engine `index` `steps` places later (negative: earlier).
  function moveEngine(index, steps) {
    const list = root.launcherEngines.slice()
    const target = Math.max(0, Math.min(list.length - 1, index + steps))
    if (index < 0 || index >= list.length || target === index) return
    list.splice(target, 0, list.splice(index, 1)[0])
    root.set("launcherEngines", list)
  }

  // `value` for setting `key` kept within its limits (the default if it
  // isn't a number), and rounded to whole numbers except for the opacities
  // (hundredths), the blur's noise, contrast, brightness and vibrancy (ten
  // thousandths, as precise as Hyprland's own), the duration and the letter spacing (tenths) and the weight
  // (hundreds). For a setting with a fixed list of
  // choices, `value` if it is one of them, else the default. The font family
  // is any non-empty name (whether it is installed isn't checked here), and a
  // yes/no setting is true or false.
  function valid(key, value) {
    // A plugin's setting, checked against its manifest alone (see validPlugin()).
    if (root.isPluginKey(key)) return root.validPlugin(Plugins.settingSpecs[key], value)
    // The workspace counts of the monitors: those of a named monitor, within
    // limits.workspaceCount.
    if (key === "workspaceCountByMonitor") {
      const counts = {}
      if (value === null || typeof value !== "object") return counts
      const [min, max] = root.limits.workspaceCount
      for (const name of Object.keys(value)) {
        const count = Math.round(Number(value[name]))
        if (name.length > 0 && Number.isFinite(count)) counts[name] = Math.max(min, Math.min(max, count))
      }
      return counts
    }
    // The monitors' places and modes: whole-number x and y within +-100000,
    // a mode like "2560x1440@299.99", and a scale from 0.25 to 4 in hundredths, the name of the
    // monitor shown ("" for none), a bit depth of 8 or 10, HDR, and the brightness
    // of ordinary content in HDR (0.1 to 10).
    if (key === "monitorPositions") {
      const places = {}
      if (value === null || typeof value !== "object") return places
      for (const name of Object.keys(value)) {
        const entry = {}
        const x = Math.round(Number(value[name]?.x))
        const y = Math.round(Number(value[name]?.y))
        if (Number.isFinite(x) && Number.isFinite(y) && Math.abs(x) <= 100000 && Math.abs(y) <= 100000) Object.assign(entry, { x: x, y: y })
        if (/^\d{3,5}x\d{3,5}@\d{1,3}(\.\d{1,3})?$/.test(value[name]?.mode)) entry.mode = value[name].mode
        const scale = Math.round(Number(value[name]?.scale) * 100) / 100
        if (scale >= 0.25 && scale <= 4) entry.scale = scale
        if (typeof value[name]?.mirror === "string" && value[name].mirror.length <= 100) entry.mirror = value[name].mirror
        if (value[name]?.bitdepth === 8 || value[name]?.bitdepth === 10) entry.bitdepth = value[name].bitdepth
        if (typeof value[name]?.hdr === "boolean") entry.hdr = value[name].hdr
        const sdr = Math.round(Number(value[name]?.sdr) * 100) / 100
        if (sdr >= 0.1 && sdr <= 10) entry.sdr = sdr
        if (name.length > 0 && Object.keys(entry).length > 0) places[name] = entry
      }
      return places
    }
    // The monitors turned off: distinct names, each of 100 characters at most.
    if (key === "disabledMonitors") {
      return Array.from(new Set(root.asArray(value).filter(name => typeof name === "string" && name.length > 0 && name.length <= 100)))
    }
    // The search engines: the valid ones, with the browser's once (put first
    // if it went missing).
    // The clocks tab's places: those with a name and a time zone's name.
    if (key === "dockPinned") {
      const ids = []
      for (const id of root.asArray(value)) {
        if (typeof id === "string" && id.trim() !== "" && !ids.includes(id.trim())) ids.push(id.trim())
      }
      return ids
    }
    if (key === "launcherEngines") {
      if (value === null || typeof value !== "object") return root.defaults[key]
      const list = []
      for (const engine of root.asArray(value)) {
        if (engine === null || typeof engine !== "object") continue
        const on = typeof engine.on === "boolean" ? engine.on : true
        if (engine.browser === true) {
          if (!list.some(other => other.browser)) list.push({ browser: true, on: on })
        } else if (root.validEngine(engine.name, engine.url)) {
          list.push({ name: engine.name.trim(), url: engine.url.trim(), on: on })
        }
      }
      if (!list.some(engine => engine.browser)) list.unshift({ browser: true, on: true })
      return list
    }
    // The web apps: those with a name and a web address.
    if (key === "webApps") {
      return root.asArray(value)
        .filter(app => app !== null && typeof app === "object" && root.validWebApp(app.name, app.url))
        .map(app => ({ name: app.name.trim(), url: app.url.trim(), on: typeof app.on === "boolean" ? app.on : true, floating: app.floating === true }))
    }
    // The added apps: those with a name, their other fields as text.
    // The app opacities: those with a class (once each), their opacities
    // within limits.appOpacity, on hundredths.
    // The chat AI's providers: the built-in ones once each (put back first
    // if missing), and the valid added ones, once each by id.
    if (key === "chatAiProviders") {
      if (value === null || typeof value !== "object") return root.defaults[key]
      const text = field => typeof field === "string" ? field.trim() : ""
      const list = []
      for (const provider of root.asArray(value)) {
        if (provider === null || typeof provider !== "object") continue
        if (root.chatAiBuiltins.includes(provider.builtin)) {
          if (!list.some(other => other.builtin === provider.builtin)) list.push({ builtin: provider.builtin, model: text(provider.model) })
        } else if (root.validChatAiProvider(provider) && !list.some(other => other.id === provider.id)) {
          list.push({ id: text(provider.id), name: text(provider.name), url: text(provider.url), model: text(provider.model) })
        }
      }
      // A built-in one missing (added since the file was written) comes after the
      // built-in ones there, before those added.
      const missing = root.chatAiBuiltins.filter(builtin => !list.some(other => other.builtin === builtin))
      return list.filter(provider => provider.builtin !== undefined)
        .concat(missing.map(builtin => ({ builtin: builtin, model: "" })))
        .concat(list.filter(provider => provider.builtin === undefined))
    }
    // The chat AI's added and excluded folders: text.
    if (key === "chatAiFolders" || key === "chatAiExclude") return typeof value === "string" ? value.trim().slice(0, 1000) : root.defaults[key]
    if (key === "appOpacities") {
      const [low, high] = root.limits.appOpacity
      const opacity = value => typeof value === "number" && !isNaN(value) ? Math.round(Math.max(low, Math.min(high, value)) * 100) / 100 : 1
      const seen = new Set()
      return root.asArray(value)
        .filter(app => app !== null && typeof app === "object" && typeof app.class === "string" && app.class.length > 0 && !seen.has(app.class) && seen.add(app.class))
        .map(app => ({ class: app.class, active: opacity(app.active), inactive: opacity(app.inactive), activeSame: app.activeSame === true, inactiveSame: app.inactiveSame === true }))
    }
    if (key === "matugenApps") {
      const text = field => typeof field === "string" ? field.trim() : ""
      return root.asArray(value)
        .filter(app => app !== null && typeof app === "object" && text(app.name).length > 0)
        .map(app => ({ name: text(app.name), template: text(app.template), output: text(app.output), hook: text(app.hook), on: typeof app.on === "boolean" ? app.on : true }))
    }
    // The plugins turned off: distinct ids.
    if (key === "disabledPlugins") {
      return Array.from(new Set(root.asArray(value).filter(id => typeof id === "string" && /^[a-z][A-Za-z0-9]*$/.test(id))))
    }
    // A list of widgets: only known ones (the layout also drops duplicates).
    if (Array.isArray(root.defaults[key])) {
      const list = root.asArray(value)
      return list.length > 0 || (value !== null && typeof value === "object") ? list.filter(id => root.widgetIds.includes(id)) : root.defaults[key]
    }
    // Folders, comma-separated; a list with no usable folder is the default.
    if (key === "wallpaperFolders") {
      const text = typeof value === "string" ? value.trim().slice(0, 1000) : ""
      return root.folderList(text).length > 0 ? text : root.defaults[key]
    }
    if (key === "bingWallpaperFolder" || key === "agentFolder") return root.validPath(value) ?? root.defaults[key]
    if (key === "fontFamily" || key === "monoFontFamily") return typeof value === "string" && value.length > 0 ? value : root.defaults[key]
    // A provider's id, or "" for the first one that can be asked.
    if (key === "chatAiDefaultProvider") return typeof value === "string" ? value.trim().slice(0, 100) : root.defaults[key]
    // A place's name, or "" for none.
    // A default application: a desktop entry id, or for the mail client a
    // web app ("webapp:<name>").
    if (key.startsWith("default") && typeof root.defaults[key] === "string") {
      const id = typeof value === "string" ? value.trim().slice(0, 200) : ""
      return (id.endsWith(".desktop") && !id.includes("/")) || (key === "defaultMail" && /^webapp:.+/.test(id)) ? id : root.defaults[key]
    }
    if (key === "webAppCommand") return typeof value === "string" && value.trim().length > 0 ? value.trim().slice(0, 500) : root.defaults[key]
    // A widget's click action: a command, or "" for nothing.
    if (key.endsWith("Action") && typeof root.defaults[key] === "string") return typeof value === "string" ? value.trim().slice(0, 500) : root.defaults[key]
    if (key === "mainMonitor" || key === "barMonitor") return typeof value === "string" ? value.trim().slice(0, 100) : root.defaults[key]
    if (root.colorKeys.includes(key)) return root.validColor(value) ? value.trim().toLowerCase() : root.defaults[key]
    // A yes/no setting; a number counts too (0 is off), for the IPC calls.
    if (typeof root.defaults[key] === "boolean") {
      if (typeof value === "number" && !isNaN(value)) return value !== 0
      return typeof value === "boolean" ? value : root.defaults[key]
    }
    const choices = root.choices[key]
    if (choices !== undefined) return choices.includes(value) ? value : root.defaults[key]
    const [min, max] = root.limits[key]
    if (typeof value !== "number" || isNaN(value)) return root.defaults[key]
    const clamped = Math.max(min, Math.min(max, value))
    if (["opacity", "windowActiveOpacity", "windowInactiveOpacity", "windowShadowOpacity", "hyprlandAnimationDuration"].includes(key)) return Math.round(clamped * 100) / 100
    if (["blurNoise", "blurContrast", "blurBrightness", "blurVibrancy", "blurAcrylicAberration", "blurAcrylicClarity", "blurAcrylicTintAlpha", "blurAuroraColor1Alpha", "blurAuroraColor2Alpha", "blurAuroraIntensity", "blurAuroraSpeed", "blurDropsSpeed", "blurFluidColorAlpha", "blurFluidDistortion", "blurFluidFill", "blurFluidMass", "blurFluidPrecision", "blurFluidSpeed", "blurFluidTurbulence", "blurHazeIntensity", "blurHazeIridescence", "blurShimmerSpeed", "blurRippleDuration", "blurWaterDamping", "blurWaterDuration", "blurWaterSpeed", "blurGlassRoughness"].includes(key)) return Math.round(clamped * 10000) / 10000
    if (key === "fontWeight") return Math.round(clamped / 100) * 100
    return key === "wallpaperDuration" || key === "fontLetterSpacing" || key === "matugenContrast" || key === "matugenLightness" ? Math.round(clamped * 10) / 10 : Math.round(clamped)
  }

  // `value` as a path: ~ is the home folder, a trailing slash is dropped, and
  // null when it isn't then an absolute path (or is just "/").
  function validPath(value) {
    let path = typeof value === "string" ? value.trim() : ""
    const home = Quickshell.env("HOME")
    if (path === "~") path = home
    else if (path.startsWith("~/")) path = home + path.slice(1)
    path = path.replace(/\/+$/, "")
    return path.startsWith("/") ? path : null
  }

  // `value` made valid for a plugin's setting whose manifest entry is `spec`
  // ({ default, limits, decimals, choices, path; a list for a list }), or undefined without
  // one. It reads the manifest itself rather than `defaults`, `limits` and
  // `choices`: when the manifests change, code reacting to it (migrating a
  // setting, a plugin's bindings) may run before those are made again.
  function validPlugin(spec, value) {
    if (!spec) return undefined
    const fallback = spec.default
    // Yes/no; a number counts too (0 is off), for the IPC calls.
    if (typeof fallback === "boolean") {
      if (typeof value === "number" && !isNaN(value)) return value !== 0
      return typeof value === "boolean" ? value : fallback
    }
    if (typeof fallback === "number") {
      const [min, max] = spec.limits ?? [fallback, fallback]
      if (typeof value !== "number" || isNaN(value)) return fallback
      const scale = Math.pow(10, spec.decimals ?? 0)
      return Math.round(Math.max(min, Math.min(max, value)) * scale) / scale
    }
    if (spec.choices !== undefined) {
      const choices = typeof spec.choices === "string" ? root[spec.choices] ?? [] : spec.choices
      return choices.includes(value) ? value : fallback
    }
    // A list: kept as it is (a real array), its entries the plugin's to check.
    if (Array.isArray(fallback)) return value !== null && typeof value === "object" && typeof value.length === "number" ? JSON.parse(JSON.stringify(Array.from(value))) : fallback
    // A color ("color": true): "#rrggbb", else the default.
    if (spec.color === true) return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value.trim()) ? value.trim() : fallback
    // A path: the default's own ~ made the home folder too.
    if (spec.path === true) return root.validPath(value) ?? root.validPath(fallback) ?? fallback
    // Text: any, trimmed.
    return typeof value === "string" ? value.trim().slice(0, 500) : fallback
  }

  // `list` as a real array: a list read from the saved file is an array-like
  // object that Array.isArray refuses, and anything else gives an empty one.
  function folderList(text) {
    const home = Quickshell.env("HOME")
    const folders = String(text).split(",").map(part => part.trim())
      .map(path => path === "~" ? home : path.startsWith("~/") ? home + path.slice(1) : path)
      .map(path => path.replace(/\/+$/, ""))
      .filter(path => path.startsWith("/"))
    return folders.filter((path, index) => folders.indexOf(path) === index)
  }

  function asArray(list) {
    return list !== null && typeof list === "object" && typeof list.length === "number" ? Array.from(list) : []
  }

  function buildLayout(left, center, right) {
    const seen = new Set()
    const clean = list => root.asArray(list).filter(id => {
      if (!root.widgetIds.includes(id) || seen.has(id)) return false
      seen.add(id)
      return true
    })
    const zones = [clean(left), clean(center), clean(right)]
    if (!seen.has("settings")) zones[0].unshift("settings")
    return { left: zones[0], center: zones[1], right: zones[2] }
  }

  // The zone widget `id` is in ("left", "center" or "right"), or "off".
  function zoneOf(id) {
    return root.zones.find(zone => root.layout[zone].includes(id)) ?? "off"
  }

  // Puts widget `id` in `zone` ("left", "center", "right", or "off" to hide
  // it) at `position` (0 for first; the end if left out), taking it out of
  // where it was. The settings button can't be turned off.
  function place(id, zone, position) {
    if (!root.widgetIds.includes(id)) return
    if (zone === "off" && id === "settings") return
    if (zone !== "off" && !root.zones.includes(zone)) return
    // Putting a disabled widget on the bar enables it (a plugin's: turns its
    // plugin on, which puts its other widgets back where they were).
    if (zone !== "off" && !root.widgetEnabled(id)) {
      const plugin = Plugins.widgetOwners[id]
      if (plugin !== undefined) {
        root.clearPluginPlace(id)
        root.setPluginEnabled(plugin, true)
      } else {
        root.set("barDisabled", root.disabledWidgets.filter(other => other !== id))
      }
    }
    // Where it was, for when it is turned on again.
    const from = root.zoneOf(id)
    if (zone === "off" && from !== "off") root.rememberPlace(id, from, root.layout[from].indexOf(id))
    const lists = {}
    for (const name of root.zones) lists[name] = root.layout[name].filter(other => other !== id)
    if (zone !== "off") {
      const index = position === undefined ? lists[zone].length : Math.max(0, Math.min(lists[zone].length, position))
      lists[zone].splice(index, 0, id)
    }
    root.set("barLeft", lists.left)
    root.set("barCenter", lists.center)
    root.set("barRight", lists.right)
  }

  // Whether widget `id` is enabled: a plugin's when its plugin is on (the
  // only switch it has), the shell's own when it isn't in the list of
  // disabled ones.
  function widgetEnabled(id) {
    const plugin = Plugins.widgetOwners[id]
    if (plugin !== undefined) return Plugins.enabled(plugin)
    return !root.disabledWidgets.includes(id)
  }

  // Disables widget `id` (taking it off the bar, and unloading its feature) or
  // enables it again (back where it was on the bar). The settings button can't
  // be disabled.
  function setWidgetEnabled(id, on) {
    if (!root.widgetIds.includes(id) || id === "settings") return
    // A plugin's widget is enabled or disabled with its plugin.
    const plugin = Plugins.widgetOwners[id]
    if (plugin !== undefined) {
      root.setPluginEnabled(plugin, on)
      if (on) root.setWidgetShown(id, true)
      return
    }
    if (on) {
      if (root.widgetEnabled(id)) return
      root.set("barDisabled", root.disabledWidgets.filter(other => other !== id))
      root.setWidgetShown(id, true)
      return
    }
    root.place(id, "off")
    root.set("barDisabled", root.disabledWidgets.concat([id]).filter((other, index, all) => all.indexOf(other) === index))
  }

  // Where each widget that was turned off was, by id: { zone, position }.
  readonly property var lastPlace: file.adapter.barLastPlace ?? ({})

  // Forgets where the widgets that were turned off were.
  function forgetPlaces() {
    file.adapter.barLastPlace = ({})
    saveTimer.restart()
  }

  // `byPlugin`: the widget left the bar because its plugin was turned off,
  // and comes back there when it is turned on (see setPluginEnabled()).
  function rememberPlace(id, zone, position, byPlugin) {
    const places = {}
    for (const other in root.lastPlace) places[other] = root.lastPlace[other]
    places[id] = byPlugin ? { zone: zone, position: position, byPlugin: true } : { zone: zone, position: position }
    file.adapter.barLastPlace = places
    saveTimer.restart()
  }

  // Keeps where widget `id` was, but not that its plugin took it off the bar
  // (so turning the plugin on leaves it where it is).
  function clearPluginPlace(id) {
    const last = root.lastPlace[id]
    if (last && last.byPlugin) root.rememberPlace(id, last.zone, last.position)
  }

  // Shows widget `id` (back where it was, else in the zone it is in by default,
  // else at the end of the right one) or hides it (turns it off).
  function setWidgetShown(id, on) {
    if (!root.widgetIds.includes(id)) return
    if (!on) {
      root.place(id, "off")
      return
    }
    if (root.zoneOf(id) !== "off") return
    const last = root.lastPlace[id]
    const fallback = root.zones.find(zone => root.asArray(root.defaults["bar" + zone.charAt(0).toUpperCase() + zone.slice(1)]).includes(id)) ?? "right"
    if (last && root.zones.includes(last.zone)) root.place(id, last.zone, last.position)
    else root.place(id, fallback)
  }

  // Turns the divider before widget `id` on or off.
  function setDivider(id, on) {
    if (!root.widgetIds.includes(id)) return
    const others = root.dividers.filter(other => other !== id)
    root.set("barDividers", on ? others.concat([id]) : others)
  }

  // The groups of `zone`, in order, each the list of its widgets' ids.
  function groupsOf(zone) {
    const groups = []
    root.asArray(root.layout[zone]).forEach((id, index) => {
      if (index === 0 || root.dividers.includes(id)) groups.push([id])
      else groups[groups.length - 1].push(id)
    })
    return groups
  }

  // The widget starting the group widget `id` is in (itself when it starts
  // one, or is off the bar).
  function leaderOf(id) {
    const zone = root.zoneOf(id)
    if (zone === "off") return id
    const group = root.groupsOf(zone).find(group => group.includes(id))
    return group ? group[0] : id
  }

  // Whether the group `leader` starts is "on", "hover" or "off".
  function groupMode(leader) {
    if (root.hiddenGroups.includes(leader)) return "off"
    return root.collapsed.includes(leader) ? "hover" : "on"
  }

  // Turns the group `leader` starts on (shown) or off (never shown), keeping
  // whether it is shown on hover only for when it is on again.
  function setGroupShown(leader, on) {
    if (!root.widgetIds.includes(leader)) return
    const others = root.hiddenGroups.filter(id => id !== leader)
    root.set("barGroupsOff", on ? others : others.concat([leader]))
  }

  // Whether the group `leader` starts, when on, shows only on hover.
  function setGroupHover(leader, on) {
    if (!root.widgetIds.includes(leader)) return
    const others = root.collapsed.filter(id => id !== leader)
    root.set("barCollapsed", on ? others.concat([leader]) : others)
  }

  function setGroupMode(leader, mode) {
    if (!root.groupModes.includes(mode)) return
    root.setGroupShown(leader, mode !== "off")
    if (mode !== "off") root.setGroupHover(leader, mode === "hover")
  }

  // Moves the group `leader` starts `steps` places later (negative: earlier)
  // in its zone, past whole groups. Each group but the first has a divider
  // before it, so the dividers are set again for the new order.
  function moveGroup(leader, steps) {
    const zone = root.zoneOf(leader)
    if (zone === "off") return
    const groups = root.groupsOf(zone)
    const from = groups.findIndex(group => group[0] === leader)
    if (from < 0) return
    const to = Math.max(0, Math.min(groups.length - 1, from + steps))
    if (to === from) return
    groups.splice(to, 0, groups.splice(from, 1)[0])
    const ids = groups.reduce((all, group) => all.concat(group), [])
    root.set("bar" + zone.charAt(0).toUpperCase() + zone.slice(1), ids)
    root.set("barDividers", root.dividers.filter(id => !ids.includes(id)).concat(groups.slice(1).map(group => group[0])))
  }

  // The groups of every zone with their modes, for the layout editor:
  // { left: [{ ids, mode }], center: [...], right: [...] }.
  function arrangement() {
    const zones = {}
    for (const zone of root.zones)
      zones[zone] = root.groupsOf(zone).map(ids => ({ ids: ids, mode: root.groupMode(ids[0]) }))
    return zones
  }

  // Makes the bar `zones` (as arrangement() gives them): the widgets of each
  // zone in the order of its groups, a divider before each group but the
  // first, and each group's mode under its first widget. A widget in none of
  // them is turned off (where it was is remembered, as with place()). Empty
  // groups are left out; `zones.disabled`, when given, lists the widgets to
  // disable (the others it doesn't place are only off); an arrangement without
  // the settings button is refused (false), so the panel stays reachable by clicking.
  function arrange(zones) {
    const lists = {}
    for (const zone of root.zones)
      lists[zone] = root.asArray(zones[zone]).filter(group => root.asArray(group.ids).length > 0)
    const placed = root.zones.reduce((all, zone) => all.concat(lists[zone].reduce((ids, group) => ids.concat(root.asArray(group.ids)), [])), [])
    if (!placed.includes("settings")) return false
    const disabled = zones.disabled === undefined ? root.disabledWidgets : root.asArray(zones.disabled)
    // A plugin's widget in the Disabled lane is its plugin off: the plugins
    // to turn off, and those off with a widget taken out of the lane, to turn on.
    const owners = Plugins.widgetOwners
    const pluginsOff = disabled.filter(id => owners[id] !== undefined && !placed.includes(id)).map(id => owners[id])
      .filter((plugin, index, all) => all.indexOf(plugin) === index && !root.disabledPlugins.includes(plugin))
    const pluginsOn = zones.disabled === undefined ? [] : root.disabledPlugins
      .filter(plugin => root.pluginWidgets(plugin).some(id => !disabled.includes(id)))
    for (const id of root.widgetIds) {
      const from = root.zoneOf(id)
      if (!placed.includes(id) && from !== "off") root.rememberPlace(id, from, root.layout[from].indexOf(id), pluginsOff.includes(owners[id]))
    }
    root.set("barDisabled", disabled.filter(id => id !== "settings" && !placed.includes(id) && owners[id] === undefined))
    const leaders = [], hover = [], off = []
    for (const zone of root.zones) {
      lists[zone].forEach((group, index) => {
        const leader = group.ids[0]
        if (index > 0) leaders.push(leader)
        if (group.mode === "hover") hover.push(leader)
        if (group.mode === "off") off.push(leader)
      })
      root.set("bar" + zone.charAt(0).toUpperCase() + zone.slice(1), lists[zone].reduce((ids, group) => ids.concat(root.asArray(group.ids)), []))
    }
    root.set("barDividers", leaders)
    root.set("barCollapsed", hover)
    root.set("barGroupsOff", off)
    for (const plugin of pluginsOff) root.setPluginEnabled(plugin, false)
    // The widgets taken out of the lane stay where they were dropped; the
    // plugin's others go back where they were.
    for (const plugin of pluginsOn) {
      for (const id of root.pluginWidgets(plugin)) if (!disabled.includes(id)) root.clearPluginPlace(id)
      root.setPluginEnabled(plugin, true)
    }
    return true
  }

  // Moves widget `id` `steps` places later (negative: earlier) within its zone.
  function move(id, steps) {
    const zone = root.zoneOf(id)
    if (zone === "off") return
    const index = root.layout[zone].indexOf(id)
    const target = Math.max(0, Math.min(root.layout[zone].length - 1, index + steps))
    if (target !== index) root.place(id, zone, target)
  }

  // The current value of setting `key`.
  function get(key) {
    // A setting with no property of its own (the bar's layout lists) is read
    // from the file's adapter.
    if (root.isPluginKey(key)) return root.pluginValue(key)
    // Whether a plugin is on (the Plugins page's check boxes).
    if (typeof key === "string" && key.startsWith("plugin:")) return Plugins.enabled(key.slice("plugin:".length))
    return root[key] !== undefined ? root[key] : file.adapter[key]
  }

  // The value of the plugin setting `key` ("<plugin>.<name>"), kept valid:
  // its built-in value until one is saved. undefined for no such setting.
  function pluginValue(key) {
    const spec = Plugins.settingSpecs[key]
    if (!spec) return undefined
    const saved = (file.adapter.pluginSettings ?? {})[key]
    // (The built-in value is made valid too: a path's ~ becomes the home folder.)
    return root.validPlugin(spec, saved === undefined ? spec.default : saved)
  }

  // The key setting `key` had before it was a plugin's (the manifest's
  // `formerKey`), "" for none: its saved value, and profiles', still count.
  function formerKeyOf(key) {
    return root.isPluginKey(key) ? (Plugins.settingSpecs[key]?.formerKey ?? "") : ""
  }

  // The values the settings file held when the shell started, as written
  // (those of settings since moved into a plugin included).
  property var startValues: ({})

  // Gives each plugin setting that had another key the value saved under
  // that key, once (while it has none of its own yet).
  function migratePluginKeys() {
    const saved = file.adapter.pluginSettings ?? {}
    for (const key of Object.keys(Plugins.settingSpecs)) {
      const former = root.formerKeyOf(key)
      if (former !== "" && saved[key] === undefined && root.startValues[former] !== undefined) root.set(key, root.startValues[former])
    }
  }

  Component.onCompleted: {
    try {
      root.startValues = JSON.parse(file.text())
    } catch (error) {
      root.startValues = {}
    }
    root.migratePluginKeys()
    Qt.callLater(root.migratePluginWidgets)
  }

  Connections {
    target: Plugins

    function onSettingSpecsChanged() {
      root.migratePluginKeys()
    }

    // (The plugins' widgets are known once their manifests are read: on the
    // next turn, once all are, as writing the bar's lists while some aren't
    // known yet would drop those plugins' widgets from them.)
    function onWidgetOwnersChanged() {
      Qt.callLater(root.migratePluginWidgets)
    }
  }

  // The bar widgets of plugin `id`.
  function pluginWidgets(id) {
    return root.widgetIds.filter(widget => Plugins.widgetOwners[widget] === id)
  }

  // Turns plugin `id` on or off (see config/Plugins.qml): the plugins' check
  // boxes, and the bar's Disabled lane for their widgets. Off, its widgets
  // on the bar leave it, where they were being remembered; on, they go back
  // there.
  function setPluginEnabled(id, on) {
    if (root.disabledPlugins.includes(id) !== on) return
    const widgets = root.pluginWidgets(id)
    if (!on) {
      for (const widget of widgets) {
        const zone = root.zoneOf(widget)
        if (zone === "off") continue
        const position = root.layout[zone].indexOf(widget)
        root.place(widget, "off")
        root.rememberPlace(widget, zone, position, true)
      }
    }
    const others = root.disabledPlugins.filter(other => other !== id)
    root.set("disabledPlugins", on ? others : others.concat([id]))
    if (on) {
      for (const widget of widgets) {
        const last = root.lastPlace[widget]
        if (!last || !last.byPlugin || root.zoneOf(widget) !== "off") continue
        root.clearPluginPlace(widget)
        if (root.zones.includes(last.zone)) root.place(widget, last.zone, last.position)
      }
    }
  }

  // Brings older settings to one switch per plugin widget: a plugin widget
  // in the disabled list turns its plugin off instead, and the widgets of a
  // plugin that is off leave the bar (to come back when it is on).
  function migratePluginWidgets() {
    const listed = root.asArray(file.adapter.barDisabled).filter(id => Plugins.widgetOwners[id] !== undefined)
    if (listed.length > 0) {
      root.set("barDisabled", root.asArray(file.adapter.barDisabled).filter(id => !listed.includes(id)))
      for (const id of listed) root.setPluginEnabled(Plugins.widgetOwners[id], false)
    }
    for (const plugin of root.disabledPlugins) {
      for (const widget of root.pluginWidgets(plugin)) {
        const zone = root.zoneOf(widget)
        if (zone === "off") continue
        const position = root.layout[zone].indexOf(widget)
        root.place(widget, "off")
        root.rememberPlace(widget, zone, position, true)
      }
    }
  }

  // Forgets plugin `id`, removed from the shell (see Plugins.remove()): its
  // settings, its being off, and its widgets `widgets` in the bar's lists
  // (its zones, the widgets off, collapsed or with a divider, and where
  // those turned off were). Saved at once: removing the plugin reloads the
  // shell, which would lose a save still waiting.
  function forgetPlugin(id, widgets) {
    const values = {}
    const saved = file.adapter.pluginSettings ?? {}
    for (const key of Object.keys(saved)) if (!key.startsWith(id + ".")) values[key] = saved[key]
    file.adapter.pluginSettings = values
    file.adapter.disabledPlugins = root.disabledPlugins.filter(other => other !== id)
    for (const key of Object.keys(Defaults.values).concat(["barLastPlace"])) {
      if (!key.startsWith("bar")) continue
      const value = file.adapter[key]
      if (value === null || typeof value !== "object") continue
      if (typeof value.length === "number") {
        file.adapter[key] = Array.from(value).filter(entry => !widgets.includes(entry))
      } else {
        const kept = {}
        for (const entry of Object.keys(value)) if (!widgets.includes(entry)) kept[entry] = value[entry]
        file.adapter[key] = kept
      }
    }
    saveTimer.stop()
    file.writeAdapter()
  }

  // Puts plugin `id`'s widgets `widgets` on the bar, at the end of its right
  // zone (those on no zone yet), and turns it on, for a plugin just
  // installed (see Plugins.install()). Written straight into the file:
  // widgets the shell doesn't know yet (until it restarts) would be refused
  // by set(). Saved at once, as the shell restarts next.
  function placeNewPlugin(id, widgets) {
    const placed = root.asArray(file.adapter.barLeft).concat(root.asArray(file.adapter.barCenter), root.asArray(file.adapter.barRight))
    file.adapter.barRight = root.asArray(file.adapter.barRight).concat(widgets.filter(widget => !placed.includes(widget)))
    file.adapter.barDisabled = root.asArray(file.adapter.barDisabled).filter(entry => !widgets.includes(entry))
    file.adapter.disabledPlugins = root.asArray(file.adapter.disabledPlugins).filter(other => other !== id)
    saveTimer.stop()
    file.writeAdapter()
  }

  // Changes a setting and saves it (shortly after the last change, so
  // dragging a slider doesn't write the file for every step).
  function set(key, value) {
    // Every panel's placement at once ("each" leaves them as they are).
    if (key === "panelPlacement") {
      if (root.panelPlacements.includes(value)) root.placementKeys.forEach(placementKey => root.set(placementKey, value))
      return
    }
    // An app to give an opacity of its own, by its class (the settings
    // panel's row adding one).
    if (key === "appOpacityAdd") {
      root.addAppOpacity(value)
      return
    }
    // A chat AI provider's model, by the provider's id (the settings panel's
    // model rows).
    if (typeof key === "string" && key.startsWith("chatAiModel:")) {
      const id = key.slice("chatAiModel:".length)
      const index = root.chatAiProviders.findIndex(provider => (provider.builtin ?? provider.id) === id)
      if (index >= 0 && typeof value === "string") root.setChatAiProvider(index, { model: value })
      return
    }
    // Turns a plugin on or off (the Plugins page's check boxes).
    if (typeof key === "string" && key.startsWith("plugin:")) {
      // (1 or 0 from the IPC calls.)
      root.setPluginEnabled(key.slice("plugin:".length), value === true || value === 1)
      return
    }
    // A plugin's setting is kept with the other plugins' (the file's adapter
    // can't have a property for each).
    if (root.isPluginKey(key)) {
      if (Plugins.settingSpecs[key] === undefined) return
      const values = Object.assign({}, file.adapter.pluginSettings ?? {})
      values[key] = root.valid(key, value)
      file.adapter.pluginSettings = values
      saveTimer.restart()
      return
    }
    if (root.defaults[key] === undefined) return
    // With workspaces per monitor, the workspace count is the focused
    // monitor's.
    if (key === "workspaceCount" && root.workspacesPerMonitor && Hyprland.focusedMonitor) {
      const counts = Object.assign({}, root.workspaceCountByMonitor)
      counts[Hyprland.focusedMonitor.name] = value
      root.set("workspaceCountByMonitor", counts)
      return
    }
    // A color mistyped in the settings keeps the one there was.
    if (root.colorKeys.includes(key) && !root.validColor(value)) return
    file.adapter[key] = root.valid(key, value)
    saveTimer.restart()
  }

  Timer {
    id: saveTimer
    interval: 400
    onTriggered: file.writeAdapter()
  }

  FileView {
    id: file
    path: Paths.settings
    // Read synchronously so saved values are in place from the first frame.
    blockLoading: true

    JsonAdapter {
      property int radius: Defaults.values.radius
      property real opacity: Defaults.values.opacity
      property int spacing: Defaults.values.spacing
      property bool barAllMonitors: Defaults.values.barAllMonitors
      property string barMonitor: Defaults.values.barMonitor
      property bool barAutoHide: Defaults.values.barAutoHide
      property bool animations: Defaults.values.animations
      property int animationDuration: Defaults.values.animationDuration
      property bool hyprlandAnimations: Defaults.values.hyprlandAnimations
      property real hyprlandAnimationDuration: Defaults.values.hyprlandAnimationDuration
      property bool hyprlandAnimationSame: Defaults.values.hyprlandAnimationSame
      property string hyprlandWindowStyle: Defaults.values.hyprlandWindowStyle
      property string hyprlandWorkspaceStyle: Defaults.values.hyprlandWorkspaceStyle
      property int barAutoHideDelay: Defaults.values.barAutoHideDelay
      property string barPosition: Defaults.values.barPosition
      property int barHeight: Defaults.values.barHeight
      property int barMarginTop: Defaults.values.barMarginTop
      property int barMarginBottom: Defaults.values.barMarginBottom
      property int barMarginLeft: Defaults.values.barMarginLeft
      property int barMarginRight: Defaults.values.barMarginRight
      property int panelGap: Defaults.values.panelGap
      property int frameSize: Defaults.values.frameSize
      property bool frameBarSide: Defaults.values.frameBarSide
      property int frameRadius: Defaults.values.frameRadius
      property bool frameRadiusSame: Defaults.values.frameRadiusSame
      property bool curvedJoins: Defaults.values.curvedJoins
      property int curvedJoinsRadius: Defaults.values.curvedJoinsRadius
      property bool curvedJoinsRadiusSame: Defaults.values.curvedJoinsRadiusSame
      property int workspaceCount: Defaults.values.workspaceCount
      property bool workspaceCountFromHyprland: Defaults.values.workspaceCountFromHyprland
      property bool workspacesPerMonitor: Defaults.values.workspacesPerMonitor
      property var workspaceCountByMonitor: Defaults.values.workspaceCountByMonitor
      property var monitorPositions: Defaults.values.monitorPositions
      property var disabledMonitors: Defaults.values.disabledMonitors
      property string barStyle: Defaults.values.barStyle
      property int barRadius: Defaults.values.barRadius
      property bool barRadiusSame: Defaults.values.barRadiusSame
      property int borderWidth: Defaults.values.borderWidth
      property bool borderOpaque: Defaults.values.borderOpaque
      property bool blur: Defaults.values.blur
      property int blurSize: Defaults.values.blurSize
      property int blurPasses: Defaults.values.blurPasses
      property real blurNoise: Defaults.values.blurNoise
      property real blurContrast: Defaults.values.blurContrast
      property real blurBrightness: Defaults.values.blurBrightness
      property real blurVibrancy: Defaults.values.blurVibrancy
      property bool blurXray: Defaults.values.blurXray
      property string blurVariant: Defaults.values.blurVariant
      property real blurAcrylicAberration: Defaults.values.blurAcrylicAberration
      property int blurAcrylicBulb: Defaults.values.blurAcrylicBulb
      property real blurAcrylicClarity: Defaults.values.blurAcrylicClarity
      property int blurAcrylicRefraction: Defaults.values.blurAcrylicRefraction
      property string blurAcrylicTint: Defaults.values.blurAcrylicTint
      property real blurAcrylicTintAlpha: Defaults.values.blurAcrylicTintAlpha
      property string blurAuroraColor1: Defaults.values.blurAuroraColor1
      property real blurAuroraColor1Alpha: Defaults.values.blurAuroraColor1Alpha
      property string blurAuroraColor2: Defaults.values.blurAuroraColor2
      property real blurAuroraColor2Alpha: Defaults.values.blurAuroraColor2Alpha
      property real blurAuroraIntensity: Defaults.values.blurAuroraIntensity
      property real blurAuroraSpeed: Defaults.values.blurAuroraSpeed
      property real blurDropsSpeed: Defaults.values.blurDropsSpeed
      property string blurFluidColor: Defaults.values.blurFluidColor
      property real blurFluidColorAlpha: Defaults.values.blurFluidColorAlpha
      property real blurFluidDistortion: Defaults.values.blurFluidDistortion
      property real blurFluidFill: Defaults.values.blurFluidFill
      property real blurFluidMass: Defaults.values.blurFluidMass
      property real blurFluidPrecision: Defaults.values.blurFluidPrecision
      property real blurFluidSpeed: Defaults.values.blurFluidSpeed
      property real blurFluidTurbulence: Defaults.values.blurFluidTurbulence
      property real blurHazeIntensity: Defaults.values.blurHazeIntensity
      property real blurHazeIridescence: Defaults.values.blurHazeIridescence
      property real blurShimmerSpeed: Defaults.values.blurShimmerSpeed
      property real blurRippleDuration: Defaults.values.blurRippleDuration
      property int blurRippleRadius: Defaults.values.blurRippleRadius
      property int blurRippleStrength: Defaults.values.blurRippleStrength
      property int blurRippleWidth: Defaults.values.blurRippleWidth
      property real blurWaterDamping: Defaults.values.blurWaterDamping
      property real blurWaterDuration: Defaults.values.blurWaterDuration
      property int blurWaterRadius: Defaults.values.blurWaterRadius
      property real blurWaterSpeed: Defaults.values.blurWaterSpeed
      property int blurWaterStrength: Defaults.values.blurWaterStrength
      property int blurGlassRefraction: Defaults.values.blurGlassRefraction
      property real blurGlassRoughness: Defaults.values.blurGlassRoughness
      property int blurGlassSize: Defaults.values.blurGlassSize
      property int windowBorderWidth: Defaults.values.windowBorderWidth
      property bool windowBorderSame: Defaults.values.windowBorderSame
      property bool windowBorderColors: Defaults.values.windowBorderColors
      property int windowRounding: Defaults.values.windowRounding
      property bool windowRoundingSame: Defaults.values.windowRoundingSame
      property bool windowActiveOpacitySame: Defaults.values.windowActiveOpacitySame
      property bool windowInactiveOpacitySame: Defaults.values.windowInactiveOpacitySame
      property int windowGapsIn: Defaults.values.windowGapsIn
      property bool windowGapsInSame: Defaults.values.windowGapsInSame
      property int windowGapsOut: Defaults.values.windowGapsOut
      property bool windowTitleTabs: Defaults.values.windowTitleTabs
      property int windowTitleTabHeight: Defaults.values.windowTitleTabHeight
      property string windowTitleTabPosition: Defaults.values.windowTitleTabPosition
      property real windowActiveOpacity: Defaults.values.windowActiveOpacity
      property bool windowShadow: Defaults.values.windowShadow
      property int windowShadowRange: Defaults.values.windowShadowRange
      property int windowShadowPower: Defaults.values.windowShadowPower
      property real windowShadowOpacity: Defaults.values.windowShadowOpacity
      property real windowInactiveOpacity: Defaults.values.windowInactiveOpacity
      property var appOpacities: Defaults.values.appOpacities
      property int fontSize: Defaults.values.fontSize
      property string fontFamily: Defaults.values.fontFamily
      property string monoFontFamily: Defaults.values.monoFontFamily
      property bool appFontSync: Defaults.values.appFontSync
      property int appFontSize: Defaults.values.appFontSize
      property int alacrittyFontSize: Defaults.values.alacrittyFontSize
      property int fontWeight: Defaults.values.fontWeight
      property real fontLetterSpacing: Defaults.values.fontLetterSpacing
      property string fontCaps: Defaults.values.fontCaps
      property bool fontItalic: Defaults.values.fontItalic
      property bool fontUnderline: Defaults.values.fontUnderline
      property bool fontOutline: Defaults.values.fontOutline
      property string wallpaperTransition: Defaults.values.wallpaperTransition
      property real wallpaperDuration: Defaults.values.wallpaperDuration
      property string wallpaperCarousel: Defaults.values.wallpaperCarousel
      property int wallpaperSideCount: Defaults.values.wallpaperSideCount
      property bool bingWallpapers: Defaults.values.bingWallpapers
      property string bingWallpaperFolder: Defaults.values.bingWallpaperFolder
      property string wallpaperFolders: Defaults.values.wallpaperFolders
      property string themeCarousel: Defaults.values.themeCarousel
      property int themeSideCount: Defaults.values.themeSideCount
      property string matugenScheme: Defaults.values.matugenScheme
      property string matugenSource: Defaults.values.matugenSource
      property real matugenContrast: Defaults.values.matugenContrast
      property string themeMode: Defaults.values.themeMode
      property real matugenLightness: Defaults.values.matugenLightness
      property string matugenAccent: Defaults.values.matugenAccent
      property string themePill: Defaults.values.themePill
      property bool matugenHyprland: Defaults.values.matugenHyprland
      property bool matugenZen: Defaults.values.matugenZen
      property bool matugenBrave: Defaults.values.matugenBrave
      property bool matugenAlacritty: Defaults.values.matugenAlacritty
      property bool matugenGtk: Defaults.values.matugenGtk
      property bool matugenQt: Defaults.values.matugenQt
      property bool matugenStarship: Defaults.values.matugenStarship
      property var matugenApps: Defaults.values.matugenApps
      property string themeAccent: Defaults.values.themeAccent
      property bool themeExactApps: Defaults.values.themeExactApps
      property string customBackground: Defaults.values.customBackground
      property string customPill: Defaults.values.customPill
      property string customBorder: Defaults.values.customBorder
      property string customText: Defaults.values.customText
      property string customAccent: Defaults.values.customAccent
      property int notificationTimeout: Defaults.values.notificationTimeout
      property int notificationMax: Defaults.values.notificationMax
      property bool notificationDnd: Defaults.values.notificationDnd
      property string notificationPosition: Defaults.values.notificationPosition
      property string volumeOsdPosition: Defaults.values.volumeOsdPosition
      property int volumeOsdMargin: Defaults.values.volumeOsdMargin
      property string lockKeysOsdPosition: Defaults.values.lockKeysOsdPosition
      property int lockKeysOsdMargin: Defaults.values.lockKeysOsdMargin
      property string osdPosition: Defaults.values.osdPosition
      property int osdMargin: Defaults.values.osdMargin
      property bool volumeOsdSame: Defaults.values.volumeOsdSame
      property bool lockKeysOsdSame: Defaults.values.lockKeysOsdSame
      property int lockTimeout: Defaults.values.lockTimeout
      property bool lockStayAwakeFullscreen: Defaults.values.lockStayAwakeFullscreen
      property bool powerConfirm: Defaults.values.powerConfirm
      property string launcherPlacement: Defaults.values.launcherPlacement
      property string settingsPlacement: Defaults.values.settingsPlacement
      property string shortcutsPlacement: Defaults.values.shortcutsPlacement
      property string wallpaperPlacement: Defaults.values.wallpaperPlacement
      property string themePlacement: Defaults.values.themePlacement
      property string powerPlacement: Defaults.values.powerPlacement
      property string notificationActionsPlacement: Defaults.values.notificationActionsPlacement
      property string switcherPlacement: Defaults.values.switcherPlacement
      property string clockPlacement: Defaults.values.clockPlacement
      property string notificationCenterPlacement: Defaults.values.notificationCenterPlacement
      property string chatAiPlacement: Defaults.values.chatAiPlacement
      property string switcherOrientation: Defaults.values.switcherOrientation
      property string switcherScope: Defaults.values.switcherScope
      property bool switcherGroupApps: Defaults.values.switcherGroupApps
      property bool switcherShowTitle: Defaults.values.switcherShowTitle
      property bool switcherShowApp: Defaults.values.switcherShowApp
      property bool switcherShowWorkspace: Defaults.values.switcherShowWorkspace
      property int switcherIconSize: Defaults.values.switcherIconSize
      property int switcherMaxShown: Defaults.values.switcherMaxShown
      property bool switcherReleaseSwitch: Defaults.values.switcherReleaseSwitch
      property bool switcherPreviews: Defaults.values.switcherPreviews
      property bool clockShowAgenda: Defaults.values.clockShowAgenda
      property string mainMonitor: Defaults.values.mainMonitor
      property string launcherTab: Defaults.values.launcherTab
      property string clockDate: Defaults.values.clockDate
      property bool clockSeconds: Defaults.values.clockSeconds
      property int launcherResults: Defaults.values.launcherResults
      property int launcherHistory: Defaults.values.launcherHistory
      property bool dock: Defaults.values.dock
      property string dockPosition: Defaults.values.dockPosition
      property string dockMonitors: Defaults.values.dockMonitors
      property string dockApps: Defaults.values.dockApps
      property string dockSize: Defaults.values.dockSize
      property bool dockAutoHide: Defaults.values.dockAutoHide
      property bool dockOverWindows: Defaults.values.dockOverWindows
      property var dockPinned: Defaults.values.dockPinned
      property bool dockLauncher: Defaults.values.dockLauncher
      property int dockAutoHideDelay: Defaults.values.dockAutoHideDelay
      property int dockIconSize: Defaults.values.dockIconSize
      property int dockHoverZoom: Defaults.values.dockHoverZoom
      property bool dockHoverHighlight: Defaults.values.dockHoverHighlight
      property int dockSpacing: Defaults.values.dockSpacing
      property bool dockSpacingSame: Defaults.values.dockSpacingSame
      property int dockMarginTop: Defaults.values.dockMarginTop
      property int dockMarginBottom: Defaults.values.dockMarginBottom
      property int dockMarginLeft: Defaults.values.dockMarginLeft
      property int dockMarginRight: Defaults.values.dockMarginRight
      property bool launcherAppGrid: Defaults.values.launcherAppGrid
      property int launcherGridIconSize: Defaults.values.launcherGridIconSize
      property int launcherGridColumns: Defaults.values.launcherGridColumns
      property int launcherGridRows: Defaults.values.launcherGridRows
      property var launcherEngines: Defaults.values.launcherEngines
      property string cpuLayout: Defaults.values.cpuLayout
      property string ramLayout: Defaults.values.ramLayout
      property string diskLayout: Defaults.values.diskLayout
      property string volumeLayout: Defaults.values.volumeLayout
      property string networkLayout: Defaults.values.networkLayout
      property var webApps: Defaults.values.webApps
      property string webAppCommand: Defaults.values.webAppCommand
      property string defaultBrowser: Defaults.values.defaultBrowser
      property string defaultMail: Defaults.values.defaultMail
      property string defaultFileManager: Defaults.values.defaultFileManager
      property string defaultTextEditor: Defaults.values.defaultTextEditor
      property string defaultTerminal: Defaults.values.defaultTerminal
      property string defaultImageViewer: Defaults.values.defaultImageViewer
      property string defaultVideoPlayer: Defaults.values.defaultVideoPlayer
      property string defaultMusicPlayer: Defaults.values.defaultMusicPlayer
      property string defaultPdfViewer: Defaults.values.defaultPdfViewer
      property string defaultArchiveManager: Defaults.values.defaultArchiveManager
      property string defaultTorrentClient: Defaults.values.defaultTorrentClient
      property string cpuAction: Defaults.values.cpuAction
      property bool cpuActionTerminal: Defaults.values.cpuActionTerminal
      property bool cpuActionFloating: Defaults.values.cpuActionFloating
      property string ramAction: Defaults.values.ramAction
      property bool ramActionTerminal: Defaults.values.ramActionTerminal
      property bool ramActionFloating: Defaults.values.ramActionFloating
      property string diskAction: Defaults.values.diskAction
      property bool diskActionTerminal: Defaults.values.diskActionTerminal
      property bool diskActionFloating: Defaults.values.diskActionFloating
      property string networkAction: Defaults.values.networkAction
      property bool networkActionTerminal: Defaults.values.networkActionTerminal
      property bool networkActionFloating: Defaults.values.networkActionFloating
      property string connectionAction: Defaults.values.connectionAction
      property bool connectionActionTerminal: Defaults.values.connectionActionTerminal
      property bool connectionActionFloating: Defaults.values.connectionActionFloating
      property string bluetoothAction: Defaults.values.bluetoothAction
      property bool bluetoothActionTerminal: Defaults.values.bluetoothActionTerminal
      property bool bluetoothActionFloating: Defaults.values.bluetoothActionFloating
      property string agentDefault: Defaults.values.agentDefault
      property string agentClick: Defaults.values.agentClick
      property string agentMiddleClick: Defaults.values.agentMiddleClick
      property string agentFolder: Defaults.values.agentFolder
      property bool agentFloating: Defaults.values.agentFloating
      property string volumeAction: Defaults.values.volumeAction
      property bool volumeActionTerminal: Defaults.values.volumeActionTerminal
      property bool volumeActionFloating: Defaults.values.volumeActionFloating
      property var chatAiProviders: Defaults.values.chatAiProviders
      property bool chatAiListDir: Defaults.values.chatAiListDir
      property bool chatAiFindFiles: Defaults.values.chatAiFindFiles
      property bool chatAiSearchText: Defaults.values.chatAiSearchText
      property bool chatAiReadFile: Defaults.values.chatAiReadFile
      property bool chatAiWebSearch: Defaults.values.chatAiWebSearch
      property bool chatAiWebFetch: Defaults.values.chatAiWebFetch
      property bool chatAiShellDocs: Defaults.values.chatAiShellDocs
      property bool chatAiShellIpc: Defaults.values.chatAiShellIpc
      property string chatAiFolders: Defaults.values.chatAiFolders
      property string chatAiExclude: Defaults.values.chatAiExclude
      property int chatAiHistory: Defaults.values.chatAiHistory
      property string chatAiDefaultProvider: Defaults.values.chatAiDefaultProvider
      property bool chatAiShowUsage: Defaults.values.chatAiShowUsage
      property bool chatAiShowHint: Defaults.values.chatAiShowHint
      property bool chatAiShowAccess: Defaults.values.chatAiShowAccess
      property var barCollapsed: Defaults.values.barCollapsed
      property var barGroupsOff: Defaults.values.barGroupsOff
      property var barDisabled: Defaults.values.barDisabled
      property var barLastPlace: ({})
      property var barLeft: Defaults.values.barLeft
      property var barCenter: Defaults.values.barCenter
      property var barRight: Defaults.values.barRight
      property var barDividers: Defaults.values.barDividers
      property var disabledPlugins: Defaults.values.disabledPlugins
      // The plugins' settings, by key ("<plugin>.<name>"); only those changed.
      property var pluginSettings: ({})
    }
  }
}
