import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

// The dock: a pill centered along an edge of a monitor (every one, the main
// one or the focused one, see Settings.dockMonitors and screen below; the
// bottom, or the edge of Settings.dockPositionOn() for that monitor,
// its icons then in a column on the left or right edge, or a corner: at that
// end of the top or bottom edge ("top-left"...), or of the left or right edge,
// in a column ("left-top"...)), holding a button opening the launcher as an
// icon grid (with Settings.dockLauncher), then an icon for each open
// application, its windows gathered.
// Pinned applications (Settings.dockPinned) come first and stay while
// closed, a line dividing them from the others (and the app grid button
// from the applications). A click on an application focuses its window, or the next of its
// windows when one already has the focus, or starts it when none is open; a
// middle click opens a new one; a right click opens its menu (pin or unpin
// it). Shown while Settings.dock is on (see
// shell.qml), and it keeps its room free from
// the windows (or floats over them, with Settings.dockOverWindows), its
// margins set as the bar's are. With Settings.dockAutoHide
// it hides exactly as the bar does (see modules/Bar/Bar.qml): it slides off
// the screen and fades once the pointer has been away from it for
// Settings.dockAutoHideDelay, the windows taking its room, and comes back,
// the windows making room again, as soon as the pointer is at its edge.
PanelWindow {
  id: root

  // The edge it stands against, where along it (the end of a corner: "left"
  // or "right" on the top or bottom edge, "top" or "bottom" on a side one;
  // else "center"), and whether its icons are in a column.
  readonly property string position: Settings.dockPositionOn(root.screen?.name ?? Settings.activeMainMonitor)
  readonly property string edge: root.position.split("-")[0]
  readonly property string along: root.position.split("-")[1] ?? "center"
  readonly property bool vertical: root.edge === "left" || root.edge === "right"
  // The margin on the near side (between the screen edge and the dock), and
  // on the far one (between the dock and the windows), as the bar's.
  readonly property real nearMargin: root.edgeMargin(root.edge)
  readonly property int farMargin: ({ top: Settings.dockMarginBottom, bottom: Settings.dockMarginTop, left: Settings.dockMarginRight, right: Settings.dockMarginLeft })[root.edge]

  // The screen frame (modules/Frame/ScreenFrame.qml), while it's on: the
  // dock stands inside it, its margins counted from the frame's inner edge
  // rather than the screen's (but on the bar's side, where Hyprland lays it
  // out past the bar already). A side with no margin touches the frame and
  // joins it as a panel does (see components/ModalPanel.qml's touchedEdges):
  // over its border, squared on that side, curving out of it with curved
  // joins, and the frame's own corner it stands in squared off too.
  readonly property bool onFrame: Theme.frameSize > 0
  readonly property bool besideBar: Settings.barShownOn(root.screen?.name ?? "") && !Theme.barAutoHide
  // The dock's margin setting on the screen's `side`.
  function marginOf(side) {
    return ({ top: Settings.dockMarginTop, bottom: Settings.dockMarginBottom, left: Settings.dockMarginLeft, right: Settings.dockMarginRight })[side]
  }
  // Whether the frame runs along the screen's `side` for the dock.
  function framedSide(side) {
    return root.onFrame && !(root.besideBar && side === Theme.barPosition)
  }
  // Whether Hyprland lays the window out inside the frame already: one
  // reserving no room is placed after every reservation, the frame's
  // included, and one reserving some along with the bar's, before the
  // frame's (on the Overlay layer, see ScreenFrame.qml's `reserve`).
  readonly property bool laidOutInFrame: root.exclusiveZone <= 0
  // How far the dock stands from where it's laid out on the screen's
  // `side`: its margin, past the frame's band there when that's from the
  // screen's edge (drawn in the bar's slot, or a window Hyprland lays out
  // from there), and then with no margin over the frame's border by its
  // width, as a panel flush against it (Theme.panelOffset). Drawn in the
  // bar's slot, on the bar's side, past the bar as a panel stands from it.
  function edgeMargin(side) {
    const margin = root.marginOf(side)
    if (root.hosted && !root.framedSide(side) && root.besideBar && side === Theme.barPosition) return Theme.frameInset(side, true) + margin
    if (!root.framedSide(side) || (root.laidOutInFrame && !root.hosted)) return margin
    return Math.max(0, Theme.frameSize + (margin > 0 ? margin : -Theme.borderWidth))
  }
  // The bar's slot the dock is drawn in while the screen frame is on and
  // this screen's bar spans it (see Bar.qml's dockSlot): in the bar's own
  // window, the dock and the frame are blurred together, once, as a panel
  // against the frame is (a surface of its own, blurred apart, took in the
  // frame's color along their seam and looked different from it). This
  // window then draws nothing: it only keeps its room free from the
  // windows and finds the pointer at its edge.
  readonly property Item hostSlot: root.onFrame ? BarSlots.dockSlotFor(root.screen) : null
  readonly property bool hosted: root.hostSlot !== null
  // Whether the dock reaches the screen's `side`: its own edge, or an end
  // of it, while it's as long as its edge or in that corner.
  function reaches(side) {
    if (side === root.edge) return true
    const ends = root.vertical ? ["top", "bottom"] : ["left", "right"]
    return ends.includes(side) && (Settings.dockSize === "full" || root.along === side)
  }
  // The screen's sides whose frame the dock touches, with no margin there,
  // while it reaches them: the frame's bands, and drawn in the bar's slot
  // with no gap (Settings.panelGap), the band past the bar (as a panel
  // against the frame touches it, see components/ModalPanel.qml).
  readonly property var touchedEdges: {
    if (!root.onFrame) return []
    return ["top", "bottom", "left", "right"].filter(side => {
      if (root.marginOf(side) > 0 || !root.reaches(side)) return false
      if (root.framedSide(side)) return true
      return root.hosted && root.besideBar && side === Theme.barPosition && Theme.frameBarSide && Theme.panelGap <= 0
    })
  }
  // Whether it touches the bar itself, drawn in its slot with no margin on
  // the bar's side and no gap, the frame's band left out there
  // (Theme.frameBarSide off): it then meets the bar as a panel attached to
  // it does, squared against it and curving out of it, and no curve from
  // the frame runs toward it.
  readonly property bool barTouched: root.hosted && root.besideBar && !Theme.frameBarSide && Theme.panelGap <= 0
    && root.marginOf(Theme.barPosition) <= 0 && root.reaches(Theme.barPosition)
  // Those sides, and the bar's when it touches it: what its curved joins
  // don't curve toward, and the corners it squares off.
  readonly property var blockedEdges: root.barTouched ? root.touchedEdges.concat([Theme.barPosition]) : root.touchedEdges
  // Whether the dock's `corner` is squared off against the frame or the
  // bar: on a side it touches.
  function frameCorner(corner) {
    return root.blockedEdges.some(side => Theme.cornerOn(corner, side))
  }
  // How far the dock has come in, from 0 (hidden) to 1, easing as it slides
  // and fades (see pill): its curves grow in at the end of it and go first
  // as it leaves, as a panel's do (Theme.joinGrow).
  property real revealProgress: root.revealed ? 1 : 0

  Behavior on revealProgress {
    NumberAnimation { duration: root.revealDuration; easing.type: Easing.OutCubic }
  }

  // The frame's inner corners the dock stands in, against both its sides
  // there (or against the bar and a band beside it), touching the frame on
  // one at least: the frame squares them off too (see
  // BarSlots.inFrameCorners), as the dock's curves grow in (frameWeight), so
  // the two meet square.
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
  readonly property real frameWeight: Theme.joinGrow(root.revealProgress)
  // The curved joins: one set per side of the frame it touches, and one out
  // of the bar when it touches it (`bar`), each left out toward another
  // side it touches or the bar.
  readonly property var frameJoins: root.blockedEdges.map(side => {
    const vertical = side === "left" || side === "right"
    return {
      edge: side,
      vertical: vertical,
      bar: !root.touchedEdges.includes(side),
      showStart: !root.blockedEdges.includes(vertical ? "top" : "left"),
      showEnd: !root.blockedEdges.includes(vertical ? "bottom" : "right")
    }
  })
  // How far those curves reach past the dock, and the room the window keeps
  // for them: along the dock, beside its ends (out of the window's margin
  // there, see padOf), and past it, away from the edge, for those curving
  // from a band at one of its ends (outerRoom).
  readonly property real joinSize: Theme.curvedJoins ? Theme.joinRadius : 0
  readonly property real joinRoom: root.frameJoins.some(join => join.edge !== root.edge) ? root.joinSize : 0
  // The room kept inside the window on the screen's `side`, along the dock,
  // for the curve from the frame beside that end of it.
  function padOf(side) {
    const join = root.frameJoins.find(join => join.edge === root.edge)
    if (!join || side === root.edge) return 0
    const shown = side === "top" || side === "left" ? join.showStart : join.showEnd
    return shown ? Math.min(root.joinSize, root.edgeMargin(side)) : 0
  }

  Component.onCompleted: BarSlots.registerInFrameCorners(root)
  Component.onDestruction: BarSlots.unregisterInFrameCorners(root)
  // The space around the icons inside the pill, across the dock, and at its
  // ends: what makes the first and last icons as far from the ends as the
  // bar's widgets are from their pill's (Theme.pillPadding), the icons'
  // cells bringing their own padding (cellPad) to it.
  readonly property int padding: 6
  readonly property real endPadding: Math.max(0, Theme.pillPadding - root.cellPad)
  readonly property int iconSize: Settings.dockIconSize
  // How large the hovered icon grows (Settings.dockHoverZoom, 1 for not at
  // all), and the room the window keeps for it past the pill, on the side
  // away from the edge: transparent, it neither takes the pointer (see
  // zone, the mask) nor keeps the windows away (exclusiveZone).
  readonly property real zoom: Settings.dockHoverZoom / 100
  readonly property real zoomRoom: Math.ceil(root.iconSize * (root.zoom - 1))
  // The room past the pill, away from the screen edge: the zoom's, and
  // enough for the largest icon menu opened so far (it is drawn in this
  // window, see menu). Kept once taken: the window shrinking back as the
  // menu closed made the dock flicker, drawn at its new place a frame
  // before the compositor resized the window. It is transparent and takes
  // no pointer.
  property real menuRoom: 0
  readonly property real outerRoom: Math.max(root.zoomRoom, root.menuRoom, root.joinRoom)
  // The app grid button's glyph next to the applications' icons: its
  // outline this much of an icon.
  readonly property real glyphScale: 0.7
  // The space between two icons, as the bar's between its widgets: the
  // setting's, or the widget spacing.
  readonly property real spacing: Settings.dockSpacingSame ? Theme.widgetSpacing : Settings.dockSpacing
  // Each icon's cell: across the dock, the icon and on the screen edge's
  // side the room for its window dots; along it, the icon padded by half the
  // spacing on each side (6 px at most, for its highlight), the rest of the
  // spacing going between the cells, so the icons are `spacing` apart.
  readonly property int cellSize: root.iconSize + 12
  readonly property real cellPad: Math.min(6, root.spacing / 2)
  readonly property real cellAlong: root.iconSize + 2 * root.cellPad
  readonly property real cellWidth: root.vertical ? root.cellSize : root.cellAlong
  readonly property real cellHeight: root.vertical ? root.cellAlong : root.cellSize
  // Where a cell's icon sits: centered along the dock; across it, 4 px from
  // the side away from the edge, the dots' room on the other.
  readonly property real iconX: !root.vertical ? root.cellPad : root.edge === "left" ? 8 : 4
  readonly property real iconY: root.vertical ? root.cellPad : root.edge === "top" ? 8 : 4
  // The same for an icon without dots (a pinned application not open):
  // centered across the dock too.
  readonly property real centeredX: !root.vertical ? root.cellPad : (root.cellSize - root.iconSize) / 2
  readonly property real centeredY: root.vertical ? root.cellPad : (root.cellSize - root.iconSize) / 2

  // Whether it hides until the pointer reaches its edge, and whether it is
  // drawn right now: always, unless auto-hide is on and the pointer has
  // been away from it for Settings.dockAutoHideDelay.
  readonly property bool autoHide: Settings.dockAutoHide
  property bool revealed: !root.autoHide
  // How long showing or hiding it takes, in ms (0 with animations off).
  readonly property int revealDuration: Theme.animationDuration
  // The pill's depth from the edge, and the window's: the pill, plus the
  // near margin while auto-hiding (the window then reaches the screen edge
  // itself, carrying the margins inside: see insetLeft...).
  readonly property real thickness: root.vertical ? pill.width : pill.height
  readonly property real block: root.thickness + (root.autoHide ? root.nearMargin : 0)
  // The margins the dock is inset by inside the window, on each side, while
  // auto-hiding (the window carries them otherwise, but for the room kept
  // for the curves from the frame, see padOf).
  function insetOf(side) {
    if (side === ({ top: "bottom", bottom: "top", left: "right", right: "left" })[root.edge]) return 0
    return root.autoHide || root.hosted ? root.edgeMargin(side) : root.padOf(side)
  }
  // The window's own margin on the screen's `side` (see anchors).
  function windowMargin(side) {
    if (!root.settled || root.autoHide) return 0
    return root.edgeMargin(side) - root.padOf(side)
  }
  readonly property real insetLeft: root.insetOf("left")
  readonly property real insetRight: root.insetOf("right")
  readonly property real insetTop: root.insetOf("top")
  readonly property real insetBottom: root.insetOf("bottom")
  // Whether the pointer is on the dock, at its edge or on an icon's menu,
  // which keeps it shown.
  // A function rather than a bound property: the hover handlers call it as
  // their own state changes, before such a binding would have caught up
  // (it read the old value, and the dock never hid).
  function hovered() {
    return stayHover.hovered || stripHover.hovered || menuHover.hovered
  }
  // Whether its room is kept free from the windows: from the instant it is
  // revealed, until its hide animation has finished (as the bar's).
  property bool spaceReserved: !root.autoHide
  // Hyprland's own outer gap on the dock's side, added to the room it
  // reserves while auto-hiding: Hyprland doesn't pad a reservation that
  // comes and goes this fast (as the bar found). HyprlandWindows.gapsOut
  // lists them top, right, bottom, left.
  readonly property real hyprGapsOut: HyprlandWindows.gapsOut[["top", "right", "bottom", "left"].indexOf(root.edge)]

  onRevealedChanged: {
    // An icon's menu goes away with the dock.
    if (!root.revealed && menu.armed) root.closeMenu()
    if (root.revealed) {
      unreserveTimer.stop()
      root.spaceReserved = true
    } else {
      unreserveTimer.restart()
    }
  }
  // Whether a full-screen panel or a bar menu is open: the panel's
  // backdrop, or the bar's click catcher, over the whole screen, takes the
  // pointer from the dock, whose hover handlers then say it left (with a
  // bar menu, the dock kept showing and hiding). While auto-hiding, the dock
  // slides away as one opens and stays hidden until it has closed (it then
  // comes back as usual, the pointer at its edge); it neither watches the
  // edge nor heeds hovering meanwhile.
  readonly property bool panelOpen: Panels.all.some(panel => panel.visible) || BarSlots.menuOpen

  onPanelOpenChanged: {
    if (!root.panelOpen) return
    hideTimer.stop()
    // An icon's menu closes as a panel opens, the dock hiding or not.
    if (menu.armed) root.closeMenu()
    if (root.autoHide) root.revealed = false
  }
  onAutoHideChanged: {
    root.revealed = !root.autoHide || root.hovered()
    unreserveTimer.stop()
    root.spaceReserved = root.revealed
  }

  Timer {
    id: unreserveTimer
    interval: root.revealDuration
    onTriggered: root.spaceReserved = false
  }

  // The applications on the dock: the pinned ones (Settings.dockPinned)
  // first, in their order, whether open or not, then the other open ones, in
  // the order their first window opened. Each is { key, appId, entry,
  // windows, webApp }: its desktop entry's id (else its app id) gathering its
  // windows, the app id to find its icon by, its desktop entry (null for
  // none) and its windows, Hyprland's toplevels (none for a pinned one not
  // open). A web app's window (see WebApps.appOf) is one of its own, apart
  // from its browser's, with `webApp` its web app (its favicon as icon) and
  // no entry; pinned, its key ("webapp:" and its address) is kept in
  // Settings.dockPinned like a desktop entry's id (see pinIdOf). With
  // Settings.dockApps "monitor", only the windows on its own monitor count.
  readonly property var apps: {
    const apps = Settings.dockPinned.map(id => id.startsWith("webapp:")
      ? { key: id, appId: id, entry: null, windows: [], webApp: Settings.webApps.find(app => "webapp:" + app.url === id) ?? null }
      : { key: id, appId: id, entry: DesktopEntries.byId(id), windows: [] })
    for (const toplevel of Hyprland.toplevels.values) {
      const appId = root.appIdOf(toplevel)
      if (appId === "") continue
      if (Settings.dockApps === "monitor" && root.monitorOf(toplevel) !== root.screen?.name) continue
      const webApp = WebApps.appOf(toplevel)
      if (webApp) {
        const key = "webapp:" + webApp.url
        const app = apps.find(other => other.key === key)
        if (app) {
          app.windows.push(toplevel)
          app.appId = appId
        } else apps.push({ key: key, appId: appId, entry: null, windows: [toplevel], webApp: webApp })
        continue
      }
      const entry = DesktopEntries.heuristicLookup(appId)
      const key = entry?.id ?? appId
      const app = apps.find(other => other.key === key)
      if (app) app.windows.push(toplevel)
      else apps.push({ key: key, appId: appId, entry: entry, windows: [toplevel] })
    }
    return apps
  }

  // Its screen, from shell.qml's Variants (see Settings.dockScreenNames).
  // Never moved to another one: a dock following the focus is built anew on
  // the newly focused monitor, as moving a window that is up crashed
  // Quickshell (in QWindow::setScreen).
  property var modelData
  screen: root.modelData

  // Settings load a moment after this window's first frame, and a margin
  // the window gets while they are still arriving can be lost (as the bar
  // found): the margins are held at 0 until they have settled.
  property bool settled: false

  Timer {
    interval: 200
    running: true
    onTriggered: root.settled = true
  }

  // Spans its edge of the screen between the margins across it, the pill
  // centered in it; only the pill's strip takes the pointer, the rest
  // passing through to the windows. The margin on the far side isn't the
  // window's but part of the room it keeps (exclusiveZone). While
  // auto-hiding, the window reaches the screen's edges instead, the margins
  // inside it, so the pointer at the edge is in the window.
  anchors {
    top: root.edge !== "bottom"
    bottom: root.edge !== "top"
    left: root.edge !== "right"
    right: root.edge !== "left"
  }
  margins.top: root.edge !== "bottom" ? root.windowMargin("top") : 0
  margins.bottom: root.edge !== "top" ? root.windowMargin("bottom") : 0
  margins.left: root.edge !== "right" ? root.windowMargin("left") : 0
  margins.right: root.edge !== "left" ? root.windowMargin("right") : 0
  implicitWidth: root.vertical ? root.block + root.outerRoom : pill.width
  implicitHeight: root.vertical ? pill.height : root.block + root.outerRoom
  // The room kept free from the windows: the pill and the far margin, plus
  // Hyprland's gap while auto-hiding, and only while its space is reserved;
  // none with Settings.dockOverWindows, the dock then floating over them.
  // Inside the screen frame, less the frame's band, which the frame reserves
  // itself past the dock's room (Hyprland lays it out after).
  exclusionMode: ExclusionMode.Normal
  exclusiveZone: {
    if (!root.settled || Settings.dockOverWindows) return 0
    if (root.autoHide && !root.spaceReserved) return 0
    const zone = root.thickness + root.farMargin
    if (root.autoHide) return zone + root.hyprGapsOut
    return root.framedSide(root.edge) ? Math.max(0, zone - Theme.frameSize) : zone
  }
  color: "transparent"
  focusable: false
  // While hidden, only the strip flush with the screen edge takes the
  // pointer, so it can find the dock again; once shown, the dock's strip
  // does too.
  mask: Region {
    item: root.autoHide && !root.revealed ? hoverStrip : root.hosted ? nothing : zone

    Region {
      item: root.autoHide ? hoverStrip : nothing
    }

    Region {
      item: menu.shown && !root.hosted ? menu : nothing
    }
  }

  Item {
    id: nothing
  }

  // What the dock draws, its strip and its icon menu: in this window, or
  // drawn in the bar's slot (see hostSlot), there against the screen's edge,
  // all along it, as deep as the dock with its near margin and the room
  // past it (laid out as this window is while auto-hiding).
  Item {
    id: content
    parent: root.hostSlot ?? root.contentItem
    readonly property real depth: root.thickness + root.nearMargin + root.outerRoom
    x: root.hosted && root.edge === "right" ? root.screen.width - width : 0
    y: root.hosted && root.edge === "bottom" ? root.screen.height - height : 0
    width: !root.hosted ? root.width : root.vertical ? content.depth : root.screen.width
    height: !root.hosted ? root.height : root.vertical ? root.screen.height : content.depth
    // The strip's and the open menu's rectangles in the bar's slot, for its
    // window's input mask (see Bar.qml's dockZoneMask).
    readonly property rect zoneRect: Qt.rect(content.x + zone.x, content.y + zone.y, zone.width, zone.height)
    readonly property rect menuRect: menu.shown ? Qt.rect(content.x + menu.x, content.y + menu.y, menu.width, menu.height) : Qt.rect(0, 0, 0, 0)
  }

  // Flush with the screen edge, along the whole window, while
  // auto-hiding: the pointer resting there keeps the dock shown.
  Item {
    id: hoverStrip
    readonly property real depth: 10
    x: root.edge === "right" ? parent.width - width : 0
    y: root.edge === "bottom" ? parent.height - height : 0
    width: root.vertical ? hoverStrip.depth : parent.width
    height: root.vertical ? parent.height : hoverStrip.depth

    HoverHandler {
      id: stripHover
      onHoveredChanged: root.hoverChanged()
    }
  }

  // The pointer left the dock and its edge: hides after the delay.
  function hoverChanged() {
    // (Not while an icon is dragged: it holds the pointer; nor while an
    // icon's menu opens or just closed: the window growing for it, or the
    // catcher going away, makes the hover handlers say the pointer left
    // (see closeMenu).
    // Once it's open, the pointer leaving the dock and the menu starts the
    // timer, which closes the menu too.)
    if (root.panelOpen || root.dragIndex >= 0 || root.menuOpening || menuSettle.running) return
    if (root.hovered()) hideTimer.stop()
    else if (root.autoHide) hideTimer.restart()
  }

  // Reveals the dock once the pointer reaches its edge, polling Hyprland's
  // cursor position as the bar does: a quick flick to the edge can cross the
  // strip without a single event in it. The edge is where the dock's window
  // starts: the screen's, or past what other surfaces reserve there (the
  // bar on the same edge), as Hyprland's monitor list gives it.
  Timer {
    interval: 50
    running: root.autoHide && !root.revealed && !root.panelOpen
    repeat: true
    onTriggered: edgeCheck.running = true
  }

  Process {
    id: edgeCheck
    // The pointer's position on the first line, then the monitors as JSON.
    command: ["hyprctl", "--batch", "cursorpos ; j/monitors"]
    stdout: StdioCollector {
      onStreamFinished: {
        const newline = text.indexOf("\n")
        const parts = text.slice(0, newline).trim().split(",").map(part => parseInt(part.trim(), 10))
        if (parts.length !== 2 || parts.some(isNaN)) return
        const [cx, cy] = parts
        let monitor = null
        try {
          monitor = JSON.parse(text.slice(newline + 1)).find(other => other.name === root.screen.name)
        } catch (e) {}
        // The room reserved on the dock's edge (Hyprland lists left, top,
        // right, bottom), but for the dock's own while it is still kept
        // (during its hide animation), and the screen frame's, whose band
        // the dock comes out of.
        const reserved = monitor?.reserved?.[["left", "top", "right", "bottom"].indexOf(root.edge)] ?? 0
        const offset = Math.max(0, reserved - root.exclusiveZone - (root.framedSide(root.edge) && root.laidOutInFrame ? Theme.frameSize : 0))
        const screen = root.screen
        // On the dock's own monitor, both ways: a monitor next to it, past
        // the edge, is beyond that edge's coordinates too (the dock then kept
        // coming back while the pointer was anywhere on it).
        const onScreen = cx >= screen.x && cx < screen.x + screen.width
          && cy >= screen.y && cy < screen.y + screen.height
        const depth = hoverStrip.depth
        const nearEdge = onScreen && ({
          top: cy >= screen.y + offset && cy < screen.y + offset + depth,
          bottom: cy < screen.y + screen.height - offset && cy >= screen.y + screen.height - offset - depth,
          left: cx >= screen.x + offset && cx < screen.x + offset + depth,
          right: cx < screen.x + screen.width - offset && cx >= screen.x + screen.width - offset - depth
        })[root.edge]
        // (A poll still running as the dock was revealed by the one before
        // it is ignored: it would stop the hide timer the pointer leaving
        // the edge has just started, and the dock would stay shown.)
        if (nearEdge && !root.revealed && !root.panelOpen) {
          root.revealed = true
          // Hides after the delay unless the pointer is on the dock or its
          // edge (it may have flicked to the edge and away without a hover
          // event, and then no leaving one starts the timer either).
          if (root.hovered()) hideTimer.stop()
          else hideTimer.restart()
        }
      }
    }
  }

  Timer {
    id: hideTimer
    interval: Settings.dockAutoHideDelay
    onTriggered: {
      if (root.menuOpening) return
      root.revealed = false
      if (menu.armed) root.closeMenu()
    }
  }

  // Starts another copy of application `app`, a new window even while it
  // has some: a web app's through WebApps.launch, else its desktop entry's
  // (nothing for one without either).
  function launchNew(app) {
    if (app.webApp) WebApps.launch(app.webApp, "", true)
    else app.entry?.execute()
  }

  // Whether application `app` can be started again (launchNew).
  function canLaunch(app) {
    return app.webApp != null || app.entry != null
  }

  // Asks each of `windows` (Hyprland's toplevels) to close, as the close
  // shortcut does: an application may still ask first (unsaved work).
  function closeWindows(windows) {
    for (const window of windows) Hyprland.dispatch("hl.dsp.window.close({ window = " + JSON.stringify("address:0x" + window.address.replace(/^0x/, "")) + " })")
  }

  // The name of the monitor window `toplevel` is on ("" while unknown).
  function monitorOf(toplevel) {
    return toplevel.monitor?.name ?? toplevel.workspace?.monitor?.name ?? ""
  }

  // A window's application id: its Wayland app id, or else its Hyprland
  // class ("" for a window not mapped yet).
  function appIdOf(toplevel) {
    return toplevel.wayland?.appId || toplevel.lastIpcObject?.class || ""
  }

  // The application being dragged (its place in `apps`; -1 for none) and how
  // far along the dock, in pixels. While it is, the icons between where it
  // was and where it would go move aside (shiftOf), and its own follows the
  // pointer.
  property int dragIndex: -1
  property real dragOffset: 0
  // From one application's icon to the next's.
  readonly property real pitch: root.iconSize + root.spacing
  // Whether the app grid button is shown (it needs the launcher widget).
  readonly property bool launcherShown: Settings.dockLauncher && Settings.widgetEnabled("launcher")
  // The lines after the app grid button, and between the pinned
  // applications and the others (when there are both sides): their
  // thickness, and their length across the dock.
  readonly property real dividerWidth: Math.max(1, Theme.borderWidth)
  readonly property real dividerLength: root.iconSize * 0.6
  // Where the dragged application would go. A pinned one, among the pinned
  // ones. Another one, among or right after the pinned ones, to be pinned
  // there; further on, or with nothing to start it by (see pinIdOf), nowhere
  // (its own place).
  readonly property int dropIndex: {
    if (root.dragIndex < 0) return -1
    const pinned = Settings.dockPinned.length
    const target = Math.max(0, Math.min(root.apps.length - 1, Math.round(root.dragIndex + root.dragOffset / root.pitch)))
    if (root.dragIndex < pinned) return Math.min(target, pinned - 1)
    if (target > pinned || root.pinIdOf(root.apps[root.dragIndex]) === "") return root.dragIndex
    return target
  }

  // How far the line after the pinned applications moves while one that
  // isn't pinned is dragged where it would be pinned: a place further, as
  // the pinned ones it would join move aside for it.
  property real dividerShift: root.dragIndex >= Settings.dockPinned.length && root.dropIndex !== root.dragIndex ? root.pitch : 0

  Behavior on dividerShift {
    NumberAnimation { duration: Theme.animationDuration; easing.type: Easing.OutCubic }
  }

  // How far application `index`'s icon moves aside for the dragged one.
  function shiftOf(index) {
    const from = root.dragIndex
    const to = root.dropIndex
    if (from < 0 || index === from) return 0
    if (from < to && index > from && index <= to) return -root.pitch
    if (to < from && index >= to && index < from) return root.pitch
    return 0
  }

  // The dragged application was let go: moves it where it would go (a
  // pinned one), or pins it there (another one).
  function drop() {
    const from = root.dragIndex
    const to = root.dropIndex
    const app = root.apps[from]
    root.dragIndex = -1
    root.dragOffset = 0
    if (from >= 0 && to !== from) {
      if (from < Settings.dockPinned.length) Settings.moveDockPinned(from, to - from)
      else Settings.pinDockApp(root.pinIdOf(app), to)
    }
    root.hoverChanged()
  }

  // What application `app` is pinned by in Settings.dockPinned: its desktop
  // entry's id, or for a web app its key ("webapp:" and its address); ""
  // for one that can't be pinned, with nothing to start it by.
  function pinIdOf(app) {
    if (app.entry) return app.entry.id
    if (app.webApp) return app.key
    return ""
  }

  // A click on an application: focuses its window (see focusApp), or starts
  // it when none is open (a pinned one; a web app through WebApps.launch, in
  // a new window: with Settings.dockApps "monitor", one may be open on
  // another monitor, and this monitor gets its own).
  function activate(app) {
    if (menu.armed) root.closeMenu()
    if (app.windows.length > 0) root.focusApp(app)
    else if (app.webApp) WebApps.launch(app.webApp, "", true)
    else app.entry?.execute()
  }

  // Focuses one of an application's windows: the one after the focused one
  // when it has the focus already (going round), else its first. The
  // pointer stays on the dock: Hyprland's warps (cursor.no_warps) are
  // turned off for the focus only, then put back as they were, in one
  // `hyprctl eval` so nothing else runs in between.
  function focusApp(app) {
    const current = app.windows.findIndex(window => window.activated)
    root.focusWindow(app.windows[(current + 1) % app.windows.length])
  }

  // Focuses window `window` (a Hyprland toplevel), the pointer staying where
  // it is (see focusApp).
  function focusWindow(window) {
    const target = JSON.stringify("address:0x" + window.address.replace(/^0x/, ""))
    Quickshell.execDetached(["hyprctl", "eval",
      "local warps = hl.get_config(\"cursor.no_warps\"); "
      + "hl.config({ cursor = { no_warps = true } }); "
      + "hl.dispatch(hl.dsp.focus({ window = " + target + " })); "
      + "hl.config({ cursor = { no_warps = warps } })"])
  }

  // An application's icon: its desktop entry's (`entry`: a theme icon, or a
  // file for an absolute path), or else one named after its app id; "" when
  // the icon theme has neither (as in the bar's window title).
  function iconOf(appId, entry) {
    const icon = entry ? entry.icon : ""
    if (icon.startsWith("/")) return "file://" + icon
    if (icon !== "") return Quickshell.iconPath(icon, true)
    return Quickshell.iconPath(appId, true) || Quickshell.iconPath(appId.toLowerCase(), true)
  }

  // The dock's strip: across the window but for the zoom's room
  // and the menu's room (outerRoom), as long as the pill. Centered between the side insets, or at
  // their end for a corner (placed, not anchored: anchors turned on and off
  // as the edge changes leave stale sizes).
  Item {
    id: zone
    parent: content
    readonly property real spanWidth: parent.width - root.insetLeft - root.insetRight
    readonly property real spanHeight: parent.height - root.insetTop - root.insetBottom
    // On whole pixels, as the pill's size (see pill): at a fraction, the
    // pill's side and the curve from the frame or the bar against it (see
    // frameJoins) each half covered the same pixel, which showed as a thin
    // line between them.
    x: Math.round(root.vertical ? (root.edge === "right" ? root.outerRoom : 0) : root.insetLeft + (root.along === "left" ? 0 : root.along === "right" ? zone.spanWidth - width : (zone.spanWidth - width) / 2))
    y: Math.round(!root.vertical ? (root.edge === "bottom" ? root.outerRoom : 0) : root.insetTop + (root.along === "top" ? 0 : root.along === "bottom" ? zone.spanHeight - height : (zone.spanHeight - height) / 2))
    width: root.vertical ? parent.width - root.outerRoom : pill.width
    height: root.vertical ? pill.height : parent.height - root.outerRoom

    // Once shown, the pointer anywhere in the strip keeps it shown.
    HoverHandler {
      id: stayHover
      onHoveredChanged: root.hoverChanged()
    }

    Rectangle {
      id: pill
      // Against the edge, past the near margin while auto-hiding (the
      // window then carries it inside).
      x: root.edge === "left" ? root.insetLeft : root.edge === "right" ? parent.width - width - root.insetRight : 0
      y: root.edge === "top" ? root.insetTop : root.edge === "bottom" ? parent.height - height - root.insetBottom : 0
      // Slides out past the edge and fades while hidden, as the bar.
      opacity: root.revealed ? 1 : 0

      Behavior on opacity {
        NumberAnimation { duration: root.revealDuration; easing.type: Easing.OutCubic }
      }

      transform: Translate {
        x: root.revealed || !root.vertical ? 0 : (root.edge === "left" ? -pill.width : pill.width)
        y: root.revealed || root.vertical ? 0 : (root.edge === "top" ? -pill.height : pill.height)

        Behavior on x {
          NumberAnimation { duration: root.revealDuration; easing.type: Easing.OutCubic }
        }

        Behavior on y {
          NumberAnimation { duration: root.revealDuration; easing.type: Easing.OutCubic }
        }
      }
      // As long as its icons, or with Settings.dockSize "full", as the
      // whole edge between the margins (see zone). Whole pixels, so its
      // sides sit on pixel edges, as the curved joins beside them do (see
      // zone's x).
      readonly property bool full: Settings.dockSize === "full"
      width: Math.ceil(!root.vertical && pill.full ? zone.spanWidth : row.implicitWidth + (root.vertical ? root.padding : root.endPadding) * 2)
      height: Math.ceil(root.vertical && pill.full ? zone.spanHeight : row.implicitHeight + (root.vertical ? root.endPadding : root.padding) * 2)
      radius: Theme.radiusFor(Math.min(width, height))
      // Its corner on the menu's side, at an end the menu (or its curved
      // join) reaches into, is squared off so the menu flows out of a
      // straight side (see the menu's joins); so are those on a side
      // touching the screen frame (see touchedEdges).
      topLeftRadius: menu.dockCornerSquared("topLeft") || root.frameCorner("topLeft") ? 0 : radius
      topRightRadius: menu.dockCornerSquared("topRight") || root.frameCorner("topRight") ? 0 : radius
      bottomLeftRadius: menu.dockCornerSquared("bottomLeft") || root.frameCorner("bottomLeft") ? 0 : radius
      bottomRightRadius: menu.dockCornerSquared("bottomRight") || root.frameCorner("bottomRight") ? 0 : radius
      color: Theme.fade(Theme.pillColor, Theme.widgetOpacity)
      border.color: Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity)
      border.width: Theme.borderWidth

      // Curves it out of the screen frame where it touches it, and out of
      // the bar (in the full bar style, which has an edge to curve from),
      // see frameJoins, as a panel curves out of them. Growing in as the dock
      // arrives, and going first as it leaves (see revealProgress), over the
      // longer part of it on its own edge, which faces the way it slides.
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
          progress: root.revealProgress
          facingSlide: modelData.vertical === root.vertical
          active: Theme.curvedJoins && size > 0 && (!modelData.bar || Theme.barStyle === "full")
          color: pill.color
          borderColor: pill.border.color
        }
      }

      // The cells in a line, or a column on a side edge, the icons `spacing`
      // apart (the cells' own padding is part of it).
      Grid {
        id: row
        // Its icons along a full dock: centered, or at a corner's end.
        readonly property real slack: root.vertical ? pill.height - row.implicitHeight - 2 * root.endPadding : pill.width - row.implicitWidth - 2 * root.endPadding
        readonly property real lead: root.endPadding + (root.along === "center" ? row.slack / 2 : root.along === "right" || root.along === "bottom" ? row.slack : 0)
        x: root.vertical ? root.padding : row.lead
        y: root.vertical ? row.lead : root.padding
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        spacing: root.spacing - 2 * root.cellPad

        // The launcher button: opens the launcher as an icon grid (a middle
        // click opens it as the settings say). Along the dock, as long as its
        // glyph's drawn outline (smaller than an icon) plus the cells'
        // padding, so it is `spacing` from the first application as they are
        // from each other.
        DockCell {
          id: launcherCell
          // The glyph's outline along the dock.
          readonly property real ink: root.vertical ? launcherMetrics.tightBoundingRect.height : launcherMetrics.tightBoundingRect.width

          visible: root.launcherShown
          width: root.vertical ? root.cellWidth : launcherCell.ink + 2 * root.cellPad
          height: root.vertical ? launcherCell.ink + 2 * root.cellPad : root.cellHeight
          onClicked: LauncherState.toggle(true)
          onMiddleClicked: LauncherState.toggle()

          // The glyph's outline at a 100 px font, to size the font so the
          // outline is `glyphScale` of an application's icon (a font's glyph
          // only fills part of its size).
          TextMetrics {
            id: referenceMetrics
            font.family: launcherGlyph.font.family
            font.weight: launcherGlyph.font.weight
            font.pixelSize: 100
            text: launcherGlyph.text
          }

          // The glyph's outline at its size, and where its baseline sits in
          // the text, to place the outline exactly.
          TextMetrics {
            id: launcherMetrics
            font: launcherGlyph.font
            text: launcherGlyph.text
          }

          FontMetrics {
            id: launcherFont
            font: launcherGlyph.font
          }

          // Its outline centered in the button both ways: it has no window
          // dots to leave room for, as an application's icon does.
          ThemedText {
            id: launcherGlyph
            readonly property rect ink: launcherMetrics.tightBoundingRect
            readonly property real largest: Math.max(referenceMetrics.tightBoundingRect.width, referenceMetrics.tightBoundingRect.height)

            x: (launcherCell.width - launcherGlyph.ink.width) / 2 - launcherGlyph.ink.x
            y: (launcherCell.height - launcherGlyph.ink.height) / 2 - launcherFont.ascent - launcherGlyph.ink.y
            font.pixelSize: launcherGlyph.largest > 0 ? root.iconSize * root.glyphScale * 100 / launcherGlyph.largest : root.iconSize * 0.7
            text: "󰀻"
          }
        }

        Repeater {
          model: root.apps

          DockCell {
            id: cell
            required property var modelData
            required property int index
            // A web app's favicon, else (or while it has none) its
            // application's icon.
            readonly property string iconSource: (cell.modelData.webApp ? WebApps.iconOf(cell.modelData.webApp) : "") || root.iconOf(cell.modelData.appId, cell.modelData.entry)
            readonly property bool focused: cell.modelData.windows.some(window => window.activated)
            // Its icon's scale: Settings.dockHoverZoom while hovered (not
            // while an icon is dragged, nor while a menu opens or is open,
            // so the menu joins the dock at its resting size), growing away
            // from the edge. The cell grows along the dock with it
            // (`grown`), so the icons keep their spacing and the dock
            // lengthens.
            property real iconScale: cell.hovered && root.dragIndex < 0 && !root.menuOpening && !menu.shown ? root.zoom : 1
            readonly property int iconOrigin: ({ top: Item.Top, bottom: Item.Bottom, left: Item.Left, right: Item.Right })[root.edge]
            readonly property real grown: root.iconSize * (cell.iconScale - 1)
            // The first application after the app grid button, and the
            // first after the pinned ones, start with a line dividing them
            // (`lead` along the dock, before its own room): a spacing on
            // each side of it.
            readonly property real lead: (cell.index === 0 && root.launcherShown) || (cell.index > 0 && cell.index === Settings.dockPinned.length) ? root.spacing + root.dividerWidth : 0

            Behavior on iconScale {
              NumberAnimation { duration: Theme.animationDuration; easing.type: Easing.OutCubic }
            }
            // Where its icon sits: leaving room for its window dots, or
            // centered without any.
            readonly property real iconX: (cell.modelData.windows.length > 0 ? root.iconX : root.centeredX) + (root.vertical ? 0 : cell.lead + cell.grown / 2)
            readonly property real iconY: (cell.modelData.windows.length > 0 ? root.iconY : root.centeredY) + (root.vertical ? cell.lead + cell.grown / 2 : 0)
            // Whether it is the one dragged, and how far it is moved along
            // the dock: with the pointer, or aside for the dragged one.
            readonly property bool dragged: root.dragIndex === cell.index
            readonly property real offset: cell.dragged ? root.dragOffset : root.shiftOf(cell.index)

            width: root.cellWidth + (root.vertical ? 0 : cell.lead + cell.grown)
            height: root.cellHeight + (root.vertical ? cell.lead + cell.grown : 0)
            // The dragged or enlarged icon above the others.
            z: cell.dragged || cell.iconScale > 1 ? 1 : 0
            draggable: true
            onClicked: root.activate(cell.modelData)
            onMiddleClicked: root.launchNew(cell.modelData)
            onDragMoved: (dx, dy) => {
              root.dragIndex = cell.index
              root.dragOffset = root.vertical ? dy : dx
            }
            onDropped: root.drop()
            onRightClicked: root.openMenu(cell.modelData, cell)

            transform: Translate {
              id: cellShift
              x: root.vertical ? 0 : cell.offset
              y: root.vertical ? cell.offset : 0

              // The others slide aside; the dragged one keeps up with the
              // pointer.
              Behavior on x {
                enabled: !cell.dragged
                NumberAnimation { duration: Theme.animationDuration; easing.type: Easing.OutCubic }
              }
              Behavior on y {
                enabled: !cell.dragged
                NumberAnimation { duration: Theme.animationDuration; easing.type: Easing.OutCubic }
              }
            }

            // The line dividing it from the app grid button or the pinned
            // applications:
            // `cellPad` into the cell, so a spacing from the previous icon,
            // and as far from its own (lead), across the dock at the icons'
            // middle.
            Rectangle {
              id: divider
              visible: cell.lead > 0
              x: root.vertical ? root.iconX + (root.iconSize - root.dividerLength) / 2 : root.cellPad
              y: !root.vertical ? root.iconY + (root.iconSize - root.dividerLength) / 2 : root.cellPad
              width: root.vertical ? root.dividerLength : root.dividerWidth
              height: root.vertical ? root.dividerWidth : root.dividerLength
              color: Theme.outlineColor

              // It stays put while its cell is dragged or slides aside for
              // the dragged one (undoing the cell's own move, as it goes),
              // but the line after the pinned applications moves along with
              // them as they make room for one more (dividerShift).
              readonly property real shift: cell.index > 0 && cell.index === Settings.dockPinned.length ? root.dividerShift : 0
              transform: Translate {
                x: -cellShift.x + (root.vertical ? 0 : divider.shift)
                y: -cellShift.y + (root.vertical ? divider.shift : 0)
              }
            }

            // Behind the hovered icon (Settings.dockHoverHighlight), as
            // large as the icon with its zoom, padded by 4 px across the
            // dock and filling the cell along it. A rounded rectangle at
            // any radius: its corners follow the radius setting
            // (Theme.radius, from none to 30 % of its size at the most),
            // rather than turning it into a circle as radiusFor() would.
            Rectangle {
              readonly property bool shown: Settings.dockHoverHighlight && cell.hovered && root.dragIndex < 0
              x: root.vertical ? cell.iconX - (root.edge === "right" ? cell.grown : 0) - 4 : cell.lead
              y: root.vertical ? cell.lead : cell.iconY - (root.edge === "bottom" ? cell.grown : 0) - 4
              width: root.vertical ? root.iconSize + cell.grown + 8 : cell.width - cell.lead
              height: root.vertical ? cell.height - cell.lead : root.iconSize + cell.grown + 8
              radius: Math.min(width, height) * 0.3 * Theme.radius / Settings.limits.radius[1]
              color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.18)
              opacity: shown ? 1 : 0

              Behavior on opacity {
                NumberAnimation { duration: Theme.animationDuration; easing.type: Easing.OutCubic }
              }
            }

            IconImage {
              id: icon
              visible: cell.iconSource !== "" && icon.status !== Image.Error
              x: cell.iconX
              y: cell.iconY
              implicitSize: root.iconSize
              source: cell.iconSource
              scale: cell.iconScale
              transformOrigin: cell.iconOrigin
            }

            // The generic glyph, where there's no icon to show (as in the
            // launcher).
            ThemedText {
              visible: !icon.visible
              x: cell.iconX + (root.iconSize - width) / 2
              y: cell.iconY + (root.iconSize - height) / 2
              font.pixelSize: root.iconSize * 0.7
              text: "󰀻"
              scale: cell.iconScale
              transformOrigin: cell.iconOrigin
            }

            // A dot per window (three at most), on the screen edge's side, in
            // the accent color while one of them has the focus.
            Grid {
              x: !root.vertical ? cell.lead + (parent.width - cell.lead - width) / 2 : root.edge === "left" ? 2 : parent.width - width - 2
              y: root.vertical ? cell.lead + (parent.height - cell.lead - height) / 2 : root.edge === "top" ? 2 : parent.height - height - 2
              rows: root.vertical ? -1 : 1
              columns: root.vertical ? 1 : -1
              spacing: 3

              Repeater {
                model: Math.min(cell.modelData.windows.length, 3)

                Rectangle {
                  width: 4
                  height: 4
                  radius: 2
                  color: cell.focused ? Theme.accentColor : Theme.textColor
                }
              }
            }
          }
        }
      }
    }
  }

  // Opens application `app`'s menu by its icon `cell`: pinning it to the
  // dock, or taking it off, and closing its windows (none for one that can't
  // be pinned, with nothing to start it by (see pinIdOf), and has no window). The window first makes room for it and
  // the icons shrink back from their zoom (see iconScale), then the menu
  // opens by the icon at its resting place (showMenu).
  function openMenu(app, cell) {
    // A right click on the icon whose menu is open (or opening) closes it.
    if (menu.armed && menu.cell === cell) {
      root.closeMenu()
      return
    }
    const pinned = Settings.dockPinned.includes(app.key)
    if (!pinned && root.pinIdOf(app) === "" && app.windows.length === 0 && !root.canLaunch(app)) return
    // (Another icon's menu, open, closes first.)
    menu.shown = false
    menu.app = app
    menu.pinned = pinned
    menu.cell = cell
    menu.armed = true
    hideTimer.stop()
    root.menuOpening = true
    menuDelay.interval = cell.iconScale > 1 ? Theme.animationDuration : 50
    menuDelay.restart()
  }

  // Whether a menu waits for the icons to shrink back before it opens.
  property bool menuOpening: false

  // The wait before the menu opens: the zoom's animation, if the icon is
  // zoomed, or a moment for the window to take the menu's room.
  Timer {
    id: menuDelay
    onTriggered: root.showMenu(menu.cell)
  }

  // Opens the menu, set up by openMenu, by its icon `cell`.
  function showMenu(cell) {
    root.menuOpening = false
    if (!cell) {
      root.closeMenu()
      return
    }
    // Where the icon's middle is along the dock, and the dock's length,
    // thickness and corner radius, for the menu to join it (see the menu's
    // joins).
    const at = cell.mapToItem(pill, 0, 0)
    menu.center = root.vertical ? at.y + cell.height / 2 : at.x + cell.width / 2
    menu.dockLength = root.vertical ? pill.height : pill.width
    menu.dockThickness = root.vertical ? pill.width : pill.height
    menu.dockRadius = pill.radius
    menu.shown = true
  }

  // Closes the menu. The window changing under the pointer (the catcher
  // going away) can make the hover handlers say the pointer left, so they aren't heeded for a moment
  // (menuSettle): the caller says instead whether the pointer is away from
  // the dock (`pointerAway`: a click outside, or on an entry of the menu
  // going away), which hides it after the delay while auto-hiding, or on it
  // (a click on an icon), which keeps it shown.
  function closeMenu(pointerAway) {
    menuDelay.stop()
    root.menuOpening = false
    menu.shown = false
    menu.armed = false
    menuSettle.restart()
    if (pointerAway && root.autoHide && !root.panelOpen) hideTimer.restart()
    else hideTimer.stop()
  }

  // The moment after the menu closes when the hover handlers aren't heeded
  // (see closeMenu).
  Timer {
    id: menuSettle
    interval: 300
  }

  // An application's menu, by its icon on the dock's side away from the
  // screen edge (see openMenu), as far from the dock as the bar's menus
  // are from the bar (Theme.panelOffset: the panel gap, or with none, flush
  // over the border). Drawn in the dock's own window rather than as a popup
  // of it, so the compositor blurs dock and menu together, once, as the
  // bar does its menus: a popup was blurred on its own, and its fill didn't
  // look like the dock's. A click on an entry, or anywhere else, closes it.
  Item {
    id: menu
    parent: content

    // The application it's for, its icon, and whether it is pinned.
    property var app: null
    property Item cell: null
    property bool pinned: false
    // Whether a menu is opening or open, from the right click until it
    // closes.
    property bool armed: false

    // Whether it is open; it stays visible while it slides back in.
    property bool shown: false
    // How far out it is, from 0 (in) to 1 (all out), easing toward `shown`
    // as the bar's menus do (Theme.animationDuration: snapping, with
    // animations off): it slides out from under the dock and fades in, and
    // back as it closes.
    property real progress: menu.shown ? 1 : 0

    Behavior on progress {
      NumberAnimation { duration: Theme.animationDuration; easing.type: Easing.OutCubic }
    }

    visible: menu.shown || menu.progress > 0
    opacity: menu.progress
    // Whole pixels, as its place (see bodyStart): at a fraction of a pixel,
    // its side and the curve against it each half covered the same pixel
    // column, which showed as a thin gap between them.
    width: Math.ceil(entries.implicitWidth + 12)
    height: Math.ceil(entries.implicitHeight + 12)

    // The pointer on the menu keeps the dock shown (see hovered).
    HoverHandler {
      id: menuHover
      onHoveredChanged: root.hoverChanged()
    }

    // How far it stands from the dock, and the room it takes past the
    // pill across the dock (outerRoom).
    readonly property real offset: Theme.panelOffset()
    readonly property real need: (root.vertical ? menu.width : menu.height) + Math.max(menu.offset, 0)
    // The window grows to fit it as it opens, and as its size settles: its
    // entries' column only gets its new height a moment after the menu's
    // application changes, so taken at the right click, the room was the
    // last menu's (or none, the first time), and a taller menu was cut off
    // at the top, only its last entries showing.
    onNeedChanged: menu.makeRoom()
    onArmedChanged: menu.makeRoom()
    function makeRoom() {
      if (menu.armed) root.menuRoom = Math.max(root.menuRoom, Math.ceil(menu.need))
    }
    // The pill's place in the window.
    readonly property real pillX: zone.x + pill.x
    readonly property real pillY: zone.y + pill.y
    // The window's length along the dock, and where the pill starts on it.
    readonly property real span: root.vertical ? content.height : content.width
    readonly property real pillAlong: root.vertical ? menu.pillY : menu.pillX
    readonly property real length: root.vertical ? menu.height : menu.width

    x: root.vertical
      ? (root.edge === "left" ? menu.pillX + pill.width + menu.offset : menu.pillX - menu.offset - menu.width)
      : menu.pillAlong + menu.bodyStart
    y: !root.vertical
      ? (root.edge === "top" ? menu.pillY + pill.height + menu.offset : menu.pillY - menu.offset - menu.height)
      : menu.pillAlong + menu.bodyStart

    // The icon's middle along the dock, in the dock's coordinates, and the
    // dock's length, thickness and corner radius (see showMenu).
    property real center: 0
    property real dockLength: 0
    property real dockThickness: 0
    property real dockRadius: 0
    // Where the menu starts and ends along the dock, in the same
    // coordinates: centered on the icon, kept inside the window, on a whole
    // pixel of the window.
    readonly property real bodyStart: Math.round(menu.pillAlong + Math.max(-menu.pillAlong, Math.min(menu.center - menu.length / 2, menu.span - menu.pillAlong - menu.length))) - menu.pillAlong
    readonly property real bodyEnd: menu.bodyStart + menu.length
    // Room on either side of the menu, along the dock, for its curved joins
    // (none without them).
    readonly property real room: joins.active ? joins.size : 0
    // Flush with the dock (no gap set), it flows out of the dock as the
    // bar's menus do out of the bar. Where it (or its curve beside it)
    // reaches into one of the dock's rounded ends, the dock squares that
    // corner off (dockCornerSquared), so its side is straight all along.
    readonly property bool flush: Theme.panelGap <= 0
    readonly property bool overStart: menu.visible && menu.flush && menu.bodyStart - menu.room < menu.dockRadius - 0.5
    readonly property bool overEnd: menu.visible && menu.flush && menu.bodyEnd + menu.room > menu.dockLength - menu.dockRadius + 0.5
    // Where the dock's straight side then starts and ends.
    readonly property real straightStart: menu.overStart ? 0 : menu.dockRadius
    readonly property real straightEnd: menu.overEnd ? menu.dockLength : menu.dockLength - menu.dockRadius
    // Its corners against the dock are squared off on each side that stands
    // on the dock (not past its ends).
    readonly property bool startOnDock: menu.flush && menu.bodyStart >= menu.straightStart - 0.5
    readonly property bool endOnDock: menu.flush && menu.bodyEnd <= menu.straightEnd + 0.5
    // Past one of the dock's ends, a curve instead runs from the menu's
    // side facing the dock into the dock's end (Theme.curvedJoins): as
    // large as the curve radius, but kept off the dock's far corner and off
    // the menu's own rounded corner past the end (0 or less: none).
    function endJoinSize(overhang) {
      if (!Theme.curvedJoins || !menu.flush || overhang <= 0.5) return 0
      return Math.min(Theme.joinRadius, menu.dockThickness - menu.dockRadius, overhang - menuBackground.radius)
    }
    readonly property real startEndJoin: menu.endJoinSize(-menu.bodyStart)
    readonly property real endEndJoin: menu.endJoinSize(menu.bodyEnd - menu.dockLength)
    // The dock's corners on the menu's side, at its start and its end.
    readonly property string dockStartCorner: root.vertical ? "top" + (root.edge === "left" ? "Right" : "Left") : (root.edge === "bottom" ? "top" : "bottom") + "Left"
    readonly property string dockEndCorner: root.vertical ? "bottom" + (root.edge === "left" ? "Right" : "Left") : (root.edge === "bottom" ? "top" : "bottom") + "Right"

    // Whether the dock's `corner` ("topLeft"...) is squared off (see flush).
    function dockCornerSquared(corner) {
      return (corner === menu.dockStartCorner && menu.overStart) || (corner === menu.dockEndCorner && menu.overEnd)
    }
    // The corners against the dock, at its start (left, or top on a side
    // edge) and at its end.
    readonly property string startCorner: root.vertical ? "top" + (root.edge === "left" ? "Left" : "Right") : root.edge + "Left"
    readonly property string endCorner: root.vertical ? "bottom" + (root.edge === "left" ? "Left" : "Right") : root.edge + "Right"

    // Whether the menu's `corner` ("topLeft"...) is squared off (see flush).
    function cornerSquared(corner) {
      return (corner === menu.startCorner && menu.startOnDock) || (corner === menu.endCorner && menu.endOnDock)
    }

    // While it's open, an invisible surface over the whole screen but the
    // menu and the dock takes any click outside them, closes the menu and
    // swallows the click (a click on the dock does what it always does, the
    // menu closing as an application is activated or another menu opens), as the bar's click catcher does. Not a
    // HyprlandFocusGrab: one counted clicks on the menu itself as outside
    // it. Its own namespace keeps it out of the blur rule (see
    // services/Blur.qml).
    PanelWindow {
      id: menuCatcher

      // The dock window's own on-screen origin (see its anchors and
      // margins), or where it's drawn in the bar's slot (see hostSlot), to
      // place the menu's hole.
      readonly property real originX: root.hosted ? content.x : root.edge === "right" ? root.screen.width - root.margins.right - root.width : root.margins.left
      readonly property real originY: root.hosted ? content.y : root.edge === "bottom" ? root.screen.height - root.margins.bottom - root.height : root.margins.top

      // Hidden for a moment as its hole changes (see remap).
      property bool remapping: false

      visible: menu.shown && !menuCatcher.remapping
      screen: root.screen
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "quickshell:backdrop"
      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }
      color: "transparent"
      focusable: false
      exclusionMode: ExclusionMode.Ignore

      // Hyprland applies this surface's input region only as it's shown
      // (see Bar.qml's clickCatcher): hiding and showing it again as the
      // hole moves or changes size makes the new one count.
      function remap() {
        if (!menu.shown || menuCatcher.remapping) return
        menuCatcher.remapping = true
        catcherRemap.restart()
      }

      Timer {
        id: catcherRemap
        interval: 1
        onTriggered: menuCatcher.remapping = false
      }

      mask: Region {
        item: catcherArea

        Region {
          intersection: Intersection.Subtract
          item: menuHole
        }

        Region {
          intersection: Intersection.Subtract
          item: dockHole
        }
      }

      // Where the dock's strip is on the screen, so the pointer on it still
      // reaches the dock (its hover keeps the dock shown, see hoverChanged).
      Item {
        id: dockHole
        x: menuCatcher.originX + zone.x
        y: menuCatcher.originY + zone.y
        width: zone.width
        height: zone.height

        onXChanged: menuCatcher.remap()
        onYChanged: menuCatcher.remap()
        onWidthChanged: menuCatcher.remap()
        onHeightChanged: menuCatcher.remap()
      }

      // Where the menu is on the screen, a hole in the mask above.
      Item {
        id: menuHole
        x: menuCatcher.originX + menu.x
        y: menuCatcher.originY + menu.y
        width: menu.width
        height: menu.height

        onXChanged: menuCatcher.remap()
        onYChanged: menuCatcher.remap()
        onWidthChanged: menuCatcher.remap()
        onHeightChanged: menuCatcher.remap()
      }

      MouseArea {
        id: catcherArea
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.closeMenu(true)
      }
    }

    // Its fill and entries, clipped at its own edges while it slides out
    // from under the dock or back (the curves beside it only fade).
    Item {
      anchors.fill: parent
      clip: menu.progress < 1

      Item {
        anchors.fill: parent
        transform: Translate {
          readonly property real hidden: 1 - menu.progress
          x: root.edge === "left" ? -hidden * menu.width : root.edge === "right" ? hidden * menu.width : 0
          y: root.edge === "top" ? -hidden * menu.height : root.edge === "bottom" ? hidden * menu.height : 0
        }

        Rectangle {
          id: menuBackground
          anchors.fill: parent
          radius: Theme.radiusFor(Math.min(width, height))
          topLeftRadius: menu.cornerSquared("topLeft") ? 0 : radius
          topRightRadius: menu.cornerSquared("topRight") ? 0 : radius
          bottomLeftRadius: menu.cornerSquared("bottomLeft") ? 0 : radius
          bottomRightRadius: menu.cornerSquared("bottomRight") ? 0 : radius
          color: Theme.fade(Theme.pillColor, Theme.widgetOpacity)
          border.color: Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity)
          border.width: Theme.borderWidth
        }

        Column {
          id: entries
          x: 6
          y: 6

          // The application's name (its web app's, its desktop entry's, or else
          // its app id), as the bar's menus are titled.
          PopupTitle {
            inMenu: true
            text: menu.app ? (menu.app.webApp?.name || menu.app.entry?.name || menu.app.appId) : ""
          }

          // Its open windows (those the dock counts), by title, the focused
          // one marked: a click switches to it. Only with two or more (a
          // single one is what a click on the icon goes to).
          Repeater {
            model: (menu.app?.windows.length ?? 0) > 1 ? menu.app.windows : []

            PowerMenuOption {
              required property var modelData
              readonly property string title: modelData.title || menu.app.appId
              label: title.length > 48 ? title.slice(0, 47) + "…" : title
              active: modelData.activated
              onClicked: {
                const window = modelData
                root.closeMenu(true)
                root.focusWindow(window)
              }
            }
          }

          MenuSeparator {
            visible: (menu.app?.windows.length ?? 0) > 1
          }

          // Opens a new window of the application, as a middle click does.
          PowerMenuOption {
            visible: menu.app !== null && root.canLaunch(menu.app)
            label: I18n.tr("dock.newWindow")
            onClicked: {
              const app = menu.app
              root.closeMenu(true)
              root.launchNew(app)
            }
          }

          PowerMenuOption {
            visible: !menu.pinned && menu.app !== null && root.pinIdOf(menu.app) !== ""
            label: I18n.tr("dock.pin")
            onClicked: {
              root.closeMenu(true)
              Settings.pinDockApp(root.pinIdOf(menu.app))
            }
          }

          PowerMenuOption {
            visible: menu.pinned
            label: I18n.tr("dock.unpin")
            onClicked: {
              root.closeMenu(true)
              Settings.unpinDockApp(menu.app.key)
            }
          }

          // Closes the application's windows this dock counts (on its monitor
          // only, with Settings.dockApps "monitor"), while it has any.
          PowerMenuOption {
            visible: menu.app !== null && menu.app.windows.length > 0
            label: I18n.tr("dock.close")
            onClicked: {
              const windows = menu.app.windows
              root.closeMenu(true)
              root.closeWindows(windows)
            }
          }
        }
      }
    }

    // Curves it out of the dock (Theme.curvedJoins, flush with it), as
    // the bar's menus curve out of the bar: on either side of it, along
    // the dock's outer side, each only where there is straight dock side
    // under it.
    BarFillets {
      id: joins
      color: menuBackground.color
      borderColor: menuBackground.border.color
      vertical: root.vertical
      barAtTop: root.edge === "top"
      barAtLeft: root.edge === "left"
      active: Theme.curvedJoins && menu.flush && size > 0
      // Growing in as the menu arrives, and going first as it leaves
      // (see Theme.joinGrow).
      progress: menu.progress
      // (The dock's edge, which it slides from.)
      facingSlide: true
      showStart: menu.startOnDock && menu.bodyStart - size >= menu.straightStart - 0.5
      showEnd: menu.endOnDock && menu.bodyEnd + size <= menu.straightEnd + 0.5
    }

    // Past the dock's start or end: from the menu's side facing the dock
    // into the dock's end, under (or beside) the menu, just past the dock
    // (see endJoinSize).
    Fillet {
      size: menu.startEndJoin * Theme.joinGrow(menu.progress)
      visible: size >= 1
      x: root.vertical ? (root.edge === "left" ? -size : menu.width) : -menu.bodyStart - size
      y: root.vertical ? -menu.bodyStart - size : (root.edge === "bottom" ? menu.height : -size)
      color: menuBackground.color
      borderColor: menuBackground.border.color
      mirrorX: root.vertical && root.edge === "right"
      mirrorY: root.vertical || root.edge === "top"
    }

    Fillet {
      size: menu.endEndJoin * Theme.joinGrow(menu.progress)
      visible: size >= 1
      x: root.vertical ? (root.edge === "left" ? -size : menu.width) : menu.dockLength - menu.bodyStart
      y: root.vertical ? menu.dockLength - menu.bodyStart : (root.edge === "bottom" ? menu.height : -size)
      color: menuBackground.color
      borderColor: menuBackground.border.color
      mirrorX: root.vertical ? root.edge === "right" : true
      mirrorY: !root.vertical && root.edge === "top"
    }
  }
}
