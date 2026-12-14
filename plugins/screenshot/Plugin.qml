import QtQuick
import Quickshell
import qs.components
import qs.config

// The screenshot plugin: a bar button and the `screenshot` IPC calls taking
// screenshots (Screenshot.qml, screenshot.py).
PluginBase {
  // Creates the service as soon as the plugin is on (it answers the IPC calls, which keybindings use).
  readonly property var started: Screenshot.mode

  widgets: ({ screenshot: button })

  Component {
    id: button

    ScreenshotButton {}
  }
}
