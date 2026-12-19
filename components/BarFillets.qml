import QtQuick
import qs.config

// Concave corners (fillets) on either side of a surface flush against the bar
// - an attached panel, a widget's menu or tooltip - curving from the bar's
// edge into the surface's side, so it seems to grow out of the bar rather
// than hang from it: left and right of it under a top bar, above and below
// it beside a side bar. Only when turned on (Theme.curvedJoins, which needs
// no border), with no gap
// between them (they don't touch otherwise) and in the "full" bar style (the
// "widgets" one has no continuous bar edge above them to curve from), or
// with the screen frame's band past the bar, which they then curve from
// instead (see Theme.attachOffset).
//
// Fills its parent, the surface, and draws just past its sides, level with
// the bar's edge: under the bar and beside the surface, so it overlaps
// neither (which would draw that spot twice over, darker). Decorative only:
// it takes no input.
Item {
  id: root

  // The surface's own fill and border colors.
  property color color
  property color borderColor
  // How far each fillet reaches along the bar and down the surface's side
  // (across its top or bottom, beside a side bar).
  property real size: Theme.joinRadiusFor(root.vertical ? root.width : root.height)
  // Either side can be left out (e.g. one flush with an end of the bar): the
  // one toward the bar's start (its left end, or its top one on a side bar),
  // or toward its end.
  property bool showStart: true
  property bool showEnd: true
  // The surface's own progress as it comes in or goes (its slide or fade),
  // from 0 to 1: they grow in at the end of it, and go first as it leaves
  // (see Theme.joinGrow).
  property real progress: 1
  // Whether the edge they grow from faces the way the surface slides
  // (parallel to the bar it slides from, by default): they then grow over a
  // longer part of it, growing in place rather than coming in with it.
  property bool facingSlide: root.vertical === Theme.barVertical
  // Their size as drawn.
  readonly property real drawnSize: root.size * Theme.joinGrow(root.progress, root.facingSlide)

  // The edge the surface grows from: the bar's by default, set otherwise
  // for a surface flush against something else along a screen edge (the
  // dock's menu): whether that runs down a side of the screen, and whether
  // it is on the top or the left side.
  property bool vertical: Theme.barVertical
  property bool barAtTop: Theme.barPosition !== "bottom"
  property bool barAtLeft: Theme.barPosition === "left"
  // Whether the fillets are drawn (see above; the bar's style only matters
  // for a surface on the bar).
  property bool active: Theme.curvedJoins && Theme.panelGap <= 0 && (Theme.barStyle === "full" || Theme.frameUnderPanels) && root.size > 0

  anchors.fill: parent

  // The fillets hug the bar's edge and the surface's side: drawn level with
  // that edge (the surface overlaps the bar's border by the border width, so
  // it's that far into it), on either side of the surface.
  readonly property real filletY: root.barAtTop ? Theme.borderWidth : root.height - Theme.borderWidth - root.drawnSize
  readonly property real filletX: root.barAtLeft ? Theme.borderWidth : root.width - Theme.borderWidth - root.drawnSize

  // Left of the surface (above it, beside a side bar).
  Fillet {
    visible: root.active && root.showStart && root.drawnSize > 0
    x: root.vertical ? root.filletX : -root.drawnSize
    y: root.vertical ? -root.drawnSize : root.filletY
    size: root.drawnSize
    color: root.color
    borderColor: root.borderColor
    mirrorX: root.vertical && root.barAtLeft
    mirrorY: root.vertical || !root.barAtTop
  }

  // Right of the surface (below it, beside a side bar).
  Fillet {
    visible: root.active && root.showEnd && root.drawnSize > 0
    x: root.vertical ? root.filletX : root.width
    y: root.vertical ? root.height : root.filletY
    size: root.drawnSize
    color: root.color
    borderColor: root.borderColor
    mirrorX: root.vertical ? root.barAtLeft : true
    mirrorY: !root.vertical && !root.barAtTop
  }
}
