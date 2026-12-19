import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config

// What draws the screen frame (see ScreenFrame.qml) over a whole screen:
// its bands and, beside the bar, the curves from the frame into the bar's
// ends. Drawn in the bar's own window on a screen showing the bar, so the
// bar, the frame and the panels and menus against them are blurred together,
// once (a surface of its own, blurred apart, took in the other's color along
// their seam and showed it as a line); in the frame's window elsewhere.
Item {
  id: root

  // Whether the bar stands on this screen, and stays there: an auto-hiding
  // bar comes and goes over the frame, which then runs along the screen's
  // edge on its side too.
  property bool hasBar: false
  // The frame's inner corners a panel or popup stands in, flush against
  // both their edges ("topLeft", "topRight", "bottomLeft", "bottomRight"),
  // or against the bar and a band beside it, each with how far that panel
  // has come in (its progress, from 0 to 1), as { corner, weight }: squared
  // off as it comes in, as the panel's own corners there are, so the two
  // meet square (see components/ModalPanel.qml's cornersInFrame), and
  // rounded again as it goes.
  property var squaredCorners: []

  // How square the inner `corner` is, from 0 (rounded) to 1.
  function squareness(corner) {
    return root.squaredCorners.reduce((most, entry) => entry.corner === corner ? Math.max(most, entry.weight) : most, 0)
  }

  // The radius `radius` of the inner `corner`, less how square it is.
  function cornerRadius(corner, radius) {
    return radius * (1 - Math.max(0, Math.min(1, root.squareness(corner))))
  }

  readonly property bool besideBar: root.hasBar && !Theme.barAutoHide
  // Whether the frame leaves out the bar's side (Theme.frameBarSide off),
  // its side bands then running up to the bar.
  readonly property bool barSideOpen: root.hasBar && !Theme.frameBarSide
  // Whether those bands join the bar with curves, as an attached panel
  // does (see components/BarFillets.qml).
  readonly property bool curvedToBar: root.barSideOpen && root.besideBar && Theme.frameTouchesBar && Theme.curvedJoins && Theme.barStyle === "full"
  // The margin between the screen's edge and the bar (see Bar.qml's
  // nearMargin).
  readonly property int nearMargin: ({ top: Theme.barMarginTop, bottom: Theme.barMarginBottom, left: Theme.barMarginLeft, right: Theme.barMarginRight })[Theme.barPosition]

  // How far the frame's outer edge sits from the screen's `edge`: past
  // the bar and the gap on the bar's side, at the edge itself elsewhere.
  function inset(edge) {
    return root.besideBar && edge === Theme.barPosition ? root.nearMargin + Theme.barHeight + Theme.panelOffset() : 0
  }

  // Where the bar is on this screen (see Bar.qml's anchors and margins),
  // for the curved joins on either side of it, which curve from the frame's
  // edge into the bar's ends as they do from the bar's edge into an attached
  // panel's sides.
  Item {
    visible: root.besideBar
    x: Theme.barPosition === "right" ? parent.width - Theme.barMarginRight - width : Theme.barMarginLeft
    y: Theme.barPosition === "bottom" ? parent.height - Theme.barMarginBottom - height : Theme.barMarginTop
    width: Theme.barVertical ? Theme.barHeight : parent.width - Theme.barMarginLeft - Theme.barMarginRight
    height: Theme.barVertical ? parent.height - Theme.barMarginTop - Theme.barMarginBottom : Theme.barHeight

    BarFillets {
      color: Theme.fade(Theme.pillColor, Theme.widgetOpacity)
      borderColor: Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity)
      // The edge they grow from is the frame's, on the bar's inward side.
      barAtTop: Theme.barInward === "top"
      barAtLeft: Theme.barInward === "left"
      // The frame's radius, as for its own corners.
      size: Math.min(Theme.frameRadius, (Theme.barVertical ? width : height) / 2)
      // With the bar's side left out, only at an end of the bar that
      // stands over a side band (its margin there narrower than the
      // frame), whose end the curve then rises from.
      showStart: !root.barSideOpen || (Theme.barVertical ? Theme.barMarginTop : Theme.barMarginLeft) < Theme.frameSize
      showEnd: !root.barSideOpen || (Theme.barVertical ? Theme.barMarginBottom : Theme.barMarginRight) < Theme.frameSize
      active: Theme.frameTouchesBar && Theme.curvedJoins && Theme.barStyle === "full" && size > 0
    }
  }

  // The frame: its outer rectangle, less the area inside it, whose
  // corners are rounded by the frame's radius (Theme.frameRadius). Filled
  // between the borders so a translucent color doesn't add up under them.
  Shape {
    id: outer
    anchors.fill: parent
    anchors.topMargin: root.inset("top")
    anchors.bottomMargin: root.inset("bottom")
    anchors.leftMargin: root.inset("left")
    anchors.rightMargin: root.inset("right")
    preferredRendererType: Shape.CurveRenderer
    readonly property int size: Math.min(Theme.frameSize, width / 2, height / 2)
    readonly property int border: Theme.borderWidth
    readonly property color borderColor: Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity)
    readonly property color fill: Theme.fade(Theme.pillColor, Theme.widgetOpacity)
    // The radius of the inner corners, at most half the inside's size.
    readonly property real radius: Math.max(0, Math.min(Theme.frameRadius, (width - 2 * size) / 2, (height - 2 * size) / 2))

    ShapePath {
      fillColor: root.barSideOpen ? "transparent" : outer.fill
      fillRule: ShapePath.OddEvenFill
      strokeColor: "transparent"

      PathRectangle {
        x: outer.border
        y: outer.border
        width: outer.width - 2 * outer.border
        height: outer.height - 2 * outer.border
      }

      PathRectangle {
        x: outer.size - outer.border
        y: outer.size - outer.border
        width: outer.width - 2 * (outer.size - outer.border)
        height: outer.height - 2 * (outer.size - outer.border)
        topLeftRadius: root.cornerRadius("topLeft", outer.radius + outer.border)
        topRightRadius: root.cornerRadius("topRight", outer.radius + outer.border)
        bottomLeftRadius: root.cornerRadius("bottomLeft", outer.radius + outer.border)
        bottomRightRadius: root.cornerRadius("bottomRight", outer.radius + outer.border)
      }
    }

    // The border, as on the bar: around the frame's outer edge and
    // along its inner one, each within the band.
    ShapePath {
      fillColor: "transparent"
      strokeColor: outer.border > 0 && !root.barSideOpen ? outer.borderColor : "transparent"
      strokeWidth: outer.border

      PathRectangle {
        x: outer.border / 2
        y: outer.border / 2
        width: outer.width - outer.border
        height: outer.height - outer.border
      }

      PathRectangle {
        x: outer.size - outer.border / 2
        y: outer.size - outer.border / 2
        width: outer.width - 2 * outer.size + outer.border
        height: outer.height - 2 * outer.size + outer.border
        topLeftRadius: root.cornerRadius("topLeft", outer.radius + outer.border / 2)
        topRightRadius: root.cornerRadius("topRight", outer.radius + outer.border / 2)
        bottomLeftRadius: root.cornerRadius("bottomLeft", outer.radius + outer.border / 2)
        bottomRightRadius: root.cornerRadius("bottomRight", outer.radius + outer.border / 2)
      }
    }

    // With the bar's side left out: the three bands as one outline,
    // filled between its border, then that border.
    ShapePath {
      fillColor: root.barSideOpen ? outer.fill : "transparent"
      strokeColor: "transparent"

      PathSvg {
        path: outer.openPath(outer.border, outer.size - outer.border, outer.openRadius + outer.border)
      }
    }

    ShapePath {
      fillColor: "transparent"
      strokeColor: outer.border > 0 && root.barSideOpen ? outer.borderColor : "transparent"
      strokeWidth: outer.border

      PathSvg {
        path: outer.openPath(outer.border / 2, outer.size - outer.border / 2, outer.openRadius + outer.border / 2)
      }
    }

    // The open frame's length along the bar's edge and depth away from it.
    readonly property real along: Theme.barVertical ? outer.height : outer.width
    readonly property real across: Theme.barVertical ? outer.width : outer.height
    // Its inner corners' radius away from the bar, and the curves joining
    // the bar: both the frame's radius (Theme.frameRadius).
    readonly property real openRadius: Math.max(0, Math.min(Theme.frameRadius, (outer.along - 2 * outer.size) / 2, (outer.across - outer.size) / 2))
    readonly property real joinRadius: root.curvedToBar ? Math.max(0, Math.min(Theme.frameRadius, (outer.along - 2 * outer.size) / 2, outer.across - outer.size - outer.openRadius)) : 0

    // The open frame's outline as an SVG path: `edge` in from its outer
    // edges, the bands' inner edges `inner` in, the corners away from
    // the bar rounded by `radius`, those against it curving into the
    // bar by joinRadius. Worked out for a top bar (u along the bar, v
    // away from it), then mirrored or turned to where the bar is; a
    // mirror runs the arcs the other way round.
    function openPath(edge, inner, radius) {
      const w = outer.width, h = outer.height, len = outer.along, depth = outer.across
      const map = ({
        top: (u, v) => [u, v],
        bottom: (u, v) => [u, h - v],
        left: (u, v) => [v, u],
        right: (u, v) => [w - v, u]
      })[Theme.barPosition]
      const sweep = Theme.barPosition === "bottom" || Theme.barPosition === "left" ? 0 : 1
      const j = outer.joinRadius
      // The screen corners the far corners at the end and the start of
      // the bar's length (u = len, u = 0) map to, each rounded unless
      // squared off (see squaredCorners).
      const farCorners = ({
        top: ["bottomRight", "bottomLeft"],
        bottom: ["topRight", "topLeft"],
        left: ["bottomRight", "topRight"],
        right: ["bottomLeft", "topLeft"]
      })[Theme.barPosition]
      const endRadius = root.cornerRadius(farCorners[0], radius)
      const startRadius = root.cornerRadius(farCorners[1], radius)
      // And those the curves into the bar at the end and the start map to,
      // squared off the same way for a panel attached to the bar there.
      const nearCorners = ({
        top: ["topRight", "topLeft"],
        bottom: ["bottomRight", "bottomLeft"],
        left: ["bottomLeft", "topLeft"],
        right: ["bottomRight", "topRight"]
      })[Theme.barPosition]
      const jEnd = root.cornerRadius(nearCorners[0], j)
      const jStart = root.cornerRadius(nearCorners[1], j)
      const at = (u, v) => map(u, v).join(" ")
      const arc = (r, u, v) => `A ${r} ${r} 0 0 ${sweep} ${at(u, v)}`
      return [
        `M ${at(edge, edge)}`,
        `L ${at(edge, depth - edge)}`,
        `L ${at(len - edge, depth - edge)}`,
        `L ${at(len - edge, edge)}`,
        `L ${at(len - inner - jEnd, edge)}`,
        arc(jEnd, len - inner, edge + jEnd),
        `L ${at(len - inner, depth - inner - endRadius)}`,
        arc(endRadius, len - inner - endRadius, depth - inner),
        `L ${at(inner + startRadius, depth - inner)}`,
        arc(startRadius, inner, depth - inner - startRadius),
        `L ${at(inner, edge + jStart)}`,
        arc(jStart, inner + jStart, edge),
        "Z"
      ].join(" ")
    }
  }
}
