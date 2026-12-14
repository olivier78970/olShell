import QtQuick
import Quickshell
import qs.components
import qs.config

// The zoom plugin: the screen zoom (Zoom.qml), its bar button, the OSD
// showing the factor and the shield making it look-only.
PluginBase {
  // Creates the service as soon as the plugin is on (it answers the IPC calls).
  readonly property var started: Zoom.factor

  widgets: ({ zoom: button })

  Component {
    id: button

    ZoomButton {}
  }

  // The zoom factor's OSD, and the surface taking the pointer while a
  // look-only zoom is on.
  LazyLoader {
    active: Settings.widgetEnabled("zoom")

    ZoomOsd {}
  }

  LazyLoader {
    active: Settings.widgetEnabled("zoom")

    ZoomShield {}
  }
}
