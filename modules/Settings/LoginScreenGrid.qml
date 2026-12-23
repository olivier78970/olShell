import QtQuick
import qs.components
import qs.config
import qs.services

// The login screen's themes as a grid of their screenshots, for the settings'
// Login screen category: a click picks one (LoginScreen.picked), outlined in
// the accent color, and the eye button in a screenshot's corner previews that
// theme in a window. The picked theme, when it isn't the one in use (which
// carries a badge), has an Apply button in the badge's corner, making it the
// login screen's (the administrator password is asked, with an hourglass
// meanwhile), as long as the check found no problem with it (see
// services/LoginScreen.qml). The user's own themes are among them: one in
// use whose installed copy is older has an Update button instead of its
// badge, and the others a remove button, which deletes the theme once the
// administrator password is given (see LoginScreen.remove()). Under the grid, what the check found of the
// picked theme: why it wouldn't show at login, then its QML errors and
// warnings.
Item {
  id: root

  // Whether the panel's keys are on this row (←/→ then move the pick).
  property bool selected: false

  // Clicked: the panel puts its keys on this row.
  signal activated()

  // The fewest cards on a line, and the usual width of one: the row asks the
  // panel for that much room.
  readonly property int minColumns: 3
  readonly property real usualCardWidth: 200
  // The size of a card: the picture at 16:9, its name under it. Narrower than
  // usual when the room given (a small screen, a width rounded down) wouldn't
  // hold the fewest cards on a line.
  readonly property real cardWidth: Math.max(1, Math.min(root.usualCardWidth, Math.floor((root.width - (root.minColumns - 1) * root.spacing) / root.minColumns)))
  readonly property real pictureHeight: Math.round(root.cardWidth * 9 / 16)
  readonly property real spacing: 12

  // Why the check found a theme wouldn't show at login, in words.
  function reasonText(reason) {
    const keys = { "no-main": "noMain", "no-greeter": "noGreeter", "fallback": "fallback", "crashed": "crashed" }
    return I18n.tr("settings.loginScreen.reason." + (keys[reason] ?? "unknown"))
  }

  // The picked theme, and what the check found of it (undefined while it is
  // being checked).
  readonly property var shownTheme: LoginScreen.themeOf(LoginScreen.selected)
  readonly property var shownCheck: LoginScreen.checks[LoginScreen.selected]

  implicitWidth: root.minColumns * root.usualCardWidth + (root.minColumns - 1) * root.spacing
  implicitHeight: hint.implicitHeight + 10 + grid.implicitHeight + (report.visible ? 16 + report.implicitHeight : 0)

  ThemedText {
    id: hint
    anchors.left: parent.left
    anchors.right: parent.right
    text: LoginScreen.themes.length > 0 ? I18n.tr("settings.loginScreen.hint") : I18n.tr("settings.loginScreen.none")
    sizeScale: 0.85
    color: Theme.separatorColor
    wrapMode: Text.WordWrap
  }

  Flow {
    id: grid
    anchors.top: hint.bottom
    anchors.topMargin: 10
    anchors.left: parent.left
    anchors.right: parent.right
    spacing: root.spacing

    Repeater {
      model: LoginScreen.themes

      Rectangle {
        id: card

        required property var modelData
        readonly property bool picked: LoginScreen.selected === card.modelData.id
        readonly property bool inUse: LoginScreen.current === card.modelData.id

        width: root.cardWidth
        height: root.pictureHeight + name.implicitHeight + 20
        radius: Theme.radiusFor(30)
        color: mouse.containsMouse ? Qt.lighter(Theme.pillColor, 1.15) : Theme.pillColor
        border.color: card.picked ? Theme.accentColor : Theme.outlineColor
        border.width: card.picked ? (root.selected ? 3 : 2) : 1

        // The screenshot, or the theme's name alone when it has none.
        Item {
          id: picture
          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.margins: 6
          height: root.pictureHeight - 6
          clip: true

          Image {
            anchors.fill: parent
            source: card.modelData.screenshot !== "" ? "file://" + card.modelData.screenshot : ""
            sourceSize.width: 2 * root.usualCardWidth
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
          }

          ThemedText {
            visible: card.modelData.screenshot === ""
            anchors.centerIn: parent
            text: "󰍂"
            sizeScale: 2.4
            color: Theme.separatorColor
          }

          // The badge of the theme in use (its Update button in its place).
          Rectangle {
            visible: card.inUse && !LoginScreen.canApply(card.modelData.id)
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 6
            width: badge.implicitWidth + 12
            height: badge.implicitHeight + 4
            radius: Theme.radiusFor(height)
            color: Theme.accentColor

            ThemedText {
              id: badge
              anchors.centerIn: parent
              text: I18n.tr("settings.loginScreen.inUseBadge")
              sizeScale: 0.75
              color: Theme.backgroundColor
            }
          }
        }

        ThemedText {
          id: name
          anchors.top: picture.bottom
          anchors.topMargin: 6
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: 8
          anchors.rightMargin: 8
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
          text: card.modelData.name
          sizeScale: 0.85
          color: card.picked ? Theme.accentColor : Theme.textColor
        }

        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            LoginScreen.picked = card.modelData.id
            root.activated()
          }
        }

        // The preview button, over the screenshot's top right corner (after
        // the card's own area, so it gets its clicks).
        Rectangle {
          anchors.top: parent.top
          anchors.right: parent.right
          anchors.margins: 12
          width: 30
          height: 30
          radius: Theme.radiusFor(height)
          color: previewMouse.containsMouse ? Theme.accentColor : Qt.rgba(Theme.backgroundColor.r, Theme.backgroundColor.g, Theme.backgroundColor.b, 0.8)
          border.color: Theme.outlineColor
          border.width: 1

          ThemedText {
            anchors.centerIn: parent
            text: "󰈈"
            color: previewMouse.containsMouse ? Theme.backgroundColor : Theme.textColor
          }

          MouseArea {
            id: previewMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: LoginScreen.preview(card.modelData.id)
          }
        }

        // The Apply button, over the screenshot's top left corner where the
        // theme in use has its badge, on the picked theme only (an hourglass
        // while the password is asked).
        Rectangle {
          visible: card.picked && LoginScreen.canApply(card.modelData.id)
          anchors.left: picture.left
          anchors.top: picture.top
          anchors.margins: 6
          width: applyText.implicitWidth + 12
          height: applyText.implicitHeight + 4
          radius: Theme.radiusFor(height)
          color: applyMouse.containsMouse && !LoginScreen.applying ? Qt.lighter(Theme.accentColor, 1.15) : Theme.accentColor

          ThemedText {
            id: applyText
            anchors.centerIn: parent
            text: LoginScreen.applying ? "󰔟" : I18n.tr(card.inUse ? "settings.loginScreen.updateButton" : "settings.loginScreen.applyButton")
            sizeScale: 0.75
            color: Theme.backgroundColor
          }

          MouseArea {
            id: applyMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: !LoginScreen.applying
            cursorShape: Qt.PointingHandCursor
            onClicked: LoginScreen.apply(card.modelData.id)
          }
        }

        // The remove button, over the screenshot's bottom right corner, on the
        // user's own themes but the one in use: the administrator password it
        // asks for is the confirmation.
        Rectangle {
          visible: LoginScreen.canRemove(card.modelData.id)
          anchors.right: picture.right
          anchors.bottom: picture.bottom
          anchors.margins: 6
          width: 30
          height: 30
          radius: Theme.radiusFor(height)
          color: removeMouse.containsMouse ? Theme.warningColor : Qt.rgba(Theme.backgroundColor.r, Theme.backgroundColor.g, Theme.backgroundColor.b, 0.8)
          border.color: Theme.outlineColor
          border.width: 1

          ThemedText {
            anchors.centerIn: parent
            text: "󰩺"
            color: removeMouse.containsMouse ? Theme.backgroundColor : Theme.textColor
          }

          MouseArea {
            id: removeMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: !LoginScreen.applying
            cursorShape: Qt.PointingHandCursor
            onClicked: LoginScreen.remove(card.modelData.id)
          }
        }
      }
    }
  }

  // What the check found of the picked theme: why it wouldn't show at login,
  // then its errors and warnings, one a line (or that it found none).
  Column {
    id: report
    visible: root.shownTheme !== null
    anchors.top: grid.bottom
    anchors.topMargin: 16
    anchors.left: parent.left
    anchors.right: parent.right
    spacing: 6

    ThemedText {
      width: parent.width
      wrapMode: Text.WordWrap
      sizeScale: 0.85
      text: root.shownTheme === null ? ""
        : root.shownCheck === undefined ? I18n.tr("settings.loginScreen.checking", root.shownTheme.name)
        : root.shownCheck.problem !== null ? I18n.tr("settings.loginScreen.refused", root.shownTheme.name, root.reasonText(root.shownCheck.problem))
        : root.shownCheck.errors.length + root.shownCheck.warnings.length === 0 ? I18n.tr("settings.loginScreen.clean", root.shownTheme.name)
        : I18n.tr("settings.loginScreen.found", root.shownTheme.name, root.shownCheck.errors.length, root.shownCheck.warnings.length)
      color: root.shownCheck?.problem ? Theme.warningColor : Theme.separatorColor
    }

    Repeater {
      model: root.shownCheck === undefined ? []
        : root.shownCheck.errors.map(text => ({ error: true, text: text }))
          .concat(root.shownCheck.warnings.map(text => ({ error: false, text: text })))

      Row {
        required property var modelData
        width: report.width
        spacing: 8

        ThemedText {
          id: mark
          text: parent.modelData.error ? "󰅚" : "󰀪"
          sizeScale: 0.85
          color: parent.modelData.error ? Theme.warningColor : Theme.separatorColor
        }

        ThemedText {
          width: parent.width - mark.width - parent.spacing
          wrapMode: Text.WrapAnywhere
          sizeScale: 0.8
          font.family: Settings.monoFontFamily
          text: parent.modelData.text
          color: parent.modelData.error ? Theme.textColor : Theme.separatorColor
        }
      }
    }
  }
}
