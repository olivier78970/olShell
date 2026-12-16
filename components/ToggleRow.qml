import QtQuick
import Quickshell
import qs.config

// A label with a row of independent on/off buttons (like bold / italic /
// underline in a text editor), or of check boxes with `checkBoxes` on.
// `options` is an array of { key, text, bold?, italic?, underline? } (the flags
// style the button's own text, as a preview; a check box without text is just
// the box); `checked` maps each key to whether it is on; `toggled` fires with
// the key of the one clicked. When the row is selected, `focusIndex` marks the
// one the keyboard is on. A small button can come before them (`actionIcon`),
// and a second one, with a label, before that (`extraIcon`).
Item {
  id: root

  property string label: ""
  // A web address the label opens when clicked ("" for none): the label
  // then turns to the accent color, underlined, under the pointer.
  property string labelLink: ""
  // A line under the label, smaller and dimmer ("" for none): what the
  // setting is about, e.g. what a plugin adds.
  property string subtitle: ""
  property var options: []
  property var checked: ({})
  property bool selected: false
  property int focusIndex: -1
  property bool checkBoxes: false
  // False for a row that can't be adjusted right now (some other setting
  // makes it have no effect); dims the row and blocks its options, and
  // `disabledReason`, if set, explains why in a tooltip on hover.
  property bool interactive: true
  property string disabledReason: ""
  // A small button before the options, holding this glyph ("" for none),
  // such as a plugin's Remove, filled with the accent color while
  // `actionHighlight` (waiting for a confirmation); `actionClicked` fires
  // when it is clicked.
  property string actionIcon: ""
  property bool actionHighlight: false
  property bool actionEnabled: true
  // A second button, before that one, holding a glyph and a label ("" for
  // none), such as a user plugin's "Update to v1.2.0", in the accent color;
  // `extraClicked` fires when it is clicked.
  property string extraIcon: ""
  property string extraLabel: ""
  property bool extraEnabled: true

  signal toggled(string key)
  signal actionClicked()
  signal extraClicked()
  signal activated()

  // Where the settings panel's column of controls starts (-1: none). The
  // control here stays against the right edge; the row just asks to be at
  // least as wide as it would be with the control lined up in that column,
  // so the panel is as wide as a page lined up that way.
  property real controlX: -1

  // The least it needs: the name and the options.
  implicitWidth: Math.max(12 + Math.max(nameText.implicitWidth, subtitleText.implicitWidth) + 16, root.controlX) + optionRow.implicitWidth + 12
  implicitHeight: 54

  // The row's own look, dimmed while disabled; kept out of the tooltip
  // below, which stays fully readable.
  Item {
    id: content
    anchors.fill: parent
    opacity: root.interactive ? 1 : 0.45

    Rectangle {
      anchors.fill: parent
      radius: Theme.radiusFor(height)
      color: root.selected ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.14) : "transparent"
      border.color: root.selected ? Theme.accentColor : "transparent"
      border.width: 1
    }

    // The label, with the subtitle under it when there is one, the two
    // centered in the row together.
    Column {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 1

      ThemedText {
        id: nameText
        text: root.label
        color: nameMouse.containsMouse ? Theme.accentColor : Theme.textColor
        font.underline: nameMouse.containsMouse

        MouseArea {
          id: nameMouse
          anchors.fill: parent
          enabled: root.labelLink !== ""
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Qt.openUrlExternally(root.labelLink)
        }
      }

      ThemedText {
        id: subtitleText
        visible: root.subtitle !== ""
        text: root.subtitle
        sizeScale: 0.85
        opacity: 0.6
      }
    }

    Row {
      id: optionRow
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 6

      SmallButton {
        visible: root.extraIcon !== ""
        anchors.verticalCenter: parent.verticalCenter
        enabled: root.extraEnabled
        text: root.extraIcon
        label: root.extraLabel
        checked: true
        onClicked: {
          root.activated()
          root.extraClicked()
        }
      }

      // Before the options, so that the check boxes of the rows with one
      // and without line up.
      SmallButton {
        visible: root.actionIcon !== ""
        anchors.verticalCenter: parent.verticalCenter
        enabled: root.actionEnabled
        text: root.actionIcon
        checked: root.actionHighlight
        onClicked: {
          root.activated()
          root.actionClicked()
        }
      }

      Repeater {
        model: root.options

        Item {
          id: option

          required property var modelData
          required property int index
          readonly property bool on: root.checked[option.modelData.key] === true
          readonly property bool focused: root.selected && root.focusIndex === option.index

          width: root.checkBoxes ? box.width + (checkLabel.visible ? 8 + checkLabel.implicitWidth : 0) : button.width
          height: 30

          // As a check box, with its text beside it (if it has any).
          CheckBox {
            id: box
            visible: root.checkBoxes
            anchors.verticalCenter: parent.verticalCenter
            checked: option.on
            focused: option.focused
            hovered: mouse.containsMouse
          }

          Text {
            id: checkLabel
            visible: root.checkBoxes && (option.modelData.text ?? "") !== ""
            anchors.left: box.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: option.modelData.text ?? ""
            color: mouse.containsMouse ? Theme.accentColor : Theme.textColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize() * 0.85
          }

          // As a button, lit while on.
          Rectangle {
            id: button
            visible: !root.checkBoxes
            width: label.implicitWidth + 24
            height: 30
            radius: Theme.radiusFor(height)
            color: option.on ? Theme.accentColor : (mouse.containsMouse ? Theme.borderColor : "transparent")
            border.color: option.focused ? Theme.textColor : (option.on ? Theme.accentColor : Theme.outlineColor)
            border.width: option.focused ? 2 : 1

            // Not a ThemedText: the flags below are this button's own preview,
            // whatever the shell's style is.
            Text {
              id: label
              anchors.centerIn: parent
              text: option.modelData.text ?? ""
              color: option.on ? Theme.backgroundColor : Theme.textColor
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSize() * 0.85
              font.bold: option.modelData.bold === true
              font.italic: option.modelData.italic === true
              font.underline: option.modelData.underline === true
            }
          }

          MouseArea {
            id: mouse
            anchors.fill: parent
            enabled: root.interactive
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.activated()
              root.toggled(option.modelData.key)
            }
          }
        }
      }

    }
  }

  // Hover works even while the row itself is disabled, so the tooltip
  // explaining why still shows.
  HoverHandler {
    id: hover
  }

  // A real popup window, not an item in this panel's own scene: see
  // SettingSlider.qml's own tooltip for why.
  PopupWindow {
    id: tooltip
    visible: hover.hovered && !root.interactive && root.disabledReason.length > 0
    color: "transparent"
    anchor.item: root
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 6
    implicitWidth: Math.min(280, tooltipText.implicitWidth + 24)
    implicitHeight: tooltipText.implicitHeight + 16

    Rectangle {
      anchors.fill: parent
      radius: Theme.radiusFor(height)
      color: Theme.backgroundColor
      border.color: Theme.outlineColor
      border.width: Theme.borderWidth
    }

    ThemedText {
      id: tooltipText
      anchors.fill: parent
      anchors.margins: 8
      text: root.disabledReason
      wrapMode: Text.WordWrap
      horizontalAlignment: Text.AlignHCenter
    }
  }
}
