import QtQuick
import Quickshell
import qs.components
import qs.config

// The media plugin: the clock panel's Media tab (MediaTab.qml), a card per
// MPRIS player with its controls.
PluginBase {
  clockTabs: ({ media: page })

  Component {
    id: page

    MediaTab {}
  }
}
