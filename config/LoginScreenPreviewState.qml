pragma Singleton

import Quickshell

// The login screen preview as a panel (services/LoginScreen.qml runs the
// greeter, modules/LoginScreen/LoginScreenPreviewPanel.qml its backdrop):
// it opens through Panels.open() like the others, so the settings panel goes
// away first and opening another panel closes it. Opened from the settings,
// it hides them only for its time (kept built, SettingsPanelState.resuming),
// and closing it (Escape, a click outside, the greeter's window closed, a
// keybinding say) brings them back as they were; another panel opening closes
// it without bringing them back.
Singleton {
  id: root

  property bool visible: false
  // The theme shown (a folder of SDDM's theme folder).
  property string theme: ""
  // Whether the settings panel was hidden for it, to bring back.
  property bool fromSettings: false

  // Shows theme `id`, in place of the one shown if it's open.
  function open(id) {
    root.theme = id
    if (!root.visible) {
      root.fromSettings = SettingsPanelState.visible
      if (root.fromSettings) SettingsPanelState.resuming = true
    }
    Panels.open(root, () => root.visible = true)
  }

  // Closes it, bringing back the settings panel it was opened from.
  function close() {
    if (!root.visible) return
    const back = root.fromSettings
    root.fromSettings = false
    root.visible = false
    if (back) Panels.open(SettingsPanelState, () => SettingsPanelState.visible = true)
  }

  // Closes it, or shows the last theme shown again.
  function toggle() {
    if (Panels.cancel(root)) return
    if (root.visible) root.close()
    else if (root.theme !== "") root.open(root.theme)
  }

  // Closed by another panel opening (not by close()): the settings panel
  // stays closed, and isn't kept built any longer.
  onVisibleChanged: {
    if (root.visible || !root.fromSettings) return
    root.fromSettings = false
    SettingsPanelState.resuming = false
  }
}
