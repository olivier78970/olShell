pragma Singleton

import Quickshell
import qs.config
import qs.services

// Shared visibility for the cube overview, so its IPC handler and the bar's
// button toggle the same panel instance, and which workspaces a monitor's
// cube has.
Singleton {
  id: root

  property bool visible: false
  // Whether the panel is built, and so can play its closing animation.
  property bool built: false
  // Whether a workspace switch animation is playing (CubeSwitch), which
  // keeps it loaded until it ends.
  property bool switching: false
  // Opens over the panels, menus and pop-ups already open rather than
  // closing them, so they are still there when the cube closes (see
  // Panels.open and Panels.othersKept).
  readonly property bool keepsOthers: true

  // Asks the built panel to close with its animation (zooming back into a
  // face); it sets `visible` to false once that is done.
  signal leaveRequested()

  // The workspace ids on the faces of monitor `screenName`'s cube, in order:
  // those the bar's workspaces widget shows there, at least four (a cube),
  // with the next ids added when there are fewer.
  function idsFor(screenName) {
    const ids = Settings.workspacesPerMonitor
      ? WorkspaceRules.idsForMonitor(screenName).slice()
      : Array.from({ length: WorkspaceRules.shownCount }, (_, i) => i + 1)
    if (ids.length === 0) ids.push(1)
    while (ids.length < 4) ids.push(ids[ids.length - 1] + 1)
    return ids
  }

  function toggle() {
    // Asked again while it is still waiting to open: cancel that.
    if (Panels.cancel(root)) return
    if (root.visible) {
      if (root.built) root.leaveRequested()
      else root.visible = false
      return
    }
    Panels.open(root, () => root.visible = true)
  }
}
