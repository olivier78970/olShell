import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// The pop-ups: the newest notifications, stacked in a corner or at the middle
// of an edge (or halfway down the left or right one) of every screen, one window
// per screen (Settings.notificationPosition; under the bar at the top). The newest is the one nearest the edge. The window
// is only as big as the pop-ups, so clicks elsewhere reach the windows below.
//
// At the top under a top bar (not auto-hiding), they're drawn inside the bar
// itself instead, in its popup layer (see config/BarSlots.qml), like the bar
// widgets' popups: blurred together with the bar rather than picking up its
// fill along the seam, and with no gap set, flush with it (squaring off the
// bar's own corner at its ends) and curved out of it (see
// components/BarFillets.qml). With no gap set, wherever they are, the stack
// reads as one block: every corner squared off but the last card's bottom
// ones (see NotificationCard). Elsewhere, while the screen frame is on, they're
// drawn in the bar's window as well (in its notification slot), which draws
// the frame they stand against: on a surface of their own, their blur took
// in the frame's color along the seam, and showed it as a line.
PanelWindow {
  id: root

  // The screen this window is on (one window is made for each, see shell.qml).
  required property var modelData

  readonly property bool showing: Notifications.popups.length > 0 && !NotificationCenterState.visible
  // The bar's popup layer they're drawn in, if they're against the bar.
  readonly property Item host: Notifications.atTop && Theme.barPosition === "top" && !Theme.barAutoHide
    ? BarSlots.popupLayerFor(root.modelData) : null
  // The bar's notification slot they're drawn in otherwise, while the screen
  // frame is on, if this screen has the bar.
  readonly property Item noteSlot: root.host === null && Theme.frameSize > 0 ? BarSlots.noteSlotFor(root.modelData) : null

  screen: root.modelData
  // With neither side anchored the window is centered.
  anchors {
    top: Notifications.atTop
    bottom: Notifications.atBottom
    left: Notifications.atLeft
    right: Notifications.atRight
  }
  // Whether the bar stands on this screen.
  readonly property bool hasBar: Settings.barShownOn(root.modelData.name)
  // With the screen frame on, from the screen's edges: as far from the
  // frame (and the bar, on its side) as a panel stands (see
  // Theme.frameInset). Otherwise from the bar (measured from the room it
  // reserves), the same gap as the panels attached to it (Theme.panelOffset:
  // the gap setting, or with none, flush, overlapping its border); from the
  // bare screen edge across the bar, a fixed margin; and lined up with the
  // bar's ends along it.
  margins.top: Theme.frameSize > 0 ? Theme.frameInset("top", root.hasBar) : Theme.barPosition === "top" ? Theme.panelOffset() : Theme.barVertical ? Theme.barMarginTop : 10
  margins.bottom: Theme.frameSize > 0 ? Theme.frameInset("bottom", root.hasBar) : Theme.barPosition === "bottom" ? Theme.panelOffset() : Theme.barVertical ? Theme.barMarginBottom : 10
  margins.left: Theme.frameSize > 0 ? Theme.frameInset("left", root.hasBar) : Theme.barPosition === "left" ? Theme.panelOffset() : Theme.barVertical ? 10 : Theme.barMarginLeft
  margins.right: Theme.frameSize > 0 ? Theme.frameInset("right", root.hasBar) : Theme.barPosition === "right" ? Theme.panelOffset() : Theme.barVertical ? 10 : Theme.barMarginRight

  implicitWidth: stack.width
  implicitHeight: Math.max(1, column.implicitHeight)
  color: "transparent"
  aboveWindows: true
  focusable: false
  // Respects the bar's reserved room (so it starts under the bar) without
  // reserving any of its own; with the screen frame on, ignores it, as the
  // margins above then count from the screen's edges (the frame reserves
  // room too, which would count its band twice).
  exclusionMode: Theme.frameSize > 0 ? ExclusionMode.Ignore : ExclusionMode.Normal
  exclusiveZone: 0
  // Nothing to show, or drawn in the bar: no window at all. The center
  // shows them instead of pop-ups while it's open.
  visible: root.showing && root.host === null && root.noteSlot === null

  Item {
    id: stack

    // In the bar's popup layer, where it's the same gap below the bar and
    // lined up with the bar's ends (or centered on it) as this window would
    // be, kept off the screen frame's bands (see Bar.qml's
    // popupLayer.spanStart); in the bar's notification slot, where this window would be on the
    // screen; in this window otherwise.
    parent: root.host ?? root.noteSlot ?? root.contentItem
    visible: root.showing
    width: 380
    height: column.implicitHeight
    x: {
      if (root.noteSlot) {
        if (Notifications.atLeft) return Theme.frameInset("left", true)
        if (Notifications.atRight) return root.modelData.width - Theme.frameInset("right", true) - stack.width
        return Math.round((root.modelData.width - stack.width) / 2)
      }
      if (!root.host) return 0
      if (Notifications.atLeft) return root.host.spanStart
      if (Notifications.atRight) return root.host.spanEnd - stack.width
      return Math.round((root.host.spanStart + root.host.spanEnd - stack.width) / 2)
    }
    y: {
      if (root.noteSlot) {
        if (Notifications.atTop) return Theme.frameInset("top", true)
        if (Notifications.atBottom) return root.modelData.height - Theme.frameInset("bottom", true) - stack.height
        return Math.round((root.modelData.height - stack.height) / 2)
      }
      return root.host ? Theme.attachOffset() : 0
    }

    Column {
      id: column
      width: parent.width
      // The same gap between them as from the bar (with none, touching,
      // their borders overlapping).
      spacing: Theme.panelOffset()

      Repeater {
        id: cards

        model: ScriptModel {
          values: Notifications.atBottom ? Notifications.popups.slice().reverse() : Notifications.popups
        }

        NotificationCard {
          required property var modelData
          required property int index

          width: column.width
          entry: modelData
          toast: true
          inStack: true
          lastInStack: index === cards.count - 1
        }
      }
    }

    // The newest's curves out of the bar, beside it (the card clips what's
    // drawn inside it), on each side not flush with an end of the bar.
    Item {
      readonly property Item card: cards.count > 0 ? cards.itemAt(0) : null

      visible: root.host !== null && card !== null
      width: stack.width
      height: card ? card.height : 0

      BarFillets {
        size: parent.card ? Theme.joinRadiusFor(parent.card.height) : 0
        color: parent.card ? parent.card.color : "transparent"
        borderColor: parent.card ? parent.card.border.color : "transparent"
        showStart: root.host !== null && stack.x > root.host.spanStart + 0.5
        showEnd: root.host !== null && stack.x + stack.width < root.host.spanEnd - 0.5
      }
    }
  }
}
