import Quickshell

// What a plugin's Plugin.qml is made from (see docs/plugins.md): what the
// plugin gives the rest of the shell, while its own children (IpcHandlers,
// the LazyLoader of its panel) run as long as the plugin is on.
Scope {
  // The plugin's bar widgets, by widget id (each listed in its manifest's
  // `widgets`): a Component making the widget.
  property var widgets: ({})
  // The States of the plugin's full-screen panels: each a singleton with
  // `visible` that opens through Panels.open(), so opening one closes the
  // others.
  property var panels: []
  // The panel each of the plugin's widgets opens, by widget id: while the
  // widget is disabled its panel can't be opened.
  property var widgetPanels: ({})
  // Settings rows the manifest can't describe, made here so they can change
  // with the plugin's state: SettingsPages.rows' format, plus `after` (the
  // key of the row to go after), and for a text row (kind "path") holding no
  // setting `submit(text)` (what Enter does; the field shows empty), for an
  // "action" row `buttonText` and `run()` (what its button does), and
  // `enabled()` with `disabledReason` (the tooltip while it returns false).
  // `settings`, a list of setting keys, puts them in the page's Reset when no
  // row is named after them (a list edited by such rows).
  property var settingsRows: []
  // The pages of the plugin's clock panel tabs (each listed in its
  // manifest's `clockTabs`), by tab id: a Component making the page, an Item
  // as wide as the panel that sets its own implicitHeight.
  property var clockTabs: ({})
}
