pragma Singleton

import Quickshell

// Shared visibility for the settings panel, so the IPC handler (and any
// future bar button) can toggle the same panel instance.
Singleton {
  id: root

  property bool visible: false
  // Set while the panel is hidden only for a moment (to pick a color from the
  // screen): it stays built then (see modules/Settings/SettingsModule.qml),
  // and opens back where it was instead of on its first row.
  property bool resuming: false
  // The category and tab last shown. The panel is built anew each time it
  // opens, so it keeps them here to open on them again.
  property int category: 0
  property int tab: 0
  // The widget picked in the Bar widgets category's Widgets tab: the id of its page.
  property string widgetPage: "widgetWorkspaces"
  // The panel picked in the Panels category's Panels tab: the id of its page.
  property string panelPage: "panelPower"
  // While the panel is open, what it shows, for plugins to follow (a preview
  // beside it): the id of the page whose settings are shown (the picked
  // widget's or panel's on those tabs), "" while closed; the screen it is on
  // and its width, where its left edge stands on that screen, and whether
  // it's drawn in the bar's window (see ModalPanel's hostSlot). Set by the
  // panel.
  property string shownPage: ""
  property string screenName: ""
  property real panelWidth: 0
  property real panelX: 0
  property bool inBar: false

  function toggle() {
    // Asked again while it is still waiting to open: cancel that.
    if (Panels.cancel(root)) return
    if (root.visible) {
      root.visible = false
      return
    }
    Panels.open(root, () => root.visible = true)
  }
}
