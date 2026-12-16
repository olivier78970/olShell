import QtQuick
import qs.components
import qs.config

// Icon that opens the settings panel, in the accent color while a user
// plugin has an update waiting (Plugins.updatesAvailable), which a tooltip
// then lists on hover.
Item {
  id: root

  anchors.verticalCenter: parent.verticalCenter
  implicitWidth: icon.implicitWidth
  implicitHeight: icon.height

  BarText {
    id: icon
    anchors.centerIn: parent
    text: "󰒓"
    color: Plugins.updatesAvailable ? Theme.accentColor : Theme.textColor
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      popup.dismiss()
      SettingsPanelState.toggle()
    }
    onEntered: popup.hoverEntered()
    onExited: popup.hoverExited()
  }

  // The user plugins with a newer release: each one's version now and the
  // release it can be updated to, from the settings.
  HoverPopup {
    id: popup
    anchorItem: root
    alignCenter: true
    showWhen: Plugins.updatesAvailable

    PopupTitle {
      text: I18n.tr("settings.plugins.updates.title")
    }

    Repeater {
      model: Object.keys(Plugins.updatable)

      ThemedText {
        required property string modelData
        readonly property string version: String(Plugins.byId[modelData]?.manifest.version ?? "")

        text: I18n.tr("settings.plugins.updates.line", I18n.tr(modelData + ".plugin.name"),
          version === "" || version.startsWith("v") ? version : "v" + version, Plugins.updatable[modelData])
      }
    }

    ThemedText {
      text: I18n.tr("settings.plugins.updates.hint")
      sizeScale: 0.85
      opacity: 0.6
    }
  }
}
