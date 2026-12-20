import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config

// Screen-centered modal panel: a full-screen backdrop (dimmed, with `dimmed`)
// and a framed panel that takes exclusive keyboard focus. Children go inside the frame.
// Every key, Escape included, is passed on through `keyPressed` first, so the
// owner can use it for something of its own (closing a dropdown's list, say);
// a click outside the panel always emits `closeRequested`, and so does
// Escape, unless the owner's `keyPressed` accepted it.
//
// The owner controls visibility (bind `open`) and reacts to the signals;
// this component keeps no state of its own about being open.
//
// The backdrop and the frame are two separate layer-shell surfaces (see
// frameWindow below) so a blur layer rule can target just the frame.
//
// With a `placement` on the bar ("bar-left", "bar-center" or "bar-right";
// `attached` is then true), the panel opens against the bar instead, like
// the clock panel, at that end or in the middle of it (the left end is the
// top one of a side bar): on the focused monitor's bar, following it - with nothing dimmed. Neither of these windows
// shows then: the frame is drawn inside that screen's bar (see
// config/BarSlots.qml), which also takes care of the click outside. So it is,
// wherever it opens, while the screen frame is on (see `onBarFrame`): the
// bar's window draws the frame too, and the two are blurred together.
PanelWindow {
  id: root

  // Design size of the frame; it shrinks to fit smaller screens.
  property real maxPanelWidth: 800
  property real maxPanelHeight: 600
  // The height the frame is placed for when it's shorter: a frame whose
  // height follows its content (the launcher's) keeps its top where a frame
  // this tall would have it, rather than moving as it grows and shrinks. 0
  // centers it on its own height.
  property real placementHeight: 0
  // Whether the frame may grow to all the room the screen has for it
  // (`roomHeight`) rather than 90 % of it: a panel whose height follows its
  // content (the chat AI's) sets it.
  property bool fitScreen: false
  // Whether the frame covers the whole screen, bar included, whatever
  // maxPanelWidth, maxPanelHeight and the placement ask (the workspace
  // cube's). Unframed, only the backdrop's dimming shows around the content.
  // It doesn't fade or grow in: it shows whole at once, so content drawn as
  // the screen was takes over seamlessly.
  property bool fullScreen: false
  // Opacity of the frame's own fill (never its content, see contentHolder
  // below, or its border, which follows Theme.widgetOpacity directly).
  property real panelOpacity: Theme.widgetOpacity
  // Whether the frame is drawn; without it only the children show, over the
  // backdrop.
  property bool framed: true
  // Whether the rest of the screen is darkened while it's open (none of the
  // shell's panels is now); the backdrop still catches a click outside
  // either way.
  property bool dimmed: false
  // How dark it gets then (the opacity of the black laid over the screen).
  property real dimOpacity: 0.4
  // Gets keyboard focus each time the panel opens (default: the frame).
  property Item focusTarget: frame
  // Whether the panel is open; the owner binds it (not `visible`, which an
  // attached panel keeps false).
  property bool open: false
  // Where the panel opens: "center" (of the screen), against its left or
  // right edge halfway down ("center-left", "center-right", as far from that
  // edge as the bar is from it), against the bar at its
  // left end, in its middle or at its right end ("bar-left", "bar-center",
  // "bar-right"), or the same against the screen's edge opposite the bar
  // ("opposite-left", "opposite-center", "opposite-right"), as far from it
  // and from the sides as the bar is from its own; one of
  // Settings.panelPlacements.
  property string placement: "center"
  // Whether it opens against the bar rather than centered on the screen
  // (see above). A screen with no bar (Settings.barAllMonitors) has nothing
  // to attach to, so the panel is centered there.
  readonly property bool attached: root.placement.startsWith("bar-") && Settings.barShownOn(root.targetScreen?.name ?? "")
  // Where along the bar an attached panel goes: "left", "center" or "right".
  readonly property string barAlign: root.attached ? root.placement.slice(4) : "center"
  // Whether it opens against the edge opposite the bar.
  readonly property bool opposite: root.placement.startsWith("opposite-")

  // Attached, where it stands along the bar, on its screen: the bar's
  // edges at its start (left, or top for a side bar) and end, the screen's
  // length along the bar, and the place barAlign asks for, at an end of the
  // bar or centered on the screen.
  readonly property string alongStartEdge: Theme.barVertical ? "top" : "left"
  readonly property string alongEndEdge: Theme.barVertical ? "bottom" : "right"
  readonly property real screenLength: Theme.barVertical ? root.areaHeight : root.areaWidth
  readonly property real panelLength: Theme.barVertical ? frame.height : frame.width
  readonly property real barStartOnScreen: Theme.barVertical ? Theme.barMarginTop : Theme.barMarginLeft
  readonly property real barEndOnScreen: root.screenLength - (Theme.barVertical ? Theme.barMarginBottom : Theme.barMarginRight)
  readonly property real alongWanted: root.barAlign === "left" ? root.barStartOnScreen
    : root.barAlign === "right" ? root.barEndOnScreen - root.panelLength
    : (root.screenLength - root.panelLength) / 2
  // With the screen frame on, never over its bands at either end: as far
  // from them as a panel against the frame stands (Theme.frameInset). Read
  // by the bar's slot (see the frame's alongOnScreen).
  readonly property real alongMin: root.onFrame ? Theme.frameInset(root.alongStartEdge, true) : -Infinity
  readonly property real alongMax: root.onFrame ? root.screenLength - Theme.frameInset(root.alongEndEdge, true) - root.panelLength : Infinity
  readonly property real alongOnScreen: Math.max(root.alongMin, Math.min(root.alongMax, root.alongWanted))
  // Whether it's flush with the bar's start or end, whose corner there is
  // then squared off (see Bar.qml's popupLayer.atStartEnd).
  readonly property bool flushBarStart: root.attached && Theme.panelGap <= 0 && Math.abs(root.alongOnScreen - root.barStartOnScreen) < 0.5
  readonly property bool flushBarEnd: root.attached && Theme.panelGap <= 0 && Math.abs(root.alongOnScreen + root.panelLength - root.barEndOnScreen) < 0.5
  // Whether the bar stands on the panel's screen.
  readonly property bool screenHasBar: Settings.barShownOn(root.targetScreen?.name ?? "")

  // Whether the panel is placed and sized from the screen frame
  // (modules/Frame/ScreenFrame.qml), while it's on, rather than from the
  // bar's margins.
  readonly property bool onFrame: Theme.frameSize > 0
  // Whether, not attached to the bar, it's drawn in the bar's window all the
  // same, where it stands on the screen: while the screen frame is on, on a
  // screen with the bar, whose window draws the frame (see Bar.qml's
  // frameShape). As a surface of its own, its blur took in the frame's
  // color along their seam, and showed it as a line. Not full-screen, nor
  // dimmed (the bar's window has no dimming backdrop under it).
  readonly property bool onBarFrame: root.onFrame && !root.attached && !root.fullScreen && !root.dimmed && BarSlots.slotFor(root.targetScreen) !== null

  // How far the panel stands from the screen's `edge`: from the screen
  // frame while it's on, as an attached panel does from the bar (see
  // Theme.frameInset); `fallback`, from the bar's margins, otherwise.
  function edgeOffset(edge, fallback) {
    return root.onFrame ? Theme.frameInset(edge, root.screenHasBar) : fallback
  }

  // The area inside the screen frame a panel keeps to, in the backdrop's
  // coordinates: centered panels are centered in it, and panels are sized
  // to fit it.
  readonly property real innerLeft: Theme.frameInset("left", root.screenHasBar)
  readonly property real innerTop: Theme.frameInset("top", root.screenHasBar)
  readonly property real innerWidth: root.areaWidth - root.innerLeft - Theme.frameInset("right", root.screenHasBar)
  readonly property real innerHeight: root.areaHeight - root.innerTop - Theme.frameInset("bottom", root.screenHasBar)

  // Where the frame stands on its screen: in its own window, or where the
  // bar's slot puts it (see Bar.qml's panelSlot), along the bar and off its
  // edge by Theme.attachOffset().
  readonly property rect screenRect: {
    if (!root.attached) return Qt.rect(frameWindow.panelX, frameWindow.panelY, frame.width, frame.height)
    const near = ({ top: Theme.barMarginTop, bottom: Theme.barMarginBottom, left: Theme.barMarginLeft, right: Theme.barMarginRight })[Theme.barPosition]
    const across = near + Theme.barHeight + Theme.attachOffset()
    if (Theme.barVertical) {
      const x = Theme.barPosition === "left" ? across : root.areaWidth - across - frame.width
      return Qt.rect(x, root.alongOnScreen, frame.width, frame.height)
    }
    const y = Theme.barPosition === "top" ? across : root.areaHeight - across - frame.height
    return Qt.rect(root.alongOnScreen, y, frame.width, frame.height)
  }

  // The screen frame's edges the panel stands flush against (no gap), as
  // far as it puts it from them or closer, wherever its placement or its
  // size (all the height, say) takes it: it joins the frame there as an
  // attached panel joins the bar, squared on that side, and curving out of
  // it with curved joins. On the bar's side, there's only frame to touch
  // while its band runs past the bar, and an attached panel touches the bar
  // there instead.
  readonly property var touchedEdges: {
    if (!root.onFrame || Theme.panelGap > 0 || root.fullScreen || !root.framed) return []
    const r = root.screenRect
    const room = { left: r.x, top: r.y, right: root.areaWidth - r.x - r.width, bottom: root.areaHeight - r.y - r.height }
    return ["top", "bottom", "left", "right"].filter(edge => {
      if (edge === Theme.barPosition && root.screenHasBar && !Theme.barAutoHide && (root.attached || !Theme.frameBarSide)) return false
      return room[edge] <= Theme.frameInset(edge, root.screenHasBar) + 0.5
    })
  }
  // Those, and for an attached panel the bar's side too: what the panel's
  // curved joins don't curve toward, and the corners it fills.
  readonly property var blockedEdges: root.attached ? root.touchedEdges.concat([Theme.barPosition]) : root.touchedEdges

  // Whether the panel's `corner` is squared off against the frame: on an
  // edge it touches.
  function frameCorner(corner) {
    return root.touchedEdges.some(edge => Theme.cornerOn(corner, edge))
  }

  // The frame's inner corners the panel stands in, flush against both its
  // edges there (or, attached, against the bar and a band beside it): the
  // frame squares its own corner off there too (see
  // modules/Frame/FrameShape.qml), so the two meet square.
  readonly property var cornersInFrame: {
    const corners = []
    for (const vertical of ["top", "bottom"]) {
      for (const side of ["left", "right"]) {
        if (!root.blockedEdges.includes(vertical) || !root.blockedEdges.includes(side)) continue
        if (!root.touchedEdges.includes(vertical) && !root.touchedEdges.includes(side)) continue
        corners.push(vertical + side.charAt(0).toUpperCase() + side.slice(1))
      }
    }
    return corners
  }

  // The curved joins with the frame: one set per edge it touches, each
  // left out toward an edge it also touches (the frame's corner) or the bar.
  readonly property var frameJoins: root.touchedEdges.map(edge => {
    const vertical = edge === "left" || edge === "right"
    return {
      edge: edge,
      vertical: vertical,
      showStart: !root.blockedEdges.includes(vertical ? "top" : "left"),
      showEnd: !root.blockedEdges.includes(vertical ? "bottom" : "right")
    }
  })
  // How far those curves reach past the panel, on each side, for its
  // window to make room for them (see frameWindow).
  readonly property real joinSize: Theme.curvedJoins && root.framed ? Theme.joinRadius : 0
  readonly property real padTop: root.frameJoins.some(j => j.vertical && j.showStart) ? root.joinSize : 0
  readonly property real padBottom: root.frameJoins.some(j => j.vertical && j.showEnd) ? root.joinSize : 0
  readonly property real padLeft: root.frameJoins.some(j => !j.vertical && j.showStart) ? root.joinSize : 0
  readonly property real padRight: root.frameJoins.some(j => !j.vertical && j.showEnd) ? root.joinSize : 0
  // The bar widget that opened the panel, if any (it no longer decides the
  // screen: see targetScreen).
  property Item anchorItem: null

  // The frame, e.g. to size content from it.
  readonly property Item panel: frame
  // Where the frame's left edge stands on its screen, attached to the bar
  // or not (e.g. for a window shown beside it).
  readonly property real panelX: root.screenRect.x
  default property alias content: contentHolder.data

  signal closeRequested()
  // Emitted each time the panel opens.
  signal opened()
  // A key that neither Escape nor the focused item used; set
  // `event.accepted = true` to consume it.
  signal keyPressed(var event)

  // Set once the panel is built: a lazily built panel's `open` changes while
  // it is being built, and it opens in Component.onCompleted instead, once.
  property bool built: false

  // Follows the focused monitor (or the anchor's screen) while open, so a
  // panel that isn't attached to a bar moves with the mouse to another monitor.
  screen: root.targetScreen

  WlrLayershell.layer: WlrLayer.Overlay
  // A distinct namespace from frameWindow's default one (shared with the
  // bar, pills, popups and OSDs, all of which do want to blur) so a blur
  // layer rule can leave the backdrop out - see frameWindow below.
  WlrLayershell.namespace: "quickshell:backdrop"

  // Fills the whole screen (rather than just sizing to its content) so
  // the dimmed backdrop below covers everything and clicks outside the
  // panel are swallowed instead of reaching windows behind it.
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  color: "transparent"
  aboveWindows: true
  // No keyboard focus of its own: frameWindow below takes it instead.
  focusable: false
  // Ignore the bar's reserved exclusive zone so the backdrop covers the
  // whole screen, including the strip behind the top bar.
  exclusionMode: ExclusionMode.Ignore

  // How far it has come in, from 0 (gone) to 1 (all there), easing toward
  // `open`: an attached panel slides out from under the bar, the others grow
  // a little as they fade in (see frame), and the reverse as it closes.
  // Driven by an animation of its own rather than a Behavior, which doesn't
  // animate the first change of a panel built already open (see below).
  property real progress: 0
  // Whether it's drawn: while open, and while it's still going away.
  readonly property bool shown: root.open || root.progress > 0

  NumberAnimation {
    id: progressAnimation
    target: root
    property: "progress"
    duration: Theme.animationDuration
    easing.type: Easing.OutCubic
  }

  // Eases `progress` to 1 while open, to 0 otherwise.
  function animateProgress() {
    progressAnimation.stop()
    progressAnimation.to = root.open ? 1 : 0
    progressAnimation.start()
  }

  visible: root.shown && !root.attached && !root.onBarFrame

  onOpenChanged: {
    if (root.open && root.built) root.opened()
    root.animateProgress()
  }

  // A panel only built when it opens (see the *Module.qml files, which load
  // it with a LazyLoader, kept a moment longer so it can animate away) is open
  // from the start, so `open` and `hostSlot` never change for it: it opens
  // here instead.
  Component.onCompleted: {
    root.built = true
    root.animateProgress()
    if (!root.open) return
    root.opened()
    if (root.hostSlot) Qt.callLater(() => root.focusTarget.forceActiveFocus())
  }

  // For an attached panel, where its body is drawn: back toward the bar by the
  // part not out yet.
  readonly property point slide: {
    const hidden = root.attached ? 1 - root.progress : 0
    if (Theme.barVertical) return Qt.point((Theme.barPosition === "left" ? -1 : 1) * hidden * frame.width, 0)
    return Qt.point(0, (Theme.barPosition === "bottom" ? 1 : -1) * hidden * frame.height)
  }

  // What the bar takes up across its edge of the screen, margins included.
  readonly property real barZone: Theme.barZone()

  // The panel's screen: the focused monitor, so it follows the mouse to
  // another monitor, attached to that screen's bar or not. (A bar button
  // that opened it is on the focused monitor when clicked.)
  readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0] ?? null

  // The bar slot an open attached panel's frame is drawn in, if any (or
  // one against the screen frame's, see onBarFrame).
  readonly property Item hostSlot: root.shown && (root.attached || root.onBarFrame) ? BarSlots.slotFor(root.targetScreen) : null
  // The room the frame sizes itself to: the backdrop's, or the target
  // screen's for a panel drawn in the bar (whose backdrop never shows).
  readonly property real areaWidth: (root.attached || root.onBarFrame) && root.targetScreen ? root.targetScreen.width : root.width
  readonly property real areaHeight: (root.attached || root.onBarFrame) && root.targetScreen ? root.targetScreen.height : root.height

  // The tallest the frame can be with `fitScreen`: the screen's height less
  // the bar, a gap (Settings.panelGap) between the frame and the bar, and
  // between it and the far edge of the screen the same margin as a tall
  // popup menu keeps (see PopupMenu's room). Centered on the whole screen,
  // the frame keeps clear of the bar on both sides. With the screen frame on,
  // all of the area inside it (see innerHeight), or for a panel attached to
  // a top or bottom bar, from there to the frame across the screen.
  // The tallest the frame can be on this screen, whatever maxPanelHeight
  // asks: `roomHeight` with `fitScreen`, else 90 % of the screen (attached,
  // what the bar leaves). A panel showing whole rows sizes them to fit it.
  // With the screen frame on, the same within the area inside it (see
  // innerHeight), an attached panel reaching from the bar to the frame.
  readonly property real heightLimit: root.fitScreen ? root.roomHeight
    : !root.attached ? (root.onFrame ? root.innerHeight : root.areaHeight) * 0.9
    : root.onFrame ? root.roomHeight
    : Theme.barVertical ? root.areaHeight - Theme.barMarginTop - Theme.barMarginBottom
    : root.areaHeight - root.barZone - 20
  readonly property real roomHeight: {
    const gap = Math.max(0, Theme.panelGap)
    const edge = 10
    if (root.onFrame) {
      if (root.attached && !Theme.barVertical) {
        const near = Theme.barPosition === "top" ? Theme.barMarginTop : Theme.barMarginBottom
        const far = Theme.barPosition === "top" ? "bottom" : "top"
        return root.areaHeight - near - Theme.barHeight - Theme.attachOffset() - Theme.frameInset(far, root.screenHasBar)
      }
      return root.innerHeight
    }
    if (Theme.barVertical) return root.areaHeight - 2 * edge
    if (root.attached) return root.areaHeight - root.barZone - Theme.attachOffset() - edge
    if (root.opposite) return root.areaHeight - root.barZone - gap - edge
    return root.areaHeight - 2 * (root.barZone + gap)
  }

  // Takes the keyboard once in the bar (its window gets it from the bar's
  // focus grab), a tick later so the frame has actually moved there; by
  // then a panel closed at once may already be gone.
  onHostSlotChanged: {
    if (root.hostSlot) Qt.callLater(() => root?.focusTarget?.forceActiveFocus())
  }

  Connections {
    target: root.hostSlot

    function onDismissed() {
      root.closeRequested()
    }
  }

  // Backdrop covering the whole screen (dimmed with `dimmed`); clicking it closes the
  // panel, like clicking outside any other modal dialog. A click actually
  // on the frame never reaches this MouseArea to begin with - it's a
  // separate, topmost surface - but the bounds check is kept as a safety
  // net against stacking surprises.
  MouseArea {
    anchors.fill: parent
    onClicked: mouse => {
      const insidePanel = mouse.x >= frameWindow.panelX && mouse.x <= frameWindow.panelX + frame.width
        && mouse.y >= frameWindow.panelY && mouse.y <= frameWindow.panelY + frame.height
      if (!insidePanel) root.closeRequested()
    }

    Rectangle {
      visible: root.dimmed
      anchors.fill: parent
      color: "black"
      opacity: root.dimOpacity
    }
  }

  // The actual dialog, its own layer-shell surface on Quickshell's default
  // namespace (like the bar, pills, popups and OSDs, see services/Blur.qml)
  // rather than root's: Hyprland blurs whatever's behind a whole surface,
  // and the frame used to share the backdrop's, which meant the dim blurred
  // too instead of staying sharp. Centered with explicit margins (rather
  // than left unanchored) so its on-screen geometry is known here, for the
  // bounds check above.
  PanelWindow {
    id: frameWindow

    // Only once the backdrop's own window is actually up, not just when
    // it's asked to be: Hyprland stacks surfaces on the same layer in
    // creation order, so a frame created first would end up under the
    // backdrop, which would then swallow every click meant for it.
    visible: root.backingWindowVisible
    screen: root.screen

    WlrLayershell.layer: WlrLayer.Overlay
    // Takes the keyboard when it opens (Hyprland focuses a newly mapped
    // OnDemand surface). Not Exclusive: Hyprland then only sends pointer
    // input to this surface, so a click outside would never reach the
    // backdrop and the panel couldn't be closed that way. Full-screen, there
    // is no outside to click, so it keeps the keyboard exclusively: on
    // demand, Hyprland (with follow_mouse) gives it to the window under the
    // pointer as soon as a drag or a click moves it.
    WlrLayershell.keyboardFocus: root.fullScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    anchors {
      top: true
      left: true
    }
    // Against the edge opposite the bar, as far from it as the bar is from
    // its own edge, at the place along it the placement names (its top for
    // "left" beside a side bar); or halfway down, centered or against a side
    // (beside a bar on that side, as far from it as windows are).
    // (Each distance from an edge goes through edgeOffset, which keeps it
    // clear of the screen frame; the window reaches past the panel by the
    // pads, for the curved joins with the frame.)
    margins.left: frameWindow.panelX - root.padLeft
    margins.top: frameWindow.panelY - root.padTop
    readonly property real panelX: {
      // (Full-screen, it covers the whole screen, from its corner.)
      if (root.fullScreen) return 0
      if (root.opposite && Theme.barVertical) {
        return Theme.barPosition === "left" ? root.areaWidth - frame.width - root.edgeOffset("right", Theme.barMarginLeft) : root.edgeOffset("left", Theme.barMarginRight)
      }
      const align = root.opposite ? root.placement.slice(9)
        : root.placement === "center-left" ? "left"
        : root.placement === "center-right" ? "right"
        : "center"
      if (align === "left") return root.edgeOffset("left", Theme.barPosition === "left" ? root.barZone : Theme.barMarginLeft)
      if (align === "right") return root.areaWidth - frame.width - root.edgeOffset("right", Theme.barPosition === "right" ? root.barZone : Theme.barMarginRight)
      if (root.onFrame) return root.innerLeft + (root.innerWidth - frame.width) / 2
      return (root.areaWidth - frame.width) / 2
    }
    readonly property real panelY: {
      if (root.fullScreen) return 0
      if (root.opposite && Theme.barVertical) {
        const align = root.placement.slice(9)
        if (align === "left") return root.edgeOffset("top", Theme.barMarginTop)
        if (align === "right") return root.areaHeight - frame.height - root.edgeOffset("bottom", Theme.barMarginBottom)
        if (root.onFrame) return root.innerTop + (root.innerHeight - frame.height) / 2
        return (root.areaHeight - frame.height) / 2
      }
      if (!root.opposite && root.onFrame) return root.innerTop + (root.innerHeight - Math.max(frame.height, Math.min(root.placementHeight, root.innerHeight * 0.9))) / 2
      if (!root.opposite) return (root.areaHeight - Math.max(frame.height, Math.min(root.placementHeight, root.areaHeight * 0.9))) / 2
      return Theme.barPosition === "bottom" ? root.edgeOffset("top", Theme.barMarginBottom) : root.areaHeight - frame.height - root.edgeOffset("bottom", Theme.barMarginTop)
    }
    implicitWidth: frame.width + root.padLeft + root.padRight
    implicitHeight: frame.height + root.padTop + root.padBottom

    color: "transparent"
    aboveWindows: true
    focusable: true
    exclusionMode: ExclusionMode.Ignore

    // Grabbed here, from this window's own visibility, rather than root's:
    // frameWindow's `visible` only mirrors root's a binding tick later, so
    // requesting focus from root's own visibleChanged could fire before
    // this window (and its surface) actually exists yet to grab it.
    onVisibleChanged: {
      if (frameWindow.visible) root.focusTarget.forceActiveFocus()
    }

    // Where the panel shows in this window, on the screen, for the
    // workspace cube to draw it on its faces (see Panels.areaSources); a
    // panel in a bar is the bar's, and a full-screen one (the cube itself)
    // covers the screen rather than showing on it.
    QtObject {
      id: areaSource
      readonly property string screenName: root.screen?.name ?? ""
      readonly property var areas: frameWindow.visible && !root.hostSlot && !root.fullScreen
        ? [{ x: frameWindow.panelX, y: frameWindow.panelY, width: frame.width, height: frame.height, radii: frame.cornerRadii }]
        : []
      Component.onCompleted: Panels.registerAreas(areaSource)
      Component.onDestruction: Panels.unregisterAreas(areaSource)
    }

    Item {
      id: frame
      // In the bar's slot while an attached panel is open, in frameWindow
      // otherwise.
      parent: root.hostSlot ?? frameWindow.contentItem
      // In its own window, past the room kept for the curved joins.
      x: root.hostSlot ? 0 : root.padLeft
      y: root.hostSlot ? 0 : root.padTop
      // Hidden with the panel, so what it holds (gauges easing, timers
      // running on `visible`) stops while it's closed instead of keeping
      // the bar redrawing.
      visible: root.shown
      // Read by the bar's slot to place it along the bar, or where it stands
      // on the screen when it's there against the screen frame.
      readonly property string barAlign: root.barAlign
      readonly property bool floating: root.onBarFrame
      readonly property var cornersInFrame: root.cornersInFrame
      readonly property real progress: root.progress
      // Its corners' radii, [topLeft, topRight, bottomLeft, bottomRight],
      // for the workspace cube drawing it on its faces (see
      // Panels.areaSources).
      readonly property var cornerRadii: [body.topLeftRadius, body.topRightRadius, body.bottomLeftRadius, body.bottomRightRadius]
      readonly property real alongOnScreen: root.alongOnScreen
      readonly property bool flushBarStart: root.flushBarStart
      readonly property bool flushBarEnd: root.flushBarEnd
      readonly property real screenX: frameWindow.panelX
      readonly property real screenY: frameWindow.panelY
      // How tall it may grow while open, from where it stands: a frame
      // whose height follows its content (placementHeight) keeps its top,
      // up to the height it's placed for. The bar's click catcher leaves
      // room for all of it from the start (see Bar.qml's panelHole).
      readonly property real reachHeight: root.placementHeight > 0 && !root.attached && !root.opposite
        ? Math.max(frame.height, Math.min(root.placementHeight, root.heightLimit)) : frame.height
      // An attached frame stays within the bar's span, and leaves room for
      // the bar itself; with the screen frame on, a panel stays within the
      // area inside it, one attached to a side bar reaching up to it. Whole pixels, so its sides sit on pixel edges, as the
      // curved joins beside them do (see the bar's panelSlot).
      width: root.fullScreen ? root.areaWidth : Math.floor(Math.min(root.maxPanelWidth, !root.attached ? (root.onFrame ? root.innerWidth : root.areaWidth) * 0.9
        : Theme.barVertical && root.onFrame ? root.areaWidth - (Theme.barPosition === "left" ? Theme.barMarginLeft : Theme.barMarginRight) - Theme.barHeight - Theme.attachOffset() - Theme.frameInset(Theme.barPosition === "left" ? "right" : "left", root.screenHasBar)
        : Theme.barVertical ? root.areaWidth - root.barZone - 20
        : root.onFrame ? root.areaWidth - Math.max(Theme.barMarginLeft, Theme.frameInset("left", true)) - Math.max(Theme.barMarginRight, Theme.frameInset("right", true))
        : root.areaWidth - Theme.barMarginLeft - Theme.barMarginRight))
      height: root.fullScreen ? root.areaHeight : Math.floor(Math.min(root.maxPanelHeight, root.heightLimit))
      focus: true
      // Full-screen, it shows whole from the start, its content taking over
      // the screen as it was; it fades out as it closes.
      opacity: root.fullScreen && root.open ? 1 : root.progress

      // Not attached, it grows from a little smaller as it comes in (not
      // full-screen either: the content does its own opening then).
      transform: Scale {
        origin.x: frame.width / 2
        origin.y: frame.height / 2
        xScale: root.attached || root.fullScreen ? 1 : 0.94 + 0.06 * root.progress
        yScale: root.attached || root.fullScreen ? 1 : 0.94 + 0.06 * root.progress
      }

      // Curves it out of the bar when attached flush against it.
      // None on the side flush with an end of the bar, where there is no bar
      // edge to curve from.
      BarFillets {
        visible: root.attached && root.framed
        showStart: root.barAlign !== "left" && !root.touchedEdges.includes(root.alongStartEdge)
        showEnd: root.barAlign !== "right" && !root.touchedEdges.includes(root.alongEndEdge)
        // Growing in as the panel arrives, and going first as it leaves
        // (see Theme.joinGrow).
        progress: root.progress
        color: body.color
        borderColor: body.border.color
      }

      // Curves it out of the screen frame where it stands flush against it
      // (see frameJoins), as out of the bar above. Moved with the body as it
      // slides out from under the bar, the edges they curve into moving
      // along: those against the frame aren't the bar's.
      Item {
        anchors.fill: parent
        transform: Translate {
          x: root.slide.x
          y: root.slide.y
        }

        Repeater {
          model: root.frameJoins

          BarFillets {
            required property var modelData
            vertical: modelData.vertical
            barAtTop: modelData.edge === "top"
            barAtLeft: modelData.edge === "left"
            showStart: modelData.showStart
            showEnd: modelData.showEnd
            size: Math.min(root.joinSize, (modelData.vertical ? width : height) / 2)
            progress: root.progress
            active: Theme.curvedJoins && size > 0
            color: body.color
            borderColor: body.border.color
          }
        }
      }

      Keys.onPressed: event => {
        // Escape goes to the owner first, so it can use it for something of
        // its own (closing a dropdown's list, say) instead of the panel; it
        // only closes the panel if that leaves it unaccepted.
        root.keyPressed(event)
        if (event.key === Qt.Key_Escape && !event.accepted) {
          root.closeRequested()
          event.accepted = true
        }
      }

      // Clips the body at the frame's edges (the bar's, on the side against
      // it) while it slides out from under the bar or back.
      Item {
        anchors.fill: parent
        clip: root.attached && root.progress < 1

        Rectangle {
          id: body
          width: frame.width
          height: frame.height
          transform: Translate {
            x: root.slide.x
            y: root.slide.y
          }
          radius: Theme.radiusFor(Math.min(width, height))
          topLeftRadius: root.frameCorner("topLeft") ? 0 : root.attached ? Theme.attachedCorner(radius, "topLeft") : radius
          topRightRadius: root.frameCorner("topRight") ? 0 : root.attached ? Theme.attachedCorner(radius, "topRight") : radius
          bottomLeftRadius: root.frameCorner("bottomLeft") ? 0 : root.attached ? Theme.attachedCorner(radius, "bottomLeft") : radius
          bottomRightRadius: root.frameCorner("bottomRight") ? 0 : root.attached ? Theme.attachedCorner(radius, "bottomRight") : radius
          color: root.framed ? Theme.fade(Theme.pillColor, root.panelOpacity) : "transparent"
          // The border follows the real widget opacity (and Theme.borderOpaque),
          // not `panelOpacity`: a panel like the settings one can clamp its own
          // fill higher to stay readable, but that readability floor isn't a
          // reason to also mute how much the border itself fades.
          border.color: root.framed ? Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity) : "transparent"
          border.width: root.framed ? Theme.borderWidth : 0

          // Content never fades with the widget opacity, same as a bar pill's:
          // only the fill and border do, so text and icons stay fully readable.
          // A separate item from `body` so it doesn't inherit the fill/border's
          // own opacity/color handling.
          Item {
            id: contentHolder
            anchors.fill: parent
          }
        }
      }
    }
  }
}
