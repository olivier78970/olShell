pragma Singleton

import Quickshell
import QtQuick

// Shared visual constants for the shell. Import via `qs.config`.
Singleton {
  // Adjustable from the settings panel (see Settings.qml).
  readonly property bool barAutoHide: Settings.barAutoHide
  readonly property int barAutoHideDelay: Settings.barAutoHideDelay
  readonly property string barPosition: Settings.barPosition
  // Whether the bar stands against the left or right edge of the screen, its
  // widgets stacked in a column, instead of the top or bottom one.
  readonly property bool barVertical: barPosition === "left" || barPosition === "right"
  // The side of the bar facing the middle of the screen, where its popups and
  // attached panels open.
  readonly property string barInward: ({ top: "bottom", bottom: "top", left: "right", right: "left" })[barPosition]
  // Text size of the figures a bar widget shows (a percentage, a count),
  // relative to the font size: smaller on a side bar, stacked under the
  // widget's icon, to fit its width.
  readonly property real barFigureScale: barVertical ? 0.75 : 1
  readonly property int barHeight: Settings.barHeight
  readonly property int barMarginLeft: Settings.barMarginLeft
  readonly property int barMarginRight: Settings.barMarginRight
  readonly property int barMarginTop: Settings.barMarginTop
  readonly property int barMarginBottom: Settings.barMarginBottom
  readonly property int panelGap: Settings.panelGap
  readonly property int frameSize: Settings.frameSize
  readonly property bool frameBarSide: Settings.frameBarSide
  // The radius of the screen frame's inner corners and of its curves into
  // the bar (modules/Frame/FrameShape.qml): the widgets' radius, or one of
  // its own.
  readonly property int frameRadius: Settings.frameRadiusSame ? radius : Settings.frameRadius
  // Whether the screen frame touches the bar's inward edge (see
  // modules/Frame/ScreenFrame.qml): it's on, there's no gap, and the bar
  // stays put. They then join like the bar and an attached panel.
  readonly property bool frameTouchesBar: frameSize > 0 && panelGap <= 0 && !barAutoHide
  // Whether the frame's band runs past the bar (Theme.frameBarSide), between
  // it and what's attached to it: those then meet the frame's inner edge as
  // they would the bar's (see attachOffset).
  readonly property bool frameUnderPanels: frameSize > 0 && frameBarSide && !barAutoHide
  // How long an animation takes (a bar widget's popup sliding out or back
  // in), in ms: 0, so things snap instead, with animations turned off.
  readonly property int animationDuration: Settings.animations ? Settings.animationDuration : 0
  // The last part of a surface's animation in, in time, over which its
  // curved joins grow in, and the frame's or the bar's corners beside it
  // square off: they appear as it arrives (and go first as it leaves).
  readonly property real joinTail: 0.25
  // The same for the joins along an edge facing the way it slides (the
  // bar's, say, beside a panel sliding down from a top bar): they grow in
  // place rather than coming in with the slide, and over that quarter alone
  // seemed to appear at once.
  readonly property real joinTailFacing: 0.5

  // How far those joins have grown for a surface at `progress` (from 0 to
  // 1): 0 until the last part of its animation (the longer one with
  // `facing`), 1 once it's all there, easing in and out of it. The surfaces
  // ease their progress out (Easing.OutCubic), so the time is read back
  // from it first: most of the progress is covered early on.
  function joinGrow(progress, facing) {
    const tail = facing ? joinTailFacing : joinTail
    const time = 1 - Math.cbrt(Math.max(0, 1 - progress))
    const t = Math.max(0, Math.min(1, (time - (1 - tail)) / tail))
    return t * t * (3 - 2 * t)
  }
  // Whether surfaces join with curves: turned on, and only without borders
  // (a border would run along the curve and the bar's edge both).
  readonly property bool curvedJoins: Settings.curvedJoins && Settings.borderWidth === 0
  // The radius of the curved joins: the widgets' radius, or one of its own.
  readonly property real joinRadius: Settings.curvedJoinsRadiusSame ? radius : Settings.curvedJoinsRadius
  readonly property string barStyle: Settings.barStyle
  // The corner radius of the bar's own background in the "full" style
  // (modules/Bar/Bar.qml): the widgets' radius, or one of its own.
  readonly property int barRadius: Settings.barRadiusSame ? radius : Settings.barRadius
  // Where each OSD goes: the position and distance shared by every OSD, or
  // its own.
  readonly property string volumeOsdPosition: Settings.volumeOsdSame ? Settings.osdPosition : Settings.volumeOsdPosition
  readonly property int volumeOsdMargin: Settings.volumeOsdSame ? Settings.osdMargin : Settings.volumeOsdMargin
  readonly property string lockKeysOsdPosition: Settings.lockKeysOsdSame ? Settings.osdPosition : Settings.lockKeysOsdPosition
  readonly property int lockKeysOsdMargin: Settings.lockKeysOsdSame ? Settings.osdMargin : Settings.lockKeysOsdMargin
  // Colors below come from GeneratedColors.qml, regenerated by matugen
  // from the current wallpaper (see matugen/quickshell-theme.json.template and
  // WallpaperPanel.qml's apply()).
  readonly property color backgroundColor: GeneratedColors.backgroundColor
  readonly property color borderColor: GeneratedColors.borderColor
  readonly property color textColor: GeneratedColors.textColor
  readonly property color accentColor: GeneratedColors.accentColor
  readonly property color pillColor: GeneratedColors.pillColor
  readonly property color outlineColor: outlineOf(pillColor, textColor)
  // For values that need attention (a nearly full disk, a saturated CPU).
  readonly property color warningColor: "#f38ba8"
  readonly property color separatorColor: Qt.darker(textColor, 1.3)
  readonly property string fontFamily: Settings.fontFamily
  readonly property int fontWeight: Settings.fontWeight
  readonly property real fontLetterSpacing: Settings.fontLetterSpacing
  // Settings.fontCaps as the font's capitalization.
  readonly property int fontCapitalization: ({
    none: Font.MixedCase,
    upper: Font.AllUppercase,
    lower: Font.AllLowercase,
    small: Font.SmallCaps
  })[Settings.fontCaps]
  readonly property bool fontItalic: Settings.fontItalic
  readonly property bool fontUnderline: Settings.fontUnderline
  readonly property bool fontOutline: Settings.fontOutline
  readonly property int pillPadding: 15
  readonly property real widgetOpacity: Settings.opacity
  readonly property real widgetSpacing: Settings.spacing
  // Corner radius for every rounded item (pills, panels, dialogs, cards,
  // buttons, dots...). Items use radiusFor() so a radius larger than half
  // an item's size just makes it fully round instead of distorting it.
  readonly property int radius: Settings.radius
  // Width of the outline drawn around surfaces (pills, popups, panels,
  // dialogs, cards, the OSD), in Theme.outlineColor so it follows the theme.
  // 0 turns borders off.
  readonly property int borderWidth: Settings.borderWidth
  // Whether that outline stays fully opaque instead of fading along with the
  // widget opacity (surfaces still fade; just not their border).
  readonly property bool borderOpaque: Settings.borderOpaque
  // How far the border color is pulled from the surface color toward the
  // text color (0 = same as the surface, 1 = the text color). Deriving it
  // from the theme's own colors keeps the outline visible on every palette.
  readonly property real borderContrast: 0.35


  // Border color for a surface of color `surface` with text color `text`
  // (any color values, e.g. a theme preview's).
  function outlineOf(surface, text) {
    const fg = Qt.color(text)
    return Qt.tint(Qt.color(surface), Qt.rgba(fg.r, fg.g, fg.b, borderContrast))
  }

  // `color` with its alpha scaled by `factor` (0-1), for fading a surface's
  // fill or border by a widget-opacity value without touching item-level
  // `opacity` (which would also fade whatever is drawn on top of it).
  function fade(color, factor) {
    const c = Qt.color(color)
    return Qt.rgba(c.r, c.g, c.b, c.a * factor)
  }

  // How far a panel attached to the bar sits from the bar's edge, away
  // from it: the gap setting, or with none, back into the bar by the border
  // width so the two borders overlap instead of doubling up.
  function panelOffset() {
    return panelGap > 0 ? panelGap : -borderWidth
  }

  // How far a surface attached to the bar (a panel, a widget's menu, the
  // notification pop-ups) sits from the bar's edge: panelOffset() from the
  // bar, or with the screen frame's band past the bar, panelOffset() from
  // that band's inner edge (the band itself panelOffset() from the bar).
  function attachOffset() {
    return panelOffset() + (frameUnderPanels ? frameSize + panelOffset() : 0)
  }

  // How far a surface placed against the screen frame (a panel, the
  // notification pop-ups) sits from the screen's `edge` while the frame is
  // on (see modules/Frame/ScreenFrame.qml): panelOffset() from the frame's
  // inner edge. On the bar's side of a screen showing the bar (`hasBar`),
  // that's attachOffset() from the bar while the frame's band runs past it,
  // or panelOffset() from where the windows start when the band is left out.
  // An auto-hiding bar comes over the frame, which then runs along that edge.
  function frameInset(edge, hasBar) {
    if (hasBar && !barAutoHide && edge === barPosition) {
      if (!frameBarSide) return barZone() + panelOffset()
      const near = ({ top: barMarginTop, bottom: barMarginBottom, left: barMarginLeft, right: barMarginRight })[edge]
      return near + barHeight + attachOffset()
    }
    return frameSize + panelOffset()
  }

  // Whether `corner` ("topLeft", "topRight", "bottomLeft" or "bottomRight")
  // lies on `side` ("top", "bottom", "left" or "right") of its rectangle.
  function cornerOn(corner, side) {
    const vertical = corner.startsWith("top") ? "top" : "bottom"
    const horizontal = corner.endsWith("Left") ? "left" : "right"
    return side === vertical || side === horizontal
  }

  // Radius for an attached panel's (or popup's) `corner`: squared off on the
  // side against the bar when there's no gap between them, so the panel
  // flows out of the bar, `radius` otherwise.
  function attachedCorner(radius, corner) {
    return panelGap <= 0 && cornerOn(corner, barPosition) ? 0 : radius
  }

  // Whether the bar's (or a pill's) `corner` is squared off for a popup flush
  // with one of the bar's ends: the corner on the bar's inward side, at its
  // start (left, or top for a side bar) when `atStart`, at its end when `atEnd`.
  function flatBarCorner(corner, atStart, atEnd) {
    if (!cornerOn(corner, barInward)) return false
    const startSide = barVertical ? corner.startsWith("top") : corner.endsWith("Left")
    return startSide ? atStart : atEnd
  }

  // What the bar takes up across its edge of the screen, margins included:
  // its thickness and the margins on either side of it.
  function barZone() {
    return barVertical ? barMarginLeft + barHeight + barMarginRight : barMarginTop + barHeight + barMarginBottom
  }

  // Where an OSD `size` pixels wide (or tall) goes along an axis of an area
  // `area` long: at the start, the middle or the end of it, following
  // `position` (such as "bottom-center"; "top"/"left" is the start), `margin`
  // away from the edge. `vertical` picks the part of the position read.
  function osdOffset(position, margin, area, size, vertical) {
    const place = position.split("-")[vertical ? 0 : 1]
    if (place === "top" || place === "left") return margin
    if (place === "bottom" || place === "right") return area - size - margin
    return (area - size) / 2
  }

  function radiusFor(size) {
    return Math.min(radius, size / 2)
  }

  // The same for the bar's own background, by barRadius.
  function barRadiusFor(size) {
    return Math.min(barRadius, size / 2)
  }

  // The same for the curved joins beside an item `size` pixels tall (or
  // wide), so a curve never reaches past half of it.
  function joinRadiusFor(size) {
    return Math.min(joinRadius, size / 2)
  }

  // Height of the pill containers grouping each bar section - always
  // matches the bar's own height so widgets fill it edge to edge.
  function pillHeight() {
    return barHeight
  }

  // Square size for tray icons and the active window's icon, derived from the
  // font size so they stay proportional to the text next to them (20 px at
  // the default 18 px font).
  function trayIconSize() {
    return Math.round(fontSize() * 1.1)
  }

  // Text size in pixels, from the settings; every text scales from it.
  function fontSize() {
    return Settings.fontSize
  }
}
