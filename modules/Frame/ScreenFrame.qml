import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.config

// A frame along every edge of each screen, Theme.frameSize thick and in the
// bar's color: against the screen's edges on three sides, and on the bar's
// past the bar and the gap between elements (Theme.panelGap), where an
// attached panel starts, and joining the bar like one with no gap (squared
// corners, and curves with curved joins on). Windows keep clear of it. Its
// inner corners and those curves are rounded by the borders radius. Drawn by
// FrameShape.qml: in the bar's own window on a screen with the bar, in a
// window of its own here elsewhere.
Scope {
  Variants {
    // Every screen the shell draws on, while the frame is on.
    model: Theme.frameSize > 0 ? Settings.screens : []

    Scope {
      id: frame
      property var modelData

      // Whether the bar stands on this screen, and stays there: an
      // auto-hiding bar comes and goes over the frame, which then runs
      // along the screen's edge on its side too.
      readonly property bool hasBar: Settings.barShownOn(frame.modelData.name)
      readonly property bool besideBar: frame.hasBar && !Theme.barAutoHide
      // Whether the frame leaves out the bar's side (Theme.frameBarSide
      // off), its side bands then running up to the bar.
      readonly property bool barSideOpen: frame.hasBar && !Theme.frameBarSide
      // The margin between the bar and the windows (see Bar.qml's farMargin).
      readonly property int farMargin: ({ top: Theme.barMarginBottom, bottom: Theme.barMarginTop, left: Theme.barMarginRight, right: Theme.barMarginLeft })[Theme.barPosition]

      // The room `edge` keeps free of windows for the frame, beyond what's
      // reserved there already: on the bar's side, the bar's own room (its
      // height and far margin) is counted first, as Hyprland lays this
      // reservation out after the bar's (see `reserve` below).
      function reserved(edge) {
        if (frame.barSideOpen && edge === Theme.barPosition) return 0
        if (frame.besideBar && edge === Theme.barPosition) return Math.max(0, Theme.panelOffset() + Theme.frameSize - frame.farMargin)
        return Theme.frameSize
      }

      // What draws the frame on a screen without the bar (the bar's window
      // draws it on the others, see FrameShape.qml): a surface over the
      // whole screen, under the windows (which keep clear of it), taking no
      // input. Its "quickshell" namespace blurs behind it like the bar
      // (services/Blur.qml).
      PanelWindow {
        visible: !frame.hasBar
        screen: frame.modelData
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "quickshell"
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        color: "transparent"
        mask: Region {}

        anchors {
          top: true
          bottom: true
          left: true
          right: true
        }

        FrameShape {
          anchors.fill: parent
          hasBar: frame.hasBar
          // Squared off where the dock stands in its corners (see
          // BarSlots.inFrameCorners).
          squaredCorners: BarSlots.inFrameCornersOn(frame.modelData)
        }
      }

      // What keeps the windows clear of the frame: one invisible strip per
      // edge reserving its room. On the Overlay layer, which Hyprland lays
      // out after the bar's (Top), so on the bar's side the reservation
      // adds up past the bar's instead of pushing the bar inward. Its own
      // namespace keeps it out of the blur rule.
      Variants {
        model: ["top", "bottom", "left", "right"]

        PanelWindow {
          id: reserve
          property var modelData
          readonly property bool vertical: reserve.modelData === "left" || reserve.modelData === "right"

          screen: frame.modelData
          WlrLayershell.layer: WlrLayer.Overlay
          WlrLayershell.namespace: "quickshell:frame"
          exclusionMode: ExclusionMode.Normal
          exclusiveZone: frame.reserved(reserve.modelData)
          focusable: false
          color: "transparent"
          mask: Region {}
          implicitWidth: reserve.vertical ? 1 : 0
          implicitHeight: reserve.vertical ? 0 : 1

          anchors {
            top: reserve.modelData !== "bottom"
            bottom: reserve.modelData !== "top"
            left: reserve.modelData !== "right"
            right: reserve.modelData !== "left"
          }
        }
      }
    }
  }
}
