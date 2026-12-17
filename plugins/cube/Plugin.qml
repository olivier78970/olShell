import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// The workspace cube plugin: a full-screen panel showing each workspace on a
// face of a 3D cube (a prism when there are more than four), with its
// windows' pictures over its wallpaper, to turn and pick one from, and a bar
// button opening it, and the cube turning on workspace switches made
// through the shell (CubeSwitch.qml, with the setting cube.animateSwitch).
// The panel (CubePanel.qml) is built only while it is open; its `cube` IPC
// target lives here, so it answers while it isn't.
PluginBase {
  widgets: ({ cube: button })
  panels: [CubeState]
  widgetPanels: ({ cube: CubeState })

  Component {
    id: button

    CubeButton {}
  }

  IpcHandler {
    target: "cube"
    enabled: Plugins.enabled("cube")

    // Opens or closes the cube.
    function toggle(): void {
      CubeState.toggle()
    }
  }

  // Keeps the panel a moment after it closes, so it can animate away, and a
  // little longer, so it has emptied its faces before it is destroyed (see
  // CubePanel's Repeater3D).
  Linger {
    id: linger
    when: CubeState.visible
    interval: Theme.animationDuration + 200
  }

  LazyLoader {
    active: linger.active && Plugins.enabled("cube")

    CubePanel {}
  }

  // The live preview beside the settings panel while the cube's page shows.
  CubePreview {}

  // The switching animation, there while it is wanted (and until one
  // playing ends, so its window is never destroyed with its faces built).
  LazyLoader {
    id: switcher
    active: (Plugins.enabled("cube") && Settings.pluginValue("cube.animateSwitch") === true)
      || CubeState.switching

    CubeSwitch {}
  }
}
