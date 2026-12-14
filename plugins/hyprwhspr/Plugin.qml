import QtQuick
import Quickshell
import qs.components
import qs.config

// The hyprwhspr plugin: a microphone on the bar for hyprwhspr's dictation
// (Hyprwhspr.qml watches its daemon through hyprwhspr-watch.py).
PluginBase {
  // Creates the service as soon as the plugin is on (it answers the IPC calls and watches the daemon).
  readonly property var started: Hyprwhspr.state

  widgets: ({ hyprwhspr: button })

  Component {
    id: button

    HyprwhsprButton {}
  }
}
