import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.modules.Frame
import qs.services

// The bar, replicated across every connected screen: along the top or bottom
// edge, or standing against the left or right one (Theme.barPosition), its
// widgets then stacked in a column.
Scope {
  Variants {
    // The screens that have a bar: all, or only the main one (Settings.barAllMonitors).
    model: Settings.screens.filter(screen => Settings.barShownOn(screen.name))

    PanelWindow {
      id: root
      property var modelData
      screen: modelData

      readonly property bool atTop: Theme.barPosition === "top"
      // Whether it stands against a side of the screen, and which.
      readonly property bool vertical: Theme.barVertical
      readonly property bool atLeft: Theme.barPosition === "left"
      readonly property bool autoHide: Theme.barAutoHide
      // Whether the window spans the screen edge to edge, its margins then
      // padding on barArea instead (see margins below): while auto-hiding,
      // and while the screen frame is on, which it draws (see `frameShape`)
      // along with the panels against it.
      readonly property bool spansScreen: root.autoHide || Theme.frameSize > 0
      // Whether the bar is actually drawn right now: always, unless
      // auto-hide is on and the pointer has been away from it for a bit
      // (postponed while one of its own popups is open, so that doesn't
      // get left floating with nothing under it).
      property bool revealed: !root.autoHide
      readonly property bool anyPopupOpen: leftZone.popupOpen || centerZone.popupOpen || rightZone.popupOpen || root.hosting || popupLayer.extent > 0
      // Whether a panel attached to the bar is open on this screen, drawn
      // in panelSlot below.
      readonly property bool hosting: panelSlot.frame !== null
      // The bar's own strip: its height (its width, on a side bar), plus the
      // near margin while the window spans the screen (see margins below).
      readonly property real barBlock: Theme.barHeight + (root.spansScreen ? root.nearMargin : 0)
      // The margin on the near side (between the true screen edge and the
      // bar itself): the one a hovering pointer has to cross to reach it.
      readonly property int nearMargin: ({ top: Theme.barMarginTop, bottom: Theme.barMarginBottom, left: Theme.barMarginLeft, right: Theme.barMarginRight })[Theme.barPosition]
      // The margin on the far side, between the bar and the windows.
      readonly property int farMargin: ({ top: Theme.barMarginBottom, bottom: Theme.barMarginTop, left: Theme.barMarginRight, right: Theme.barMarginLeft })[Theme.barPosition]
      // How long showing/tucking the bar away takes, in ms: the shell's
      // animation duration, or 0 (snaps instead) with animations turned off.
      readonly property int revealDuration: Theme.animationDuration
      // Whether the bar's own space is reserved right now (see
      // exclusiveZone): true the instant it's revealed, so windows make
      // room for it right as it starts appearing, but only false once its
      // hide animation has actually finished, so they don't reclaim that
      // room while it's still visibly there sliding away.
      property bool spaceReserved: !root.autoHide
      // Settings load a moment after this window's first frame (even with
      // the settings file read synchronously), so any setting saved
      // different from its compile-time default briefly reads that default
      // first: exclusiveZone can end up flipping through a wrong value and
      // straight back to the right one within that same startup instant,
      // which Hyprland doesn't seem to pick up reliably (unlike the same
      // kind of flip happening later, e.g. from hovering the bar away right
      // after it's revealed, which works fine). Holding exclusiveZone at 0
      // until settings have had a moment to settle avoids ever sending that
      // spurious first value in the first place.
      property bool settled: false

      Timer {
        interval: 200
        running: true
        onTriggered: root.settled = true
      }

      onRevealedChanged: {
        if (root.revealed) {
          unreserveTimer.stop()
          root.spaceReserved = true
        } else {
          unreserveTimer.restart()
        }
      }

      Timer {
        id: unreserveTimer
        interval: root.revealDuration
        onTriggered: root.spaceReserved = false
      }
      // Hyprland pads a *stable* reserved layer area with its own gaps_out,
      // but not one that toggles as fast as auto-hide's does (0 while
      // tucked away, the full amount the instant it's revealed) - added
      // into the room reserved below ourselves for that case (see
      // exclusiveZone), so windows end up exactly as far from the bar
      // either way. Kept by services/HyprlandWindows.qml: read from Hyprland,
      // or the shell's own while it syncs the windows' look.
      readonly property real hyprGapsOut: HyprlandWindows.gapsOut[({ top: 2, bottom: 0, left: 1, right: 3 })[Theme.barPosition]]

      onAutoHideChanged: {
        root.revealed = !root.autoHide || stayOpenHover.hovered
        unreserveTimer.stop()
        root.spaceReserved = root.revealed
      }
      onAnyPopupOpenChanged: if (!root.anyPopupOpen && !stayOpenHover.hovered && root.autoHide) hideTimer.restart()
      // A panel opened by IPC while the bar is tucked away brings it back.
      onHostingChanged: {
        if (root.hosting) {
          // (Not one only drawn here, against the screen frame.)
          if (!panelSlot.floating) {
            hideTimer.stop()
            root.revealed = true
          }
          // A panel opening closes any menu still open.
          popupLayer.dismissed()
        }
      }

      // Whether a panel or a menu is open (not just a tooltip): anything
      // else done meanwhile closes it (see dismissAll).
      readonly property bool anyOpen: root.hosting || popupLayer.grabbing

      // Where its attached panel and its menus show on the screen, for the
      // workspace cube to draw them on its faces (see Panels.areaSources).
      QtObject {
        id: areaSource
        readonly property string screenName: root.screen?.name ?? ""
        readonly property var areas: {
          const areas = []
          if (root.hosting && panelSlot.frame) {
            areas.push({ x: clickCatcher.originX + panelSlot.x, y: clickCatcher.originY + panelSlot.y, width: panelSlot.width, height: panelSlot.height,
              radii: panelSlot.frame.cornerRadii ?? [0, 0, 0, 0] })
          }
          if (popupLayer.grabbing) {
            for (const item of popupLayer.shown) {
              const radius = Theme.radiusFor(Math.min(item.width, item.height))
              areas.push({ x: clickCatcher.originX + popupLayer.x + item.x, y: clickCatcher.originY + popupLayer.y + item.y,
                width: item.width, height: item.height, radii: item.cornerRadii ?? [radius, radius, radius, radius] })
            }
          }
          return areas
        }
        Component.onCompleted: Panels.registerAreas(areaSource)
        Component.onDestruction: Panels.unregisterAreas(areaSource)
      }

      // Closes the open panel and menus.
      function dismissAll() {
        panelSlot.dismissed()
        popupLayer.dismissed()
      }

      // Switching workspace (by a shortcut, say) closes them too.
      Connections {
        target: Hyprland

        function onRawEvent(event) {
          // (Not while a monitor is turned off or on: its workspace moves to
          // another monitor, which isn't the user switching; nor from a panel
          // that keeps the others open, like the workspace cube.)
          if (root.anyOpen && event.name === "workspace" && !MonitorLayout.changing && !root.keptPaused) root.dismissAll()
        }
      }

      anchors {
        top: atTop || vertical
        bottom: !atTop
        left: atLeft || !vertical
        right: !atLeft
      }

      // While auto-hiding, the window itself spans edge to edge instead of
      // sitting inset by the margins, so hovering into what would otherwise
      // be that gap still counts as reaching for the bar (and the edge the
      // pointer flicks to is actually inside the window, not short of it).
      // So it does while the screen frame is on, to draw it edge to edge.
      // The margins become padding on barArea instead, below. Otherwise the
      // window carries them itself, same as always: all but the far one,
      // between the bar and the windows (see exclusiveZone).
      // Held at 0 until settings have settled (see `settled`): a margin the
      // window gets while the saved settings are still arriving can be lost,
      // leaving the default margins on the screen for the whole session.
      margins.top: !root.settled || root.spansScreen || Theme.barPosition === "bottom" ? 0 : Theme.barMarginTop
      margins.bottom: !root.settled || root.spansScreen || atTop ? 0 : Theme.barMarginBottom
      margins.left: !root.settled || root.spansScreen || Theme.barPosition === "right" ? 0 : Theme.barMarginLeft
      margins.right: !root.settled || root.spansScreen || atLeft ? 0 : Theme.barMarginRight

      // Grows (away from the edge: down or up, or sideways for a side bar)
      // to also hold an open attached panel or
      // popup; the room reserved for the bar (exclusiveZone below) stays the
      // same. It never shrinks back, though, only grows to the most it has
      // needed so far (grownBy): Hyprland shows a layer surface's shrink a
      // frame late, and the bar visibly blinked each time a panel or menu
      // closed. What's left past the bar is transparent and masked out from
      // input, so it only costs Hyprland blurring behind it when what's
      // under it changes.
      implicitHeight: vertical ? 0 : root.barBlock + Math.max(root.grownBy, root.neededPast)
      implicitWidth: vertical ? root.barBlock + Math.max(root.grownBy, root.neededPast) : 0
      // How far past the bar the open panel and popups reach right now.
      // (A panel against the screen frame may reach across the whole screen.)
      readonly property real neededPast: Math.max(!root.hosting ? 0 : panelSlot.floating ? root.roomPast
        : (vertical ? panelSlot.width : panelSlot.height) + Theme.attachOffset(), popupLayer.extent)
      // Room for the largest panel or popup past the bar: the rest of the
      // screen across the bar's edge. The window grows to it once settled,
      // while nothing is open, so opening the first panel doesn't resize it
      // (the bar visibly jumped as Hyprland applied that resize).
      readonly property real roomPast: Math.max(0, (vertical ? root.screen.width : root.screen.height) - root.barBlock)
      property real grownBy: root.settled ? root.roomPast : 0

      // Moved to another edge, what it grew by for the old one (heights, for
      // a side bar's width, say) no longer means anything.
      Connections {
        target: Theme

        function onBarPositionChanged() {
          root.grownBy = root.settled ? root.roomPast : root.neededPast
        }
      }
      // The room the bar keeps free for itself: its height plus the margin
      // on the far side from the edge it's anchored to, so windows start
      // that much further away. Reserved the instant the bar is revealed,
      // so windows make room for it as it appears, but kept reserved until
      // its hide animation has actually finished (spaceReserved, not
      // revealed directly) so they don't reclaim that room while it's still
      // visibly sliding away - with Hyprland's own gap added in ourselves,
      // since it doesn't pad a reservation that comes and goes this fast
      // the way it pads the always-on case.
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: {
        if (!root.settled) return 0
        if (root.autoHide && !root.spaceReserved) return 0
        const zone = Theme.barHeight + root.farMargin
        // (Spanning the screen for the frame, the near margin is in the
        // window rather than outside it.)
        if (!root.autoHide) return root.spansScreen ? zone + root.nearMargin : zone
        return zone + root.hyprGapsOut
      }
      color: "transparent"

      // While tucked away, only a thin strip flush with the true screen edge
      // accepts input (so the pointer can find it again); the rest passes
      // through to whatever's below. Once revealed, the whole window does
      // (which, while auto-hiding, includes the near/left/right margins:
      // straying into them doesn't lose the bar either).
      // An open attached panel takes input too, but not the rest of the
      // (otherwise transparent) width it grows the window by.
      mask: Region {
        // (Spanning the screen for the frame only, the bar's margins are no
        // part of it: barArea alone.)
        item: (root.autoHide && !root.revealed) ? hoverStrip : root.autoHide ? fullArea : barArea

        Region {
          item: panelSlot
        }

        Region {
          item: popupMask
        }

        Region {
          item: noteMask
        }

        Region {
          item: besideMask
        }

        Region {
          item: dockZoneMask
        }

        Region {
          item: dockMenuMask
        }
      }

      // An attached panel takes the keyboard while it's open, and a click
      // anywhere outside the bar and its panel or popups closes the panel
      // and any menu (the focus grab ends).
      WlrLayershell.keyboardFocus: root.anyOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

      // clickCatcher is in the grab too: it closes them on a click outside
      // anyway, and a click Hyprland counts on it while its holes catch up
      // with a menu that grew (see clickCatcher's remap) mustn't end the
      // grab and close the menu.
      // Paused while a color picker is open over a panel (its own popup grab
      // would end this one, closing the panel): the picker closes on a
      // click outside by itself, and the grab comes back a moment after it
      // has (grabResume), once that click is over: back during it, the grab
      // took the same click as one outside and closed the panel.
      // Paused too while a panel keeping the others open (the workspace
      // cube) takes the keyboard over them, which would end it the same way,
      // until that panel's window has gone (keptResume).
      HyprlandFocusGrab {
        active: root.anyOpen && Panels.pickersOpen === 0 && !root.keptPaused && !grabResume.running
        windows: [root, clickCatcher]
        onCleared: root.dismissAll()
      }

      Timer {
        id: grabResume
        interval: 300
      }

      // Whether a panel keeping the others open (the workspace cube) is
      // showing, or its window is still animating away: the focus grab and
      // the click catcher wait meanwhile. Back while its window was still
      // there, the click catcher was under the pointer as Hyprland moved the
      // keyboard from it, so Hyprland gave it to the window focused last
      // rather than the one under the pointer, going back to that window's
      // workspace after the cube had switched to another.
      readonly property bool keptPaused: Panels.othersKept || keptResume.running

      Timer {
        id: keptResume
        interval: Theme.animationDuration + 150
      }

      Connections {
        target: Panels

        function onPickersOpenChanged() {
          if (Panels.pickersOpen === 0) grabResume.restart()
        }

        function onOthersKeptChanged() {
          if (!Panels.othersKept) keptResume.restart()
        }
      }

      // Escape closes the open menus, as it does a panel (a panel open on
      // the bar takes the keys itself). Takes the keyboard as a menu opens.
      Item {
        id: menuKeys
        readonly property bool wanted: popupLayer.grabbing && !root.hosting
        onWantedChanged: if (menuKeys.wanted) menuKeys.forceActiveFocus()
        Keys.onEscapePressed: event => {
          popupLayer.dismissed()
          event.accepted = true
        }
      }

      // While a panel or menu is open, an invisible surface over the whole
      // screen but that panel or menu (the bar included) takes any click
      // elsewhere, closes them and swallows it, as a click outside a menu
      // usually does: on another bar widget, a window or the desktop. Its
      // own namespace keeps it out of the blur rule (see services/Blur.qml).
      PanelWindow {
        id: clickCatcher

        // The bar window's own on-screen origin (see its anchors and
        // margins above), to place the panel and popups' holes.
        readonly property real originX: Theme.barPosition === "right"
          ? root.screen.width - (root.spansScreen ? 0 : Theme.barMarginRight) - root.width
          : (root.spansScreen ? 0 : Theme.barMarginLeft)
        readonly property real originY: Theme.barPosition === "bottom"
          ? root.screen.height - (root.spansScreen ? 0 : Theme.barMarginBottom) - root.height
          : (root.spansScreen ? 0 : Theme.barMarginTop)

        // Hidden for a moment as its holes change (see remap).
        property bool remapping: false

        // (Not while a panel keeping the others open covers the screen: its
        // clicks are its own; see keptPaused.)
        visible: root.anyOpen && !clickCatcher.remapping && !root.keptPaused
        screen: root.screen

        // Hyprland applies this surface's input region only as it's shown:
        // its holes kept the panel's or menu's size from when it opened, so
        // over the rows a menu grew later (its list filling in) it took the
        // pointer from the bar. Hiding and showing it again as a hole
        // changes makes the new one count.
        function remap() {
          if (!root.anyOpen || clickCatcher.remapping) return
          clickCatcher.remapping = true
          remapTimer.restart()
        }

        Timer {
          id: remapTimer
          interval: 1
          onTriggered: clickCatcher.remapping = false
        }

        Connections {
          target: popupHole

          function onWidthChanged() { clickCatcher.remap() }
          function onHeightChanged() { clickCatcher.remap() }
        }

        Connections {
          target: panelHole

          function onWidthChanged() { clickCatcher.remap() }
          function onHeightChanged() { clickCatcher.remap() }
        }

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

        mask: Region {
          item: catcherArea

          Region {
            intersection: Intersection.Subtract
            item: panelHole
          }

          Region {
            intersection: Intersection.Subtract
            item: popupHole
          }

          Region {
            intersection: Intersection.Subtract
            item: besideHole
          }
        }

        // Where the open panel and the shown popups are, the holes in the
        // mask above, as items (like the bar's popupMask). The panel's is as
        // tall as it may grow (its frame's reachHeight), not as it is: each
        // remap as the launcher's list grew or shrank under a typed search
        // took the pointer, outside the panel, off this surface for a
        // moment, and Hyprland, finding it on a window outside the grab,
        // ended the grab and so closed the launcher.
        Item {
          id: panelHole
          x: clickCatcher.originX + panelSlot.x
          y: clickCatcher.originY + panelSlot.y
          width: panelSlot.width
          height: Math.max(panelSlot.height, panelSlot.frame?.reachHeight ?? 0)
        }

        // The windows shown beside the panel (BarSlots.besidePanel), in
        // screen coordinates like this window's.
        Item {
          id: besideHole
          readonly property var rect: BarSlots.besidePanelOn(root.screen)
          x: besideHole.rect.x
          y: besideHole.rect.y
          width: besideHole.rect.width
          height: besideHole.rect.height
        }

        Connections {
          target: besideHole

          function onXChanged() { clickCatcher.remap() }
          function onYChanged() { clickCatcher.remap() }
          function onWidthChanged() { clickCatcher.remap() }
          function onHeightChanged() { clickCatcher.remap() }
        }

        Item {
          id: popupHole
          x: clickCatcher.originX + popupLayer.x + popupLayer.bounds.x
          y: clickCatcher.originY + popupLayer.y + popupLayer.bounds.y
          width: popupLayer.bounds.width
          height: popupLayer.bounds.height
        }

        MouseArea {
          id: catcherArea
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          onPressed: root.dismissAll()
        }
      }

      // The screen frame, while it's on, drawn in this window under the bar
      // and the panels and menus against it (see modules/Frame/FrameShape.qml),
      // over the whole screen: the window spans it then (see spansScreen),
      // and grows across it once settled (see grownBy). It takes no input
      // (it's out of the mask above).
      FrameShape {
        id: frameShape
        visible: Theme.frameSize > 0
        hasBar: true
        // Squared off where an open panel stands in its corners, or a window
        // shown beside it (BarSlots.besidePanel, such as the workspace cube's
        // preview) or the dock does.
        // (And the popups shown, see PopupMenu's cornersInFrame.) Each
        // squared off as that panel or popup arrives, and round again first
        // thing as it leaves, as its curved joins do (see Theme.joinGrow).
        squaredCorners: {
          const weighted = (corners, weight) => (corners ?? []).map(corner => ({ corner: corner, weight: weight }))
          let all = weighted(panelSlot.frame?.cornersInFrame, Theme.joinGrow(panelSlot.frame?.progress ?? 1))
          for (const window of BarSlots.besidePanel) {
            if (window.screen === root.screen) all = all.concat(weighted(window.cornersInFrame, 1))
          }
          for (const item of popupLayer.shown) all = all.concat(weighted(item.cornersInFrame, Theme.joinGrow(item.progress ?? 1)))
          // (And the dock, in its own window, see BarSlots.inFrameCorners.)
          return all.concat(BarSlots.inFrameCornersOn(root.screen))
        }
        x: -clickCatcher.originX
        y: -clickCatcher.originY
        width: root.screen.width
        height: root.screen.height
      }

      // Flush with the true screen edge, for the click-through mask above
      // and as a natural resting place once revealed by hovering it slowly.
      Item {
        id: hoverStrip
        readonly property real depth: 10
        x: vertical && !atLeft ? parent.width - width : 0
        y: !vertical && !atTop ? parent.height - height : 0
        width: vertical ? depth : parent.width
        height: vertical ? parent.height : depth
      }

      // Reveals the bar once the pointer reaches the true screen edge.
      // Deliberately not a HoverHandler/mask-based edge trigger: a fast
      // flick to the edge can cross a masked-in strip between two pointer
      // motion samples without ever generating an event inside it (and, on
      // this compositor, even the ones that do land often don't repaint the
      // surface in time). Polling Hyprland's own cursor position instead
      // doesn't depend on catching a transient crossing event at all.
      Timer {
        interval: 50
        running: root.autoHide && !root.revealed
        repeat: true
        onTriggered: edgeCheck.running = true
      }

      Process {
        id: edgeCheck
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
          onStreamFinished: {
            const parts = text.trim().split(",").map(s => parseInt(s.trim(), 10))
            if (parts.length !== 2 || parts.some(isNaN)) return
            const [cx, cy] = parts
            // On the bar's own monitor, both ways: a monitor next to it, past
            // the edge, is beyond that edge's coordinates too (the bar then
            // kept coming back while the pointer was anywhere on it).
            const onScreen = cx >= root.screen.x && cx < root.screen.x + root.screen.width
              && cy >= root.screen.y && cy < root.screen.y + root.screen.height
            const depth = hoverStrip.depth
            const nearEdge = onScreen && ({
              top: cy < root.screen.y + depth,
              bottom: cy >= root.screen.y + root.screen.height - depth,
              left: cx < root.screen.x + depth,
              right: cx >= root.screen.x + root.screen.width - depth
            })[Theme.barPosition]
            if (nearEdge) {
              hideTimer.stop()
              root.revealed = true
            }
          }
        }
      }

      Timer {
        id: hideTimer
        interval: Theme.barAutoHideDelay
        onTriggered: root.revealed = false
      }

      Item {
        id: fullArea
        // Placed by hand rather than anchored: switching anchors along with
        // the size, as the bar moves between edges, left the old size in place.
        x: vertical && !atLeft ? parent.width - width : 0
        y: !vertical && !atTop ? parent.height - height : 0
        width: vertical ? root.barBlock : parent.width
        height: vertical ? parent.height : root.barBlock

        // Once revealed, the pointer being anywhere in the bar or its
        // margins (not just the edge strip above) keeps it open.
        HoverHandler {
          id: stayOpenHover
          onHoveredChanged: if (!stayOpenHover.hovered && root.autoHide && !root.anyPopupOpen) hideTimer.restart()
        }

        // Where the bar itself actually sits: fullArea's own size, inset by
        // the margins that would otherwise have been the window's (only
        // while auto-hiding put them here instead; the window already
        // carries them otherwise, so no inset is needed then). Slides
        // in/out past the near edge and fades, rather than snapping, while
        // auto-hiding (always at rest, no offset, otherwise).
        Item {
          id: barArea
          // The margins it's inset by, on each side (see above), placed by
          // hand like fullArea.
          readonly property real insetLeft: root.spansScreen && Theme.barPosition !== "right" ? Theme.barMarginLeft : 0
          readonly property real insetRight: root.spansScreen && !atLeft ? Theme.barMarginRight : 0
          readonly property real insetTop: root.spansScreen && Theme.barPosition !== "bottom" ? Theme.barMarginTop : 0
          readonly property real insetBottom: root.spansScreen && !atTop ? Theme.barMarginBottom : 0
          x: vertical && !atLeft ? parent.width - width - insetRight : insetLeft
          y: !vertical && !atTop ? parent.height - height - insetBottom : insetTop
          width: vertical ? Theme.barHeight : parent.width - insetLeft - insetRight
          height: vertical ? parent.height - insetTop - insetBottom : Theme.barHeight
          opacity: root.revealed ? 1 : 0

          Behavior on opacity {
            NumberAnimation { duration: root.revealDuration; easing.type: Easing.OutCubic }
          }

          transform: Translate {
            x: root.revealed || !vertical ? 0 : (atLeft ? -barArea.width : barArea.width)
            y: root.revealed || vertical ? 0 : (atTop ? -barArea.height : barArea.height)

            Behavior on x {
              NumberAnimation { duration: root.revealDuration; easing.type: Easing.OutCubic }
            }

            Behavior on y {
              NumberAnimation { duration: root.revealDuration; easing.type: Easing.OutCubic }
            }
          }

          // The bar's own background, the same color as its widget pills,
          // shown only in the "full" barStyle (the pills' own backgrounds go
          // transparent instead, see Pill.qml). The same Theme.widgetOpacity
          // as every other surface controls it, so there's one opacity
          // setting for the whole shell instead of a separate one for the bar.
          Rectangle {
            anchors.fill: parent
            visible: Theme.barStyle === "full"
            radius: Theme.barRadiusFor(Math.min(width, height))
            // Squared off where a popup flush with an end of the bar joins
            // it, and along its inward side where the screen frame does.
            topLeftRadius: Theme.flatBarCorner("topLeft", popupLayer.atStartEnd || Theme.frameTouchesBar, popupLayer.atEndEnd || Theme.frameTouchesBar) ? 0 : radius
            topRightRadius: Theme.flatBarCorner("topRight", popupLayer.atStartEnd || Theme.frameTouchesBar, popupLayer.atEndEnd || Theme.frameTouchesBar) ? 0 : radius
            bottomLeftRadius: Theme.flatBarCorner("bottomLeft", popupLayer.atStartEnd || Theme.frameTouchesBar, popupLayer.atEndEnd || Theme.frameTouchesBar) ? 0 : radius
            bottomRightRadius: Theme.flatBarCorner("bottomRight", popupLayer.atStartEnd || Theme.frameTouchesBar, popupLayer.atEndEnd || Theme.frameTouchesBar) ? 0 : radius
            color: Theme.fade(Theme.pillColor, Theme.widgetOpacity)
            border.color: Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity)
            border.width: Theme.borderWidth

            // Its corners square off, and round again, over the last part of
            // a popup's or panel's animation (see popupLayer.atStartEnd and
            // Theme.joinTail), rather than at once.
            Behavior on topLeftRadius {
              NumberAnimation { duration: Theme.animationDuration * Theme.joinTail; easing.type: Easing.OutCubic }
            }
            Behavior on topRightRadius {
              NumberAnimation { duration: Theme.animationDuration * Theme.joinTail; easing.type: Easing.OutCubic }
            }
            Behavior on bottomLeftRadius {
              NumberAnimation { duration: Theme.animationDuration * Theme.joinTail; easing.type: Easing.OutCubic }
            }
            Behavior on bottomRightRadius {
              NumberAnimation { duration: Theme.animationDuration * Theme.joinTail; easing.type: Easing.OutCubic }
            }
          }

          // Left widgets (at the top, on a side bar). Placed by hand rather
          // than anchored: switching anchors as the bar moves between edges
          // briefly anchored both its top and its middle, which fixed its
          // height for good.
          WidgetZone {
            id: leftZone
            x: vertical ? (parent.width - width) / 2 : 0
            y: vertical ? 0 : (parent.height - height) / 2
            widgets: Settings.layout.left
            maxWidth: vertical ? 1e9 : (centerZone.visible ? centerZone.x : rightZone.visible ? rightZone.x : parent.width) - leftZone.x - Theme.widgetSpacing
            flattenStartPopupCorner: popupLayer.atStartEnd
          }

          // Middle widgets
          WidgetZone {
            id: centerZone
            anchors.centerIn: parent
            widgets: Settings.layout.center
            maxWidth: vertical ? 1e9 : parent.width - 2 * Math.max(leftZone.visible ? leftZone.width : 0, rightZone.visible ? rightZone.width : 0) - 2 * Theme.widgetSpacing
          }

          // Right widgets (at the bottom, on a side bar), placed the same way.
          WidgetZone {
            id: rightZone
            x: vertical ? (parent.width - width) / 2 : parent.width - width
            y: vertical ? parent.height - height : (parent.height - height) / 2
            widgets: Settings.layout.right
            maxWidth: vertical ? 1e9 : parent.width - (centerZone.visible ? centerZone.x + centerZone.width : leftZone.visible ? leftZone.width : 0) - Theme.widgetSpacing
            flattenEndPopupCorner: popupLayer.atEndEnd
          }
        }
      }

      // Where an attached panel's frame is drawn while it's open on this
      // screen (see config/BarSlots.qml): sized to the frame, centered on the
      // screen along the bar or flush with an end of it (following the
      // frame's barAlign, see components/ModalPanel.qml; "left" is the top
      // end of a side bar), Theme.attachOffset() away from the bar. A panel
      // opening elsewhere while the screen frame is on is drawn here too,
      // where it would stand on the screen (the frame's screenX, screenY),
      // to be blurred along with the frame it stands against.
      Item {
        id: panelSlot

        readonly property var screen: root.screen
        readonly property Item frame: panelSlot.children.length > 0 ? panelSlot.children[0] : null
        // Whether that frame is such a panel, not attached to the bar.
        readonly property bool floating: panelSlot.frame?.floating ?? false
        // Where along the bar the frame goes: "left", "center" or "right".
        readonly property string align: panelSlot.frame?.barAlign ?? "center"
        // The frame's length along the bar, and where it starts along it.
        readonly property real length: vertical ? panelSlot.height : panelSlot.width
        // (Where the frame says it stands on the screen, which keeps it off
        // the screen frame's bands, see components/ModalPanel.qml.)
        readonly property real along: Math.round((panelSlot.frame?.alongOnScreen ?? 0) - (vertical ? clickCatcher.originY : clickCatcher.originX))

        // A click outside the bar and panel: the panel should close.
        signal dismissed()

        // On whole pixels: at a fraction the frame's sides and the curved
        // joins beside them (components/BarFillets.qml) are both drawn half
        // transparent along their seam, which then shows as a thin line.
        x: panelSlot.floating ? Math.round(panelSlot.frame.screenX - clickCatcher.originX)
          : !vertical ? panelSlot.along
          : atLeft ? root.barBlock + Theme.attachOffset() : root.width - root.barBlock - Theme.attachOffset() - panelSlot.width
        y: panelSlot.floating ? Math.round(panelSlot.frame.screenY - clickCatcher.originY)
          : vertical ? panelSlot.along
          : atTop ? root.barBlock + Theme.attachOffset() : 0
        width: panelSlot.frame ? panelSlot.frame.width : 0
        height: panelSlot.frame ? panelSlot.frame.height : 0

        Component.onCompleted: BarSlots.register(panelSlot)
        Component.onDestruction: BarSlots.unregister(panelSlot)
      }

      // Where the notification pop-ups are drawn while the screen frame is on
      // (see config/BarSlots.qml and NotificationPopups.qml): at the screen's
      // top left corner, the pop-ups placing themselves on the screen from it.
      Item {
        id: noteSlot

        readonly property var screen: root.screen
        readonly property Item stack: noteSlot.children.length > 0 ? noteSlot.children[0] : null

        x: -clickCatcher.originX
        y: -clickCatcher.originY

        Component.onCompleted: BarSlots.registerNoteSlot(noteSlot)
        Component.onDestruction: BarSlots.unregisterNoteSlot(noteSlot)
      }

      // Where a window shown beside the open panel (the workspace cube's
      // preview beside the settings) draws its content, while this window
      // spans the screen (see config/BarSlots.qml): at the screen's top left
      // corner, the content placing itself on the screen from it.
      Item {
        id: besideSlot

        readonly property var screen: root.screen
        readonly property bool usable: root.spansScreen
        readonly property Item content: besideSlot.children.length > 0 ? besideSlot.children[0] : null

        x: -clickCatcher.originX
        y: -clickCatcher.originY

        Component.onCompleted: BarSlots.registerBesideSlot(besideSlot)
        Component.onDestruction: BarSlots.unregisterBesideSlot(besideSlot)
      }

      // Where the dock is drawn while this window spans the screen and the
      // screen frame is on (see config/BarSlots.qml's dockSlots and
      // modules/Dock/Dock.qml's hostSlot): at the screen's top left corner,
      // the dock placing itself against its edge from it.
      Item {
        id: dockSlot

        readonly property var screen: root.screen
        readonly property bool usable: root.spansScreen
        readonly property Item content: dockSlot.children.length > 0 ? dockSlot.children[0] : null

        x: -clickCatcher.originX
        y: -clickCatcher.originY

        Component.onCompleted: BarSlots.registerDockSlot(dockSlot)
        Component.onDestruction: BarSlots.unregisterDockSlot(dockSlot)
      }

      // The dock's strip and its open menu there (their rectangles in the
      // slot, see Dock.qml's `content`), for the input mask above.
      Item {
        id: dockZoneMask
        readonly property rect area: dockSlot.content?.zoneRect ?? Qt.rect(0, 0, 0, 0)
        x: dockSlot.x + dockZoneMask.area.x
        y: dockSlot.y + dockZoneMask.area.y
        width: dockZoneMask.area.width
        height: dockZoneMask.area.height
      }

      Item {
        id: dockMenuMask
        readonly property rect area: dockSlot.content?.menuRect ?? Qt.rect(0, 0, 0, 0)
        x: dockSlot.x + dockMenuMask.area.x
        y: dockSlot.y + dockMenuMask.area.y
        width: dockMenuMask.area.width
        height: dockMenuMask.area.height
      }

      // That content's rectangle, for the input mask above.
      Item {
        id: besideMask
        readonly property bool shown: besideSlot.content?.visible ?? false
        x: besideSlot.x + (besideMask.shown ? besideSlot.content.x : 0)
        y: besideSlot.y + (besideMask.shown ? besideSlot.content.y : 0)
        width: besideMask.shown ? besideSlot.content.width : 0
        height: besideMask.shown ? besideSlot.content.height : 0
      }

      // The pop-ups' rectangle, for the input mask above.
      Item {
        id: noteMask
        readonly property bool shown: noteSlot.stack?.visible ?? false
        x: noteSlot.x + (noteMask.shown ? noteSlot.stack.x : 0)
        y: noteSlot.y + (noteMask.shown ? noteSlot.stack.y : 0)
        width: noteMask.shown ? noteSlot.stack.width : 0
        height: noteMask.shown ? noteSlot.stack.height : 0
      }

      // The rectangle the shown popups span, for the input mask above, as an
      // item (like panelSlot for the panel).
      Item {
        id: popupMask
        x: popupLayer.x + popupLayer.bounds.x
        y: popupLayer.y + popupLayer.bounds.y
        width: popupLayer.bounds.width
        height: popupLayer.bounds.height
      }

      // Where the widgets' popups and menus are drawn while shown (see
      // components/PopupMenu.qml), each placing itself off its widget. Its
      // origin is on the bar's edge toward the middle of the screen, so the
      // popups' positions don't depend on how far the window grows for them:
      // they go at positive coordinates across the bar from a top or left
      // bar, at negative ones from a bottom or right one.
      Item {
        id: popupLayer

        readonly property var screen: root.screen
        // The popups showing now.
        readonly property var shown: {
          const items = []
          for (const child of popupLayer.children) {
            if (child?.visible) items.push(child)
          }
          return items
        }
        // How far past the bar they reach, for the window to grow by.
        readonly property real extent: popupLayer.shown.reduce((most, item) => Math.max(most, popupLayer.reach(item)), 0)

        // How far past the bar `item` reaches.
        function reach(item) {
          if (vertical) return atLeft ? item.x + item.width : -item.x
          return atTop ? item.y + item.height : -item.y
        }

        // Where `item` starts and ends along the bar.
        function startOf(item) {
          return vertical ? item.y : item.x
        }

        function endOf(item) {
          return vertical ? item.y + item.height : item.x + item.width
        }
        // The rectangle they span (in this layer), for the input mask.
        readonly property rect bounds: {
          if (popupLayer.shown.length === 0) return Qt.rect(0, 0, 0, 0)
          const left = Math.min(...popupLayer.shown.map(item => item.x))
          const top = Math.min(...popupLayer.shown.map(item => item.y))
          const right = Math.max(...popupLayer.shown.map(item => item.x + item.width))
          const bottom = Math.max(...popupLayer.shown.map(item => item.y + item.height))
          return Qt.rect(left, top, right - left, bottom - top)
        }
        // Whether one of them, flush with the bar (no gap set), reaches its
        // start (left, or top on a side bar) or its end: that corner of the
        // bar (or of its end pill) is squared off so the two join up, as they
        // do along the bar's edge. An attached panel flush with an end of the
        // bar counts too.
        // Only once it's in the last part of its animation in (see
        // Theme.joinGrow), as its curved joins are: the corner squares off
        // as it arrives, and rounds again first thing as it leaves.
        function arriving(item) {
          return Theme.joinGrow(item?.progress ?? 1) > 0
        }
        readonly property bool atStartEnd: Theme.panelGap <= 0
          && (popupLayer.shown.some(item => popupLayer.touchesBar(item) && popupLayer.startOf(item) <= popupLayer.barStart + 0.5 && popupLayer.arriving(item))
            || (root.hosting && (panelSlot.frame?.flushBarStart ?? false) && popupLayer.arriving(panelSlot.frame)))
        readonly property bool atEndEnd: Theme.panelGap <= 0
          && (popupLayer.shown.some(item => popupLayer.touchesBar(item) && popupLayer.endOf(item) >= popupLayer.barEnd - 0.5 && popupLayer.arriving(item))
            || (root.hosting && (panelSlot.frame?.flushBarEnd ?? false) && popupLayer.arriving(panelSlot.frame)))

        // Where the bar itself starts and ends along its length, in the layer
        // (shorter than the window while auto-hiding, see barArea), which
        // popups stay within.
        readonly property real barStart: vertical ? barArea.y : barArea.x
        readonly property real barEnd: vertical ? barArea.y + barArea.height : barArea.x + barArea.width
        // Where popups keep to along the bar: within the bar, and while the
        // screen frame is on, never over its bands at either end (as far
        // from them as a panel against the frame stands, see
        // Theme.frameInset), in the layer.
        readonly property real layerOffset: vertical ? clickCatcher.originY + popupLayer.y : clickCatcher.originX + popupLayer.x
        // The layer's origin on the screen, for a popup to know where it
        // stands there (see PopupMenu's touchedEdges).
        readonly property point originOnScreen: Qt.point(clickCatcher.originX + popupLayer.x, clickCatcher.originY + popupLayer.y)
        readonly property real spanStart: Theme.frameSize > 0
          ? Math.max(popupLayer.barStart, Theme.frameInset(vertical ? "top" : "left", true) - popupLayer.layerOffset) : popupLayer.barStart
        readonly property real spanEnd: Theme.frameSize > 0
          ? Math.min(popupLayer.barEnd, (vertical ? root.screen.height : root.screen.width) - Theme.frameInset(vertical ? "bottom" : "right", true) - popupLayer.layerOffset)
          : popupLayer.barEnd

        function touchesBar(item) {
          if (vertical) return atLeft ? item.x <= 0 : item.x + item.width >= 0
          return atTop ? item.y <= 0 : item.y + item.height >= 0
        }

        // Whether one of them closes on a click outside (a menu, not a tooltip).
        readonly property bool grabbing: popupLayer.shown.some(item => item.grabFocus)

        // A click outside the bar and its popups: menus should close.
        signal dismissed()

        width: vertical ? 0 : parent.width
        height: vertical ? parent.height : 0
        x: !vertical ? 0 : atLeft ? root.barBlock : root.width - root.barBlock
        y: vertical ? 0 : atTop ? root.barBlock : root.height - root.barBlock

        Component.onCompleted: BarSlots.registerPopupLayer(popupLayer)
        Component.onDestruction: BarSlots.unregisterPopupLayer(popupLayer)
      }
    }
  }
}
