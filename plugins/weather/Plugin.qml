import QtQuick
import Quickshell
import qs.components
import qs.config

// The weather plugin: the clock panel's Weather tab (WeatherTab.qml), from
// Open-Meteo (Weather.qml, which also answers the `weather` IPC calls).
PluginBase {
  // Creates the weather service as soon as the plugin is on, so it fetches
  // and answers its IPC calls before the clock panel is first opened.
  readonly property var started: Weather.active

  clockTabs: ({ weather: page })

  Component {
    id: page

    WeatherTab {}
  }
}
