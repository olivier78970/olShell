import QtQuick
import Quickshell
import qs.components
import qs.config

// The printer plugin: the print queue on the bar (Printers.qml watches CUPS
// through printers-watch.py), its jobs held, released or cancelled from its
// menu.
PluginBase {
  // Creates the service as soon as the plugin is on (it answers the IPC calls and watches the queue).
  readonly property var started: Printers.jobs

  widgets: ({ printer: button })

  Component {
    id: button

    PrinterButton {}
  }
}
