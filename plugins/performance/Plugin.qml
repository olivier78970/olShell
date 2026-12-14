import QtQuick
import Quickshell
import qs.components
import qs.config

// The performance plugin: the clock panel's Performance tab (PerformanceTab.qml),
// the processor, memory, storage and network from the shell's SystemStats.
PluginBase {
  clockTabs: ({ performance: page })

  Component {
    id: page

    PerformanceTab {}
  }
}
