import QtQuick
import Quickshell.Services.SystemTray
import qs.components
import qs.config

// Row of system tray icons (a column on a side bar), one per registered tray
// application, except the ones in Apps.hiddenTrayItems.
BarStack {
  id: root

  // The tray icons shown, without the hidden ones.
  readonly property var items: SystemTray.items.values.filter(item => !Apps.hiddenTrayItems.includes(item.id))
  // With no icon to show, the slot hides, and the divider next to it with it.
  readonly property bool present: root.items.length > 0

  anchors.verticalCenter: parent.verticalCenter
  gap: 15
  stackGap: 12

  Repeater {
    model: root.items
    TrayItem {}
  }
}
