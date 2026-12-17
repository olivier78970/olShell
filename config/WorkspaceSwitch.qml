pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Where the shell's own workspace switches go (the workspaces IPC target,
// which the workspace shortcuts call, and the bar's workspaces widget), so
// a plugin can play them its own way: the workspace cube turns to the
// workspace. Without one, a switch is a plain Hyprland one.
Singleton {
  id: root

  // A function(id) a plugin sets to take a switch over: it returns true
  // when it switches to workspace `id` itself, false to leave it to a plain
  // switch. The plugin clears it (back to null) when it goes.
  property var handler: null

  // Goes to workspace `id`, through the plugin's handler if there is one.
  function focus(id) {
    if (id <= 0) return
    if (root.handler && root.handler(id) === true) return
    Hyprland.dispatch("hl.dsp.focus({workspace=" + id + "})")
  }
}
