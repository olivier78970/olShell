import QtQuick
import qs.config

// A button of the dock, sized by the dock, holding its icon as children. A
// left click is its action, a middle click its alternative one, a right
// click its menu (`rightClicked`). A `draggable` one can be dragged with the
// left button: once the pointer has moved a few pixels it reports how far
// (`dragMoved`, in the window's coordinates, so moving the button under the
// pointer doesn't change them), then `dropped` as the button is released,
// which isn't a click.
Item {
  id: root


  property bool draggable: false
  // Whether the pointer is on it.
  readonly property bool hovered: mouse.containsMouse

  signal clicked()
  signal middleClicked()
  signal rightClicked()
  signal dragMoved(real dx, real dy)
  signal dropped()

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: mouse.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

    // Where the left button went down, in the window, and whether the
    // pointer has since moved far enough to drag.
    property point pressedAt
    property bool dragging: false

    onPressed: event => {
      mouse.dragging = false
      if (event.button === Qt.LeftButton) mouse.pressedAt = mouse.mapToItem(null, event.x, event.y)
    }
    onPositionChanged: event => {
      if (!root.draggable || !(event.buttons & Qt.LeftButton)) return
      const at = mouse.mapToItem(null, event.x, event.y)
      const dx = at.x - mouse.pressedAt.x
      const dy = at.y - mouse.pressedAt.y
      if (!mouse.dragging && Math.hypot(dx, dy) < 8) return
      mouse.dragging = true
      root.dragMoved(dx, dy)
    }
    onReleased: event => {
      if (mouse.dragging && event.button === Qt.LeftButton) root.dropped()
    }
    onClicked: event => {
      if (event.button === Qt.MiddleButton) root.middleClicked()
      else if (event.button === Qt.RightButton) root.rightClicked()
      else if (!mouse.dragging) root.clicked()
    }
  }
}
