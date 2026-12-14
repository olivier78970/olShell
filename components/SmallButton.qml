import QtQuick
import qs.config

// A small square button holding a glyph, as in the settings' list rows: an
// arrow, a remove button, or a switch highlighted in the accent color while
// `checked` (such as a web app's floating window, or a remove button waiting
// for its confirmation). `focused` marks it as the one the keyboard is on.
Rectangle {
  id: button

  property string text: ""
  property bool focused: false
  property bool checked: false
  signal clicked()

  width: 26
  height: 26
  radius: Theme.radiusFor(height)
  color: button.checked ? Theme.accentColor : buttonMouse.containsMouse && button.enabled ? Theme.borderColor : "transparent"
  border.color: button.focused ? Theme.textColor : button.checked ? Theme.accentColor : Theme.outlineColor
  border.width: button.focused ? 2 : 1
  opacity: button.enabled ? 1 : 0.35

  ThemedText {
    anchors.centerIn: parent
    text: button.text
    color: button.checked ? Theme.backgroundColor : Theme.textColor
    sizeScale: 0.9
  }

  MouseArea {
    id: buttonMouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: button.enabled
    cursorShape: Qt.PointingHandCursor
    onClicked: button.clicked()
  }
}
