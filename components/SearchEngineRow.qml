import QtQuick
import qs.config

// A search engine's row in the settings: a check box for whether the launcher
// offers it (`on`; `toggled` on click), its name and address in two fields,
// and on the right two arrows moving it earlier / later in the list (`moved`
// with -1 or 1; dimmed when there is nowhere to move, see `canMoveBack` and
// `canMoveForward`) and a button taking it out of the list (`removed`).
// With `iconSource`, an image (a web app's favicon) goes between the check
// box and the fields; with `fallbackIcon`, a glyph takes its place while
// there is no image (none found, or one that doesn't load).
// With `floatable` (a web app's row), a button before the arrows switches
// whether it opens in a floating window (`floating`, highlighted when on;
// `floatingToggled` on click).
// With `browser`, it is the default browser's engine instead: `label` in
// place of the fields, and no remove button (the arrows move right into its
// place).
//
// A field works like PathRow's: clicking it emits `editRequested` with its
// name ("name" or "url") and the owner sets `editing` to that name (as it
// does for Enter on the row); Enter in the field emits `committed` with the
// field's name and text, Escape emits `cancelled`, and the owner then clears
// `editing` (or leaves it, to have a refused value typed again). Typing that
// ends any other way (`editing` moved or cleared) is committed too. When the
// row is selected, `focusIndex` marks what the keyboard is on: 0 the check
// box, 1 the name, 2 the address, then with `floatable` 3 the floating button
// and 4 the remove button, else 3 the remove button.
Item {
  id: root

  property bool browser: false
  property string label: ""
  property string name: ""
  property string url: ""
  property string iconSource: ""
  // The glyph shown in the image's place when there is none, "" for no icon
  // at all.
  property string fallbackIcon: ""
  property bool on: true
  property bool canMoveBack: false
  property bool canMoveForward: false
  property bool selected: false
  property int focusIndex: -1
  // The field being typed in: "name", "url" or "" for none.
  property string editing: ""
  // Whether the row has the floating window button, and whether it is on.
  property bool floatable: false
  property bool floating: false

  signal toggled()
  signal moved(int steps)
  signal removed()
  signal floatingToggled()
  signal editRequested(string field)
  signal committed(string field, string text)
  signal cancelled()
  signal activated()
  // The row wants keyboard focus back to the owner (editing ended).
  signal released()

  // The least it needs: the check box, the fields at some width and the
  // buttons.
  implicitWidth: 12 + 22 + 12 + (siteIcon.visible ? siteIcon.width + 10 : 0) + 160 + 8 + 220 + 12 + buttons.implicitWidth + 12
  implicitHeight: 44

  Rectangle {
    anchors.fill: parent
    radius: Theme.radiusFor(height)
    color: root.selected ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.14) : "transparent"
    border.color: root.selected ? Theme.accentColor : "transparent"
    border.width: 1
  }

  CheckBox {
    id: check
    anchors.left: parent.left
    anchors.leftMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    checked: root.on
    hovered: checkMouse.containsMouse
    focused: root.selected && root.focusIndex === 0

    MouseArea {
      id: checkMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        root.activated()
        root.toggled()
      }
    }
  }

  Item {
    id: siteIcon
    visible: root.iconSource !== "" || root.fallbackIcon !== ""
    anchors.left: check.right
    anchors.leftMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    width: 20
    height: 20
    opacity: root.on ? 1 : 0.5

    Image {
      id: siteImage
      anchors.fill: parent
      sourceSize.width: 40
      sourceSize.height: 40
      source: root.iconSource
      fillMode: Image.PreserveAspectFit
      smooth: true
      asynchronous: true
    }

    ThemedText {
      visible: siteImage.status !== Image.Ready
      anchors.centerIn: parent
      text: root.fallbackIcon
      sizeScale: 1.1
    }
  }

  // The browser's engine: what it is, instead of fields.
  ThemedText {
    visible: root.browser
    anchors.left: check.right
    anchors.leftMargin: 12
    anchors.right: buttons.left
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    text: root.label
    elide: Text.ElideRight
    opacity: root.on ? 1 : 0.5
  }

  EngineField {
    id: nameField
    visible: !root.browser
    anchors.left: siteIcon.visible ? siteIcon.right : check.right
    anchors.leftMargin: siteIcon.visible ? 10 : 12
    width: 160
    field: "name"
    value: root.name
    focusIndex: 1
  }

  EngineField {
    visible: !root.browser
    anchors.left: nameField.right
    anchors.leftMargin: 8
    anchors.right: buttons.left
    anchors.rightMargin: 12
    field: "url"
    value: root.url
    focusIndex: 2
  }

  Row {
    id: buttons
    anchors.right: parent.right
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6

    // Whether the web app opens in a floating window.
    SmallButton {
      visible: root.floatable
      text: "󰖲"
      checked: root.floating
      focused: root.selected && root.focusIndex === 3
      onClicked: root.floatingToggled()
    }

    SmallButton {
      text: "‹"
      enabled: root.canMoveBack
      onClicked: root.moved(-1)
    }

    SmallButton {
      text: "›"
      enabled: root.canMoveForward
      onClicked: root.moved(1)
    }

    // The remove button; the browser's row has none, its arrows against the
    // right edge in its place.
    SmallButton {
      visible: !root.browser
      text: "󰆴"
      focused: root.selected && root.focusIndex === (root.floatable ? 4 : 3)
      onClicked: root.removed()
    }
  }

  // A value in a box, typed into when `root.editing` is this field's name.
  component EngineField: Rectangle {
    id: box

    property string field: ""
    property string value: ""
    property int focusIndex: 0
    readonly property bool editing: root.editing === box.field
    // Whether Enter or Escape ended the typing: any other end of it (another
    // field, row or tab, or the panel closing) keeps what was typed.
    property bool settled: false

    anchors.verticalCenter: parent.verticalCenter
    height: 30
    radius: Theme.radiusFor(height)
    color: "transparent"
    border.color: box.editing ? Theme.accentColor : (root.selected && root.focusIndex === box.focusIndex ? Theme.textColor : Theme.outlineColor)
    border.width: !box.editing && root.selected && root.focusIndex === box.focusIndex ? 2 : 1
    opacity: root.on || box.editing ? 1 : 0.5

    onEditingChanged: {
      if (box.editing) {
        box.settled = false
        input.text = box.value
        // A tick later: the field only shows once `editing` has reached its own
        // binding, and a hidden field can't take the keyboard (the first click
        // then only showed it, and it took a second one to type).
        Qt.callLater(() => {
          if (!box?.editing) return
          input.forceActiveFocus()
          input.cursorPosition = input.text.length
        })
      } else {
        if (!box.settled && input.text !== box.value) root.committed(box.field, input.text)
        if (input.activeFocus) {
          input.focus = false
          root.released()
        }
      }
    }

    // Shown when not editing, cut with an ellipsis if too long.
    ThemedText {
      anchors.left: parent.left
      anchors.leftMargin: 10
      anchors.right: parent.right
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      visible: !box.editing
      text: box.value
      color: Theme.accentColor
      elide: Text.ElideRight
      sizeScale: 0.85
    }

    TextInput {
      id: input
      anchors.left: parent.left
      anchors.leftMargin: 10
      anchors.right: parent.right
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      visible: box.editing
      clip: true
      color: Theme.textColor
      selectionColor: Theme.accentColor
      selectedTextColor: Theme.backgroundColor
      font.family: Theme.fontFamily
      font.pixelSize: Math.round(Theme.fontSize() * 0.85)
      font.weight: Theme.fontWeight
      font.letterSpacing: Theme.fontLetterSpacing

      // (A refused value leaves the field open: settled again only when
      // closed.)
      // Enter saves what was typed. Taken here rather than with onAccepted:
      // TextInput passes Enter on to its parent after accepting, and the
      // settings panel would take it as an Enter on the row, opening the field
      // again.
      Keys.onReturnPressed: event => {
        input.submit()
        event.accepted = true
      }
      Keys.onEnterPressed: event => {
        input.submit()
        event.accepted = true
      }

      function submit() {
        box.settled = true
        root.committed(box.field, input.text)
        if (box.editing) box.settled = false
      }
      Keys.onEscapePressed: event => {
        box.settled = true
        root.cancelled()
        event.accepted = true
      }
      // Not row navigation while typing.
      Keys.onUpPressed: event => event.accepted = true
      Keys.onDownPressed: event => event.accepted = true
      Keys.onTabPressed: event => event.accepted = true
    }

    MouseArea {
      anchors.fill: parent
      enabled: !box.editing
      cursorShape: Qt.IBeamCursor
      onClicked: {
        root.activated()
        root.editRequested(box.field)
      }
    }
  }

  // An arrow or the remove button, or the floating window button
  // (highlighted while `checked`).
  component SmallButton: Rectangle {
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
      onClicked: {
        root.activated()
        button.clicked()
      }
    }
  }
}
