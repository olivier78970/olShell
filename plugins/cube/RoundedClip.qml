import QtQuick
import QtQuick.Effects

// Shows its children cut to its rectangle with corners rounded by `radius`
// (square at 0): for pictures that aren't rounded themselves, like a
// window's capture, which Hyprland rounds only as it draws the screen.
Item {
  id: root

  // How round its corners are, in its own pixels.
  property real radius: 0

  layer.enabled: root.radius > 0
  layer.effect: MultiEffect {
    maskEnabled: true
    maskSource: shape
    // Smooth edges along the curves.
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1
  }

  // The rounded shape the children are drawn through.
  Item {
    id: shape
    anchors.fill: parent
    visible: false
    layer.enabled: true

    Rectangle {
      anchors.fill: parent
      radius: root.radius
    }
  }
}
