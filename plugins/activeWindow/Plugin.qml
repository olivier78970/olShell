import QtQuick
import Quickshell
import qs.components
import qs.config

// The window title plugin: the focused window's icon and title on the bar
// (ActiveWindowWidget.qml), a click running its action.
PluginBase {
  widgets: ({ activeWindow: widget })

  Component {
    id: widget

    ActiveWindowWidget {}
  }
}
