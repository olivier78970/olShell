pragma Singleton

import QtQuick
import QtQml.Models
import Quickshell

// Opens the full-screen panels one at a time. They all grab the keyboard, so
// opening one closes the others; and since a panel takes a moment to
// animate away (Theme.animationDuration), the new one waits until every other
// panel has gone, however it was closed (by this, by a click outside it, by
// Escape), so the two never show together. Every panel's State opens through
// open() below.
Singleton {
  id: root

  // How many color pickers (components/ColorPicker.qml) are open. Each is a
  // popup taking the keyboard with a grab of its own, which would end the
  // bar's focus grab and close the panel attached to it (and the picker
  // with it), so the bar pauses its grab meanwhile (see modules/Bar/Bar.qml).
  // Any window shown beside an open panel to be clicked (a plugin's, like
  // the workspace cube's preview beside the settings) counts here too: a
  // click on it would end the grab the same way. A click on the bare screen
  // still closes the panel (the bar's click catcher takes it).
  property int pickersOpen: 0

  // Every panel's State, each with a `visible` property (the power
  // confirmation dialog's included).
  readonly property var all: root.builtIn.concat(Plugins.panels)
  // Whether a panel that leaves the others open is showing (one whose State
  // has `keepsOthers: true`, like the workspace cube's): the panels, menus
  // and pop-ups open when it opened stay open under it, so the bar pauses
  // its focus grab and its click catcher meanwhile (see modules/Bar/Bar.qml).
  readonly property bool othersKept: root.all.some(panel => panel.visible && panel.keepsOthers === true)
  readonly property var builtIn: [
    WallpaperPanelState, ThemePanelState, LauncherState, SettingsPanelState,
    NotificationCenterState, PowerPanelState, ClockPanelState, ShortcutsPanelState,
    AppSwitcherState, NotificationActionsState, ChatAiState,
    PowerMenuState, LoginScreenPreviewState
  ]

  // The panels a bar widget opens, by the widget's id: while the widget is
  // disabled (Settings.widgetEnabled) its panel can't be opened, and one open
  // when it is disabled closes. The plugins' widgets add theirs.
  readonly property var widgetPanels: Object.assign({}, root.builtInWidgetPanels, Plugins.widgetPanels)
  readonly property var builtInWidgetPanels: ({
    wallpaper: WallpaperPanelState, theme: ThemePanelState, launcher: LauncherState,
    notifications: NotificationCenterState, power: PowerPanelState, clock: ClockPanelState,
    shortcuts: ShortcutsPanelState, chatAi: ChatAiState
  })

  // Whether `panel` belongs to a widget that is disabled.
  function disabled(panel) {
    return Object.keys(root.widgetPanels).some(id => root.widgetPanels[id] === panel && !Settings.widgetEnabled(id))
  }

  Connections {
    target: Settings

    function onDisabledWidgetsChanged() {
      for (const panel of root.all) {
        if (panel.visible && root.disabled(panel)) panel.visible = false
      }
    }
  }

  // What shows where on each screen's panels, menus and pop-ups, for the
  // workspace cube to draw them on its faces from its picture of the screen:
  // each bar (its attached panel and its menus) and each panel in a window of
  // its own registers an object with `screenName` and `areas`, a list of
  // { x, y, width, height, radii } in the screen's logical pixels, `radii`
  // being the corners' [topLeft, topRight, bottomLeft, bottomRight].
  property var areaSources: []

  function registerAreas(source) {
    root.areaSources = root.areaSources.concat([source])
  }

  function unregisterAreas(source) {
    root.areaSources = root.areaSources.filter(s => s !== source)
  }

  // The areas the panels, menus and pop-ups shown on screen `screenName`
  // cover (see areaSources).
  function areasOn(screenName) {
    return root.areaSources.filter(source => source.screenName === screenName)
      .reduce((areas, source) => areas.concat(source.areas), [])
  }

  // When each panel (by its place in `all`) last closed, in milliseconds.
  property var closedAt: ({})

  // What to run once the other panels have gone: it sets the panel's own
  // properties and shows it.
  property var pending: null
  // The panel `pending` opens.
  property var pendingPanel: null

  // Notes when a panel closes.
  Instantiator {
    model: root.all

    Connections {
      required property var modelData
      required property int index

      target: modelData

      function onVisibleChanged() {
        if (!modelData.visible) root.closedAt[index] = Date.now()
      }
    }
  }

  // Closes every panel but `panel`, then runs `show` (which makes `panel`
  // visible) once the others have animated away: at once if none was open
  // lately. A later call replaces one still waiting. A panel whose State
  // has `keepsOthers: true` opens at once over the others instead.
  function open(panel, show) {
    if (root.disabled(panel)) return
    if (panel.keepsOthers === true) {
      delay.stop()
      root.pending = null
      root.pendingPanel = null
      show()
      return
    }
    let wait = 0
    root.all.forEach((other, index) => {
      if (other === panel) return
      if (other.visible) other.visible = false
      const closed = root.closedAt[index]
      if (closed !== undefined) wait = Math.max(wait, closed + Theme.animationDuration - Date.now())
    })
    delay.stop()
    root.pendingPanel = null
    if (wait <= 0) {
      root.pending = null
      show()
      return
    }
    root.pending = show
    root.pendingPanel = panel
    delay.interval = wait
    delay.restart()
  }

  // How long after a panel closed a toggle of it still counts as the click
  // that closed it, in milliseconds.
  readonly property int clickWindow: 300

  // Called first by a panel's toggle(), true when there is nothing left to do:
  // - its opening was still waiting for another panel to go, and a second
  //   click on its button cancels that;
  // - it closed a moment ago, the click on its button having been taken by
  //   the bar's click catcher (which closes it on the press) and then
  //   reaching the button too, which would open it again.
  function cancel(panel) {
    if (root.pendingPanel === panel && delay.running) {
      delay.stop()
      root.pending = null
      root.pendingPanel = null
      return true
    }
    const closed = root.closedAt[root.all.indexOf(panel)]
    return closed !== undefined && !panel.visible && Date.now() - closed < root.clickWindow
  }

  Timer {
    id: delay
    onTriggered: {
      const show = root.pending
      root.pending = null
      root.pendingPanel = null
      if (show) show()
    }
  }
}
