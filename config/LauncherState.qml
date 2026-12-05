pragma Singleton

import Quickshell
import Quickshell.Io

// Shared visibility for the application launcher, so both the bar's trigger
// widget and the IPC handler can toggle the same panel instance. It also
// remembers the applications last opened from it, across restarts, in
// LauncherState.json: the launcher lists them first (as many as
// Settings.launcherHistory) and selects the latest.
Singleton {
  id: root

  property bool visible: false
  // The tab the next opening shows (one of Settings.choices.launcherTab), in
  // place of the one chosen in the settings; empty for that one.
  property string startTab: ""
  // Whether the launcher opened last shows an icon grid whatever
  // Settings.launcherAppGrid says (the `launcher toggleGrid` IPC call). Set
  // at each opening and kept until the next, so the panel doesn't change
  // while it animates away.
  property bool forceGrid: false
  // The desktop entry ids of the applications (and games) last opened from
  // the launcher, the latest first, at most `maxRecent`.
  readonly property var recentApps: file.adapter.recentApps
  // How many are kept: the most the history setting allows.
  readonly property int maxRecent: Settings.limits.launcherHistory[1]

  // Opens the launcher, as an icon grid with `forceGrid` (else as the
  // settings say), or closes it when it's open.
  function toggle(forceGrid) {
    // Asked again while it is still waiting to open: cancel that.
    if (Panels.cancel(root) || root.visible) {
      root.startTab = ""
      root.visible = false
      return
    }
    root.forceGrid = forceGrid === true
    Panels.open(root, () => root.visible = true)
  }

  // Opens the launcher on `tab`, or closes it when it's open.
  function toggleTab(tab) {
    root.startTab = tab
    root.toggle()
  }

  // Puts an application first in the history (moving it up if it was there).
  function addRecent(id) {
    const recent = file.adapter.recentApps
    if (recent[0] === id) return
    file.adapter.recentApps = [id].concat(recent.filter(other => other !== id)).slice(0, root.maxRecent)
    file.writeAdapter()
  }

  FileView {
    id: file
    path: Paths.launcherState
    // Read synchronously: the launcher can open right after the shell starts.
    blockLoading: true
    // The file only exists once an application has been opened.
    printErrors: false

    JsonAdapter {
      property var recentApps: []
    }
  }
}
