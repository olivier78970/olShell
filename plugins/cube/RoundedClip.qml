import QtQuick
import QtQuick.Effects

// Shows its children cut to its rectangle with corners rounded by `radius`
// (square at 0): for pictures that aren't rounded themselves, like a
// window's capture, which Hyprland rounds only as it draws the screen.
Item {
  id: root

  // How round its corners are, in its own pixels, each of them (all
  // `radius` by default).
  property real radius: 0
  property real topLeftRadius: root.radius
  property real topRightRadius: root.radius
  property real bottomLeftRadius: root.radius
  property real bottomRightRadius: root.radius

  layer.enabled: root.topLeftRadius > 0 || root.topRightRadius > 0 || root.bottomLeftRadius > 0 || root.bottomRightRadius > 0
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
      topLeftRadius: root.topLeftRadius
      topRightRadius: root.topRightRadius
      bottomLeftRadius: root.bottomLeftRadius
      bottomRightRadius: root.bottomRightRadius
    }
  }
}
