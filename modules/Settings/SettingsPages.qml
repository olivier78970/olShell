pragma Singleton

import Quickshell
import qs.config
import qs.services

// What the settings panel is made of that doesn't need the panel itself:
// its categories and pages, the rows holding a setting, and the functions
// putting settings back to those of the current profile. The
// panel is only built while it is open (see SettingsModule.qml), and the
// `settings` IPC calls use these while it isn't.
Singleton {
  id: root

  // The categories, top to bottom in the icon rail. A category with `tabs`
  // shows a tab bar under its name, each tab a page of rows of its own; the
  // others are one page. A row's `category` is the page it's on: the
  // category's id, or its tab's.
  readonly property var categories: [
    { id: "appearanceCategory", icon: "󰏘", label: I18n.tr("settings.category.appearance"), tabs: [
      { id: "appearance", label: I18n.tr("settings.tab.appearance") },
      { id: "blur", label: I18n.tr("settings.tab.blur") },
      { id: "windows", label: I18n.tr("settings.tab.windows") },
      { id: "appOpacity", label: I18n.tr("settings.tab.applications") }
    ] },
    // Animations: the shell's own, and Hyprland's.
    { id: "animationsCategory", icon: "󰗘", label: I18n.tr("settings.category.animations"), tabs: [
      { id: "animations", label: I18n.tr("settings.tab.appearance") },
      { id: "hyprlandAnimations", label: I18n.tr("settings.tab.windows") }
    ] },
    { id: "text", icon: "󰛖", label: I18n.tr("settings.category.text") },
    { id: "bar", icon: "󰍜", label: I18n.tr("settings.category.bar") },
    // Dock: its look and behaviour, then the applications pinned to it.
    { id: "dockCategory", icon: "󱂩", label: I18n.tr("settings.category.dock"), tabs: [
      { id: "dock", label: I18n.tr("settings.tab.appearance") },
      { id: "dockPinned", label: I18n.tr("settings.dockPinned") }
    ] },
    // Bar widgets: the layout, then one tab for the widgets with settings of
    // their own: a dropdown picks the widget (widgetPages), and the rows of
    // its page are listed under it.
    { id: "barWidgets", icon: "󰀻", label: I18n.tr("settings.category.barWidgets"), tabs: [
      { id: "layout", label: I18n.tr("settings.tab.layout") },
      { id: "widgets", label: I18n.tr("settings.tab.widgets") }
    ] },
    // Monitors: where they sit on the desktop, arranged by dragging.
    { id: "monitors", icon: "󰍹", label: I18n.tr("settings.category.monitors") },
    { id: "wallpaper", icon: "󰋩", label: I18n.tr("settings.category.wallpaper") },
    // Theme: what goes for every theme, then a tab for each kind of theme
    // with settings of its own, then the other apps it colors.
    { id: "themeCategory", icon: "󰸌", label: I18n.tr("settings.category.theme"), tabs: [
      { id: "theme", label: I18n.tr("settings.tab.appearance") },
      { id: "matugen", label: I18n.tr("settings.matugen") },
      { id: "themeFixed", label: I18n.tr("settings.theme.fixed") },
      { id: "themeCustom", label: I18n.tr("settings.theme.custom") },
      { id: "themeApps", label: I18n.tr("settings.matugenApps.title") }
    ] },
    { id: "notifications", icon: "󰂚", label: I18n.tr("settings.category.notifications") },
    // OSD: where every popup goes, then a tab for each.
    { id: "osdCategory", icon: "󰕾", label: I18n.tr("settings.category.osd"), tabs: [
      { id: "osd", label: I18n.tr("settings.tab.appearance") },
      { id: "volumeOsd", label: I18n.tr("settings.osd.volume") },
      { id: "lockKeysOsd", label: I18n.tr("settings.osd.lockKeys") }
    ] },
    { id: "lock", icon: "󰌾", label: I18n.tr("settings.category.lock") },
    { id: "launcher", icon: "󰍉", label: I18n.tr("settings.category.launcher") },
    { id: "webApps", icon: "󰖟", label: I18n.tr("settings.category.webApps") },
    { id: "defaultApps", icon: "󰣆", label: I18n.tr("settings.category.defaultApps") },
    { id: "loginScreen", icon: "󰍂", label: I18n.tr("settings.category.loginScreen") },
    // Panels: where each opens, then one tab for the panels with settings of
    // their own: a dropdown picks the panel (panelPages), and the rows of its
    // page are listed under it.
    { id: "panelsCategory", icon: "󰖲", label: I18n.tr("settings.category.panels"), tabs: [
      { id: "panels", label: I18n.tr("settings.tab.placement") },
      { id: "panelOptions", label: I18n.tr("settings.category.panels") }
    ] },
    // Chat AI: the providers, what the AI may reach, then the question history
    // and the status lines.
    { id: "chatAiCategory", icon: "󰭹", label: I18n.tr("settings.category.chatAi"), tabs: [
      { id: "chatAi", label: I18n.tr("settings.chatAiProviders") },
      { id: "chatAiAccess", label: I18n.tr("settings.tab.chatAiAccess") },
      { id: "chatAiHistory", label: I18n.tr("settings.tab.chatAiHistory") }
    ] },
    // Plugins: the bundled plugins (plugins/), then the user's (userPlugins/),
    // with the field installing one; each with a check box turning it on. The
    // User plugins tab stands out while one of them has an update.
    { id: "pluginsCategory", icon: "󰐱", label: I18n.tr("settings.category.plugins"), tabs: [
      { id: "plugins", label: I18n.tr("settings.tab.pluginsBundled") },
      { id: "userPlugins", label: I18n.tr("settings.tab.pluginsUser"), highlight: Plugins.updatesAvailable }
    ] },
    // Profiles: the saved configurations (rows built in SettingsPanel.qml).
    { id: "profiles", icon: "󰆓", label: I18n.tr("settings.category.profiles") },
    { id: "general", icon: "󰒓", label: I18n.tr("settings.category.general") }
  ]

  // The widgets with settings of their own: a page of rows each, picked in the
  // Bar widgets category's Widgets tab (which is not a page of rows itself:
  // it shows the picked widget's).
  readonly property var widgetPages: root.ownWidgetPages.concat(Plugins.widgetPages)
  readonly property var ownWidgetPages: [
    { id: "widgetWorkspaces", label: I18n.tr("settings.category.workspaces") },
    { id: "widgetClock", label: I18n.tr("settings.category.clock") },
    { id: "widgetCpu", label: I18n.tr("settings.widget.cpu") },
    { id: "widgetRam", label: I18n.tr("settings.widget.ram") },
    { id: "widgetDisk", label: I18n.tr("settings.widget.disk") },
    { id: "widgetNetwork", label: I18n.tr("settings.widget.network") },
    { id: "widgetConnection", label: I18n.tr("settings.widget.connection") },
    { id: "widgetBluetooth", label: I18n.tr("settings.widget.bluetooth") },
    { id: "widgetAgent", label: I18n.tr("settings.widget.agent") },
    { id: "widgetVolume", label: I18n.tr("settings.widget.volume") },
  ]

  // The panels with settings of their own: a page of rows each, picked in the
  // Panels category's Panels tab (which is not a page of rows itself: it
  // shows the picked panel's).
  readonly property var panelPages: root.ownPanelPages.concat(Plugins.panelPages)
  readonly property var ownPanelPages: [
    { id: "panelPower", label: I18n.tr("settings.placement.power") },
    { id: "panelSwitcher", label: I18n.tr("settings.placement.switcher") },
    { id: "panelClock", label: I18n.tr("settings.category.clock") }
  ]

  // Every page of rows, by id, in the order of the rail and of the tabs, the
  // widgets' and panels' pages in place of the Widgets and Panels tabs.
  readonly property var pages: root.categories
    .reduce((pages, category) => pages.concat(category.tabs ? category.tabs.map(tab => tab.id) : [category.id]), [])
    .filter(id => id !== "widgets" && id !== "panelOptions")
    .concat(root.widgetPages.map(page => page.id))
    .concat(root.panelPages.map(page => page.id))

  // Where page `pageId` is, as the names leading to it: its category, its
  // tab, then the widget or panel it's the page of ([] for no such page).
  function locationOf(pageId) {
    const widget = root.widgetPages.find(page => page.id === pageId)
    const panel = root.panelPages.find(page => page.id === pageId)
    const tabId = widget ? "widgets" : panel ? "panelOptions" : pageId
    for (const category of root.categories) {
      if (category.id === tabId) return [category.label]
      const tab = (category.tabs ?? []).find(candidate => candidate.id === tabId)
      if (tab) return [category.label, tab.label].concat(widget ? [widget.label] : panel ? [panel.label] : [])
    }
    return []
  }

  // `text` in lower case and without its accents, so a search for "theme"
  // finds "Thème".
  function fold(text) {
    return String(text ?? "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "")
  }

  // The settings panel's search: a row opening its page for each row of
  // every page holding every word of `query` in its name, tooltip, check
  // boxes, key or the names of its page, in the order of the pages (the page
  // opens on that row, `goToKey`). A page whose names hold them all also
  // gets a row opening it, first (for the pages of lists, like the profiles,
  // which aren't searched row by row). The first row of each page is titled
  // with where that page is. [] for an empty query.
  function search(query) {
    const words = root.fold(query).split(/\s+/).filter(word => word !== "")
    if (words.length === 0) return []
    const holdsAll = text => {
      const folded = root.fold(text)
      return words.every(word => folded.includes(word))
    }
    let found = []
    for (const pageId of root.pages) {
      const where = root.locationOf(pageId)
      const place = where.join(" ")
      const matching = root.rows.filter(row => row.category === pageId && (row.available?.() ?? true)
        && holdsAll([row.label, row.tooltip, row.key, place].concat((row.toggles ?? []).map(toggle => toggle.text)).join(" ")))
      const opener = holdsAll(place) ? [{ key: "goto:" + pageId, category: pageId, kind: "action", goTo: pageId, label: I18n.tr("settings.search.page") }] : []
      const jumps = matching.map(row => ({ key: "goto:" + row.key, category: pageId, kind: "action", goTo: pageId, goToKey: row.key, label: row.label || where[where.length - 1] }))
      found = found.concat(opener.concat(jumps).map((row, index) => Object.assign(row, { title: index === 0 ? where.join("  ›  ") : "" })))
    }
    return found
  }

  // The rows of every category that hold a setting of their own, top to
  // bottom (the panel adds its engine, added-app and defaults rows). Sliders
  // take their range from Settings.limits. The plugins that are on add their
  // own (Plugins.settingsRows), and the Plugins page has a row per plugin.
  readonly property var rows: root.ownRows.concat(Plugins.settingsRows).concat(root.pluginRows)

  // The Plugins pages: a check box per plugin found, turning it on or off
  // (the setting "plugin:<id>"), with what it adds under its name (bar
  // widget, panel, clock tab), and its description and any problem in the
  // tooltip. A user plugin (from userPlugins/) has a Remove icon beside its
  // check box (also the Delete key), clicked twice: the first asks, and the
  // subtitle says what the second does (Plugins.remove()); and while its
  // repository has a newer release, an "Update to <release>" button before
  // that (Plugins.update()), the subtitle saying while it updates. The bundled ones
  // are on the Bundled tab, the user's on the User plugins tab, under the
  // field installing one.
  readonly property var bundledPlugins: root.sortedPlugins.filter(plugin => plugin.folder !== "userPlugins")
  readonly property var userPlugins: root.sortedPlugins.filter(plugin => plugin.folder === "userPlugins")
  readonly property var pluginRows: (root.bundledPlugins.length === 0
    ? [{ key: "pluginsNone", category: "plugins", kind: "action", label: I18n.tr("settings.plugins.none") }]
    : root.bundledPlugins.map(plugin => root.pluginRowOf(plugin)))
    .concat(root.pluginInstallRows)
    .concat(root.userPlugins.length === 0 ? [] : [root.pluginUpdateCheckRow])
    .concat(root.userPlugins.length === 0
      ? [{ key: "userPluginsNone", category: "userPlugins", kind: "action", label: I18n.tr("settings.plugins.userNone") }]
      : root.userPlugins.map(plugin => root.pluginRowOf(plugin)))

  // The plugins in the order of what they add, by the first of their types
  // (bar widgets, panels, clock tabs, then services, as Plugins.typesOf()
  // lists them), and by name within a type.
  readonly property var pluginTypeOrder: ["widget", "panel", "clockTab", "service"]
  readonly property var sortedPlugins: Plugins.found.slice().sort((a, b) => {
    const type = root.pluginTypeOrder.indexOf(Plugins.typesOf(a)[0]) - root.pluginTypeOrder.indexOf(Plugins.typesOf(b)[0])
    return type !== 0 ? type : I18n.tr(a.id + ".plugin.name").localeCompare(I18n.tr(b.id + ".plugin.name"))
  })

  // Above the plugins: a field taking a git URL or a plugin's folder, then
  // while one waits, a row asking to confirm (a plugin's code runs with the
  // user's rights), and what went wrong with the last one (Plugins.install()).
  readonly property var pluginInstallRows: [{
    key: "pluginInstall",
    category: "userPlugins",
    kind: "path",
    browse: "folder",
    label: I18n.tr("settings.plugins.install"),
    tooltip: I18n.tr("settings.plugins.install.tooltip"),
    placeholder: Plugins.installing !== "" ? I18n.tr("settings.plugins.install.running", Plugins.installing) : I18n.tr("settings.plugins.install.placeholder"),
    enabled: () => Plugins.installing === "",
    submit: text => Plugins.askInstall(text)
  }].concat(Plugins.installAsked !== "" ? [{
    key: "pluginInstallConfirm",
    category: "userPlugins",
    kind: "action",
    label: I18n.tr("settings.plugins.install.confirm", Plugins.installAsked),
    buttonText: I18n.tr("settings.plugins.install.button"),
    run: () => Plugins.install(Plugins.installAsked)
  }] : []).concat(Plugins.installError !== "" ? [{
    key: "pluginInstallError",
    category: "userPlugins",
    kind: "action",
    label: I18n.tr("settings.plugins.install.error", Plugins.installError)
  }] : [])

  // Above the user plugins: a button looking for newer releases now
  // (Plugins.checkUpdates(); the shell also does every three hours), saying
  // while it looks, then how many updates it found.
  readonly property var pluginUpdateCheckRow: ({
    key: "pluginUpdateCheck",
    category: "userPlugins",
    kind: "action",
    label: Plugins.checkingUpdates ? I18n.tr("settings.plugins.updateCheck.running")
      : !Plugins.updatesChecked ? I18n.tr("settings.plugins.updateCheck")
      : Plugins.updatesAvailable ? I18n.tr("settings.plugins.updateCheck.found", Object.keys(Plugins.updatable).length)
      : I18n.tr("settings.plugins.updateCheck.none"),
    buttonText: I18n.tr("settings.plugins.updateCheck.button"),
    enabled: () => !Plugins.checkingUpdates && Plugins.updating === "",
    run: () => Plugins.checkUpdates()
  })

  function pluginRowOf(plugin) {
    const id = plugin.id
    const error = Plugins.errorOf(id)
    const types = Plugins.typesOf(plugin).map(type => I18n.tr("settings.plugins.type." + type)).join("  ·  ")
    const row = {
      key: "plugin:" + id + "Row",
      category: plugin.folder === "userPlugins" ? "userPlugins" : "plugins",
      kind: "toggles",
      checkBoxes: true,
      label: I18n.tr(id + ".plugin.name"),
      tooltip: error !== "" ? I18n.tr("settings.plugins.error", error) : I18n.tr(id + ".plugin.description"),
      subtitle: types,
      toggles: [{ key: "plugin:" + id, text: "" }]
    }
    if (plugin.folder !== "userPlugins") return row
    // A user plugin's name has its version beside it, written as its release
    // tags are (v1.2.0), from its plugin.json.
    const version = String(plugin.manifest.version ?? "").trim()
    return Object.assign(row, {
      label: version === "" ? row.label : row.label + "  " + (version.startsWith("v") ? version : "v" + version),
      // The name opens the plugin's repository in the browser.
      labelLink: plugin.repository ?? "",
      subtitle: () => Plugins.removing === id ? I18n.tr("settings.plugins.remove.running")
        : Plugins.removeAsked === id ? I18n.tr("settings.plugins.remove.confirm")
        : Plugins.removeErrors[id] ? I18n.tr("settings.plugins.remove.error", Plugins.removeErrors[id])
        : Plugins.updating === id ? I18n.tr("settings.plugins.update.running", Plugins.updatable[id] ?? "")
        : Plugins.updateErrors[id] ? I18n.tr("settings.plugins.update.error", Plugins.updateErrors[id]) : types,
      // Beside the Remove icon, while its repository has a newer release
      // (Plugins.updatable): a button updating it to that release.
      extraIcon: () => Plugins.updatable[id] !== undefined ? "󰚰" : "",
      extraLabel: () => Plugins.updatable[id] !== undefined ? I18n.tr("settings.plugins.update.button", Plugins.updatable[id]) : "",
      extraEnabled: () => Plugins.updating === "" && Plugins.removing === "",
      extra: () => Plugins.update(id),
      // The web apps' remove glyph, highlighted while it waits for the confirmation.
      actionIcon: "󰆴",
      actionHighlight: () => Plugins.removeAsked === id,
      actionEnabled: () => Plugins.removing === "",
      action: () => Plugins.removeAsked === id ? Plugins.remove(id) : Plugins.askRemove(id)
    })
  }

  readonly property var ownRows: [
    { key: "radius", category: "appearance", kind: "slider", label: I18n.tr("settings.radius"), step: 1, format: v => v + " px" },
    { key: "language", category: "general", kind: "choice", label: I18n.tr("settings.language") },
    { key: "opacity", category: "appearance", kind: "slider", label: I18n.tr("settings.opacity"), step: 0.05, format: v => Math.round(v * 100) + " %" },
    { key: "spacing", category: "appearance", kind: "slider", label: I18n.tr("settings.spacing"), step: 1, format: v => v + " px" },
    { key: "barAllMonitorsRow", category: "bar", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.barAllMonitors"), toggles: [
      { key: "barAllMonitors", text: "" }
    ] },
    { key: "barMonitor", category: "bar", kind: "dropdown", label: I18n.tr("settings.barMonitor") },
    { key: "barAutoHideRow", category: "bar", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.barAutoHide"), toggles: [
      { key: "barAutoHide", text: "" }
    ] },
    { key: "barAutoHideDelay", category: "bar", kind: "slider", label: I18n.tr("settings.barAutoHideDelay"), step: 50, format: v => v + " ms" },
    { key: "barPosition", category: "bar", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.barPosition") },
    { key: "barHeight", category: "bar", kind: "slider", label: I18n.tr("settings.barHeight"), step: 1, format: v => v + " px" },
    { key: "barMarginTop", category: "bar", kind: "slider", label: I18n.tr("settings.barMarginTop"), step: 1, format: v => v + " px" },
    { key: "barMarginBottom", category: "bar", kind: "slider", label: I18n.tr("settings.barMarginBottom"), step: 1, format: v => v + " px" },
    { key: "barMarginLeft", category: "bar", kind: "slider", label: I18n.tr("settings.barMarginLeft"), step: 5, format: v => v + " px" },
    { key: "barMarginRight", category: "bar", kind: "slider", label: I18n.tr("settings.barMarginRight"), step: 5, format: v => v + " px" },
    { key: "dockRow", category: "dock", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.dock"), toggles: [
      { key: "dock", text: "" }
    ] },
    { key: "dockLauncherRow", category: "dock", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.dockLauncher"), toggles: [
      { key: "dockLauncher", text: "" }
    ] },
    { key: "dockOverWindowsRow", category: "dock", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.dockOverWindows"), toggles: [
      { key: "dockOverWindows", text: "" }
    ] },
    { key: "dockAutoHideRow", category: "dock", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.dockAutoHide"), toggles: [
      { key: "dockAutoHide", text: "" }
    ] },
    { key: "dockHoverHighlightRow", category: "dock", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.dockHoverHighlight"), toggles: [
      { key: "dockHoverHighlight", text: "" }
    ] },
    { key: "dockMonitors", category: "dock", kind: "buttons", label: I18n.tr("settings.dockMonitors") },
    { key: "dockApps", category: "dock", kind: "buttons", label: I18n.tr("settings.dockApps") },
    { key: "dockSize", category: "dock", kind: "buttons", label: I18n.tr("settings.dockSize") },
    { key: "dockPosition", category: "dock", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.dockPosition") },
    { key: "dockAutoHideDelay", category: "dock", kind: "slider", label: I18n.tr("settings.barAutoHideDelay"), step: 50, format: v => v + " ms" },
    { key: "dockIconSize", category: "dock", kind: "slider", label: I18n.tr("settings.dockIconSize"), step: 4, format: v => v + " px" },
    { key: "dockHoverZoom", category: "dock", kind: "slider", label: I18n.tr("settings.dockHoverZoom"), tooltip: I18n.tr("settings.dockHoverZoom.tooltip"), step: 10, format: v => v === 100 ? I18n.tr("settings.dockHoverZoom.off") : v + " %" },
    { key: "dockSpacing", category: "dock", kind: "slider", same: "dockSpacingSame", sameText: I18n.tr("settings.dockSpacingSame"), label: I18n.tr("settings.dockSpacing"), step: 1, format: v => v + " px" },
    { key: "dockMarginTop", category: "dock", kind: "slider", label: I18n.tr("settings.dockMarginTop"), step: 1, format: v => v + " px" },
    { key: "dockMarginBottom", category: "dock", kind: "slider", label: I18n.tr("settings.dockMarginBottom"), step: 1, format: v => v + " px" },
    { key: "dockMarginLeft", category: "dock", kind: "slider", label: I18n.tr("settings.dockMarginLeft"), step: 5, format: v => v + " px" },
    { key: "dockMarginRight", category: "dock", kind: "slider", label: I18n.tr("settings.dockMarginRight"), step: 5, format: v => v + " px" },
    { key: "widgetPick", category: "widgets", kind: "dropdown", label: I18n.tr("settings.widgetPick") },
    { key: "workspaceCount", category: "widgetWorkspaces", kind: "slider", settings: ["workspaceCountByMonitor"], label: I18n.tr("settings.workspaceCount"), tooltip: I18n.tr("settings.workspaceCount.tooltip"), step: 1, format: v => String(v) },
    { key: "workspaceCountFromHyprlandRow", category: "widgetWorkspaces", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.workspaceCountFromHyprland"), toggles: [
      { key: "workspaceCountFromHyprland", text: "" }
    ] },
    { key: "workspacesPerMonitorRow", category: "widgetWorkspaces", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.workspacesPerMonitor"), toggles: [
      { key: "workspacesPerMonitor", text: "" }
    ] },
    { key: "barStyle", category: "bar", kind: "buttons", label: I18n.tr("settings.barStyle") },
    { key: "barRadius", category: "bar", kind: "slider", same: "barRadiusSame", sameText: I18n.tr("settings.barRadiusSame"), label: I18n.tr("settings.barRadius"), step: 1, format: v => v + " px" },
    { key: "borderWidth", category: "appearance", kind: "slider", label: I18n.tr("settings.borderWidth"), step: 1, format: v => v + " px" },
    { key: "borderOpaqueRow", category: "appearance", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.borderOpaque"), toggles: [
      { key: "borderOpaque", text: "" }
    ] },
    { key: "blurRow", category: "blur", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.blur"), toggles: [
      { key: "blur", text: "" }
    ] },
    { key: "blurSize", category: "blur", kind: "slider", label: I18n.tr("settings.blurSize"), step: 1, format: v => v + " px" },
    { key: "blurPasses", category: "blur", kind: "slider", label: I18n.tr("settings.blurPasses"), step: 1, format: v => String(v) },
    { key: "blurVibrancy", category: "blur", kind: "slider", label: I18n.tr("settings.blurVibrancy"), step: 0.05, format: v => Math.round(v * 100) + " %" },
    { key: "blurContrast", category: "blur", kind: "slider", label: I18n.tr("settings.blurContrast"), step: 0.05, format: v => Math.round(v * 100) + " %" },
    { key: "blurBrightness", category: "blur", kind: "slider", label: I18n.tr("settings.blurBrightness"), step: 0.05, format: v => Math.round(v * 100) + " %" },
    { key: "blurNoise", category: "blur", kind: "slider", label: I18n.tr("settings.blurNoise"), step: 0.005, format: v => (v * 100).toFixed(1) + " %" },
    { key: "windowBorderWidth", category: "windows", kind: "slider", same: "windowBorderSame", sameText: I18n.tr("settings.windowBorderSame"), title: I18n.tr("settings.windows.synced"), label: I18n.tr("settings.windowBorderWidth"), step: 1, format: v => v + " px" },
    { key: "windowRounding", category: "windows", kind: "slider", same: "windowRoundingSame", sameText: I18n.tr("settings.windowRoundingSame"), label: I18n.tr("settings.windowRounding"), step: 1, format: v => v + " px" },
    { key: "windowGapsIn", category: "windows", kind: "slider", same: "windowGapsInSame", sameText: I18n.tr("settings.windowGapsInSame"), label: I18n.tr("settings.windowGapsIn"), step: 1, format: v => v + " px" },
    { key: "windowGapsOut", category: "windows", kind: "slider", title: I18n.tr("settings.windows.hyprlandOnly"), label: I18n.tr("settings.windowGapsOut"), step: 1, format: v => v + " px" },
    // The windows' opacity when focused and when not, on one line like an
    // app's own (see SettingsPanel's app opacity rows); `settings` are those
    // it holds.
    { key: "windowBorderColorsRow", category: "windows", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.windowBorderColors"), toggles: [
      { key: "windowBorderColors", text: "" }
    ] },
    { key: "windowTitleTabsRow", category: "windows", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.windowTitleTabs"), toggles: [
      { key: "windowTitleTabs", text: "" }
    ] },
    { key: "windowTitleTabPosition", category: "windows", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.windowTitleTabPosition") },
    { key: "windowTitleTabHeight", category: "windows", kind: "slider", label: I18n.tr("settings.windowTitleTabHeight"), step: 1, format: v => v + " px" },
    { key: "windowOpacity", category: "windows", kind: "appOpacity", general: true, settings: ["windowActiveOpacity", "windowInactiveOpacity", "windowActiveOpacitySame", "windowInactiveOpacitySame"], label: I18n.tr("settings.windowOpacity") },
    { key: "windowShadowRow", category: "windows", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.windowShadow"), toggles: [
      { key: "windowShadow", text: "" }
    ] },
    { key: "windowShadowRange", category: "windows", kind: "slider", label: I18n.tr("settings.windowShadowRange"), step: 1, format: v => v + " px" },
    { key: "windowShadowPower", category: "windows", kind: "slider", label: I18n.tr("settings.windowShadowPower"), step: 1, format: v => String(v) },
    { key: "windowShadowOpacity", category: "windows", kind: "slider", label: I18n.tr("settings.windowShadowOpacity"), step: 0.05, format: v => Math.round(v * 100) + " %" },
    { key: "blurXrayRow", category: "blur", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.blurXray"), toggles: [
      { key: "blurXray", text: "" }
    ] },
    { key: "blurVariant", category: "blur", kind: "dropdown", label: I18n.tr("settings.blurVariant"), tooltip: I18n.tr("settings.blurVariant.tooltip") },
    // The acrylic variant's own options, only while it is the one chosen.
    { key: "blurAcrylicAberration", category: "blur", kind: "slider", available: () => Settings.blurVariant === "acrylic", label: I18n.tr("settings.blurAcrylicAberration"), tooltip: I18n.tr("settings.blurAcrylicAberration.tooltip"), step: 0.005, format: v => (v * 100).toFixed(1) + " %" },
    { key: "blurAcrylicBulb", category: "blur", kind: "slider", available: () => Settings.blurVariant === "acrylic", label: I18n.tr("settings.blurAcrylicBulb"), tooltip: I18n.tr("settings.blurAcrylicBulb.tooltip"), step: 4, format: v => v + " px" },
    { key: "blurAcrylicClarity", category: "blur", kind: "slider", available: () => Settings.blurVariant === "acrylic", label: I18n.tr("settings.blurAcrylicClarity"), tooltip: I18n.tr("settings.blurAcrylicClarity.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurAcrylicRefraction", category: "blur", kind: "slider", available: () => Settings.blurVariant === "acrylic", label: I18n.tr("settings.blurAcrylicRefraction"), tooltip: I18n.tr("settings.blurAcrylicRefraction.tooltip"), step: 1, format: v => v + " px" },
    { key: "blurAcrylicTint", category: "blur", kind: "path", swatch: true, available: () => Settings.blurVariant === "acrylic", label: I18n.tr("settings.blurAcrylicTint") },
    { key: "blurAcrylicTintAlpha", category: "blur", kind: "slider", available: () => Settings.blurVariant === "acrylic", label: I18n.tr("settings.blurAcrylicTintAlpha"), tooltip: I18n.tr("settings.blurAcrylicTintAlpha.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    // The other variants' own options, each only while its variant is the one
    // chosen (the glass ones for every variant using them).
    { key: "blurAuroraColor1", category: "blur", kind: "path", swatch: true, available: () => Settings.blurVariant === "aurora", label: I18n.tr("settings.blurAuroraColor1") },
    { key: "blurAuroraColor1Alpha", category: "blur", kind: "slider", available: () => Settings.blurVariant === "aurora", label: I18n.tr("settings.blurAuroraColor1Alpha"), tooltip: I18n.tr("settings.blurAuroraColor1Alpha.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurAuroraColor2", category: "blur", kind: "path", swatch: true, available: () => Settings.blurVariant === "aurora", label: I18n.tr("settings.blurAuroraColor2") },
    { key: "blurAuroraColor2Alpha", category: "blur", kind: "slider", available: () => Settings.blurVariant === "aurora", label: I18n.tr("settings.blurAuroraColor2Alpha"), tooltip: I18n.tr("settings.blurAuroraColor2Alpha.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurAuroraIntensity", category: "blur", kind: "slider", available: () => Settings.blurVariant === "aurora", label: I18n.tr("settings.blurAuroraIntensity"), tooltip: I18n.tr("settings.blurAuroraIntensity.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurAuroraSpeed", category: "blur", kind: "slider", available: () => Settings.blurVariant === "aurora", label: I18n.tr("settings.blurAuroraSpeed"), tooltip: I18n.tr("settings.blurAuroraSpeed.tooltip"), step: 0.1, format: v => v.toFixed(2) },
    { key: "blurDropsSpeed", category: "blur", kind: "slider", available: () => Settings.blurVariant === "drops", label: I18n.tr("settings.blurDropsSpeed"), tooltip: I18n.tr("settings.blurDropsSpeed.tooltip"), step: 0.1, format: v => v.toFixed(2) },
    { key: "blurFluidColor", category: "blur", kind: "path", swatch: true, available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidColor") },
    { key: "blurFluidColorAlpha", category: "blur", kind: "slider", available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidColorAlpha"), tooltip: I18n.tr("settings.blurFluidColorAlpha.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurFluidDistortion", category: "blur", kind: "slider", available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidDistortion"), tooltip: I18n.tr("settings.blurFluidDistortion.tooltip"), step: 0.1, format: v => v.toFixed(2) },
    { key: "blurFluidFill", category: "blur", kind: "slider", available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidFill"), tooltip: I18n.tr("settings.blurFluidFill.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurFluidMass", category: "blur", kind: "slider", available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidMass"), tooltip: I18n.tr("settings.blurFluidMass.tooltip"), step: 0.1, format: v => v.toFixed(2) },
    { key: "blurFluidPrecision", category: "blur", kind: "slider", available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidPrecision"), tooltip: I18n.tr("settings.blurFluidPrecision.tooltip"), step: 0.5, format: v => v.toFixed(2) },
    { key: "blurFluidSpeed", category: "blur", kind: "slider", available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidSpeed"), tooltip: I18n.tr("settings.blurFluidSpeed.tooltip"), step: 0.1, format: v => v.toFixed(2) },
    { key: "blurFluidTurbulence", category: "blur", kind: "slider", available: () => Settings.blurVariant === "fluid_jar", label: I18n.tr("settings.blurFluidTurbulence"), tooltip: I18n.tr("settings.blurFluidTurbulence.tooltip"), step: 0.1, format: v => v.toFixed(2) },
    { key: "blurHazeIntensity", category: "blur", kind: "slider", available: () => Settings.blurVariant === "haze", label: I18n.tr("settings.blurHazeIntensity"), tooltip: I18n.tr("settings.blurHazeIntensity.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurHazeIridescence", category: "blur", kind: "slider", available: () => Settings.blurVariant === "haze", label: I18n.tr("settings.blurHazeIridescence"), tooltip: I18n.tr("settings.blurHazeIridescence.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurShimmerSpeed", category: "blur", kind: "slider", available: () => Settings.blurVariant === "heat_shimmer", label: I18n.tr("settings.blurShimmerSpeed"), tooltip: I18n.tr("settings.blurShimmerSpeed.tooltip"), step: 0.1, format: v => v.toFixed(2) },
    { key: "blurRippleDuration", category: "blur", kind: "slider", available: () => Settings.blurVariant === "ripple", label: I18n.tr("settings.blurRippleDuration"), tooltip: I18n.tr("settings.blurRippleDuration.tooltip"), step: 0.05, format: v => v.toFixed(2) + " s" },
    { key: "blurRippleRadius", category: "blur", kind: "slider", available: () => Settings.blurVariant === "ripple", label: I18n.tr("settings.blurRippleRadius"), tooltip: I18n.tr("settings.blurRippleRadius.tooltip"), step: 10, format: v => v + " px" },
    { key: "blurRippleStrength", category: "blur", kind: "slider", available: () => Settings.blurVariant === "ripple", label: I18n.tr("settings.blurRippleStrength"), tooltip: I18n.tr("settings.blurRippleStrength.tooltip"), step: 1, format: v => v + " px" },
    { key: "blurRippleWidth", category: "blur", kind: "slider", available: () => Settings.blurVariant === "ripple", label: I18n.tr("settings.blurRippleWidth"), step: 1, format: v => v + " px" },
    { key: "blurWaterDamping", category: "blur", kind: "slider", available: () => Settings.blurVariant === "water", label: I18n.tr("settings.blurWaterDamping"), tooltip: I18n.tr("settings.blurWaterDamping.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurWaterDuration", category: "blur", kind: "slider", available: () => Settings.blurVariant === "water", label: I18n.tr("settings.blurWaterDuration"), tooltip: I18n.tr("settings.blurWaterDuration.tooltip"), step: 0.5, format: v => v.toFixed(2) + " s" },
    { key: "blurWaterRadius", category: "blur", kind: "slider", available: () => Settings.blurVariant === "water", label: I18n.tr("settings.blurWaterRadius"), tooltip: I18n.tr("settings.blurWaterRadius.tooltip"), step: 1, format: v => v + " px" },
    { key: "blurWaterSpeed", category: "blur", kind: "slider", available: () => Settings.blurVariant === "water", label: I18n.tr("settings.blurWaterSpeed"), tooltip: I18n.tr("settings.blurWaterSpeed.tooltip"), step: 0.01, format: v => v.toFixed(2) },
    { key: "blurWaterStrength", category: "blur", kind: "slider", available: () => Settings.blurVariant === "water", label: I18n.tr("settings.blurWaterStrength"), tooltip: I18n.tr("settings.blurWaterStrength.tooltip"), step: 1, format: v => v + " px" },
    { key: "blurGlassRefraction", category: "blur", kind: "slider", available: () => Settings.blurVariant === "aurora" || Settings.blurVariant === "drops" || Settings.blurVariant === "heat_shimmer" || Settings.blurVariant === "prism", label: I18n.tr("settings.blurGlassRefraction"), tooltip: I18n.tr("settings.blurGlassRefraction.tooltip"), step: 1, format: v => v + " px" },
    { key: "blurGlassRoughness", category: "blur", kind: "slider", available: () => Settings.blurVariant === "aurora" || Settings.blurVariant === "drops" || Settings.blurVariant === "heat_shimmer" || Settings.blurVariant === "prism", label: I18n.tr("settings.blurGlassRoughness"), tooltip: I18n.tr("settings.blurGlassRoughness.tooltip"), step: 0.01, format: v => Math.round(v * 100) + " %" },
    { key: "blurGlassSize", category: "blur", kind: "slider", available: () => Settings.blurVariant === "aurora" || Settings.blurVariant === "drops" || Settings.blurVariant === "heat_shimmer" || Settings.blurVariant === "prism", label: I18n.tr("settings.blurGlassSize"), tooltip: I18n.tr("settings.blurGlassSize.tooltip"), step: 4, format: v => v + " px" },
    { key: "frameSize", category: "appearance", kind: "slider", label: I18n.tr("settings.frameSize"), step: 1, format: v => v > 0 ? v + " px" : I18n.tr("settings.frameSize.off") },
    { key: "frameBarSideRow", category: "appearance", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.frameBarSide"), toggles: [
      { key: "frameBarSide", text: "" }
    ] },
    { key: "frameRadius", category: "appearance", kind: "slider", same: "frameRadiusSame", sameText: I18n.tr("settings.frameRadiusSame"), label: I18n.tr("settings.frameRadius"), step: 1, format: v => v + " px" },
    { key: "panelGap", category: "appearance", kind: "slider", label: I18n.tr("settings.panelGap"), step: 1, format: v => v + " px" },
    { key: "curvedJoinsRow", category: "appearance", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.curvedJoins"), toggles: [
      { key: "curvedJoins", text: "" }
    ] },
    { key: "curvedJoinsRadius", category: "appearance", kind: "slider", label: I18n.tr("settings.curvedJoinsRadius"), step: 1, format: v => v + " px" },
    { key: "curvedJoinsRadiusSameRow", category: "appearance", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.curvedJoinsRadiusSame"), toggles: [
      { key: "curvedJoinsRadiusSame", text: "" }
    ] },
    { key: "animationsRow", category: "animations", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.animations"), toggles: [
      { key: "animations", text: "" }
    ] },
    { key: "animationDuration", category: "animations", kind: "slider", label: I18n.tr("settings.animationDuration"), step: 10, format: v => v + " ms" },
    { key: "hyprlandAnimationsRow", category: "hyprlandAnimations", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.hyprlandAnimations"), toggles: [
      { key: "hyprlandAnimations", text: "" }
    ] },
    { key: "hyprlandAnimationDuration", category: "hyprlandAnimations", kind: "slider", same: "hyprlandAnimationSame", sameText: I18n.tr("settings.hyprlandAnimationSame"), label: I18n.tr("settings.hyprlandAnimationDuration"), step: 0.25, format: v => "×" + v.toFixed(2) },
    { key: "hyprlandWindowStyle", category: "hyprlandAnimations", kind: "dropdown", label: I18n.tr("settings.hyprlandWindowStyle") },
    { key: "hyprlandWorkspaceStyle", category: "hyprlandAnimations", kind: "dropdown", label: I18n.tr("settings.hyprlandWorkspaceStyle") },
    { key: "fontSize", category: "text", kind: "slider", stepper: true, label: I18n.tr("settings.fontSize"), step: 1, format: v => v + " px" },
    { key: "fontWeight", category: "text", kind: "slider", label: I18n.tr("settings.fontWeight"), step: 100, format: v => I18n.tr("settings.weight." + v) },
    { key: "fontLetterSpacing", category: "text", kind: "slider", stepper: true, label: I18n.tr("settings.fontLetterSpacing"), step: 0.5, format: v => v.toFixed(1) + " px" },
    { key: "fontCaps", category: "text", kind: "buttons", label: I18n.tr("settings.fontCaps") },
    { key: "fontStyle", category: "text", kind: "toggles", label: I18n.tr("settings.fontStyle"), toggles: [
      { key: "fontItalic", text: I18n.tr("settings.fontItalic"), italic: true },
      { key: "fontUnderline", text: I18n.tr("settings.fontUnderline"), underline: true },
      { key: "fontOutline", text: I18n.tr("settings.fontOutline") }
    ] },
    { key: "fontFamily", category: "text", kind: "dropdown", label: I18n.tr("settings.fontFamily") },
    { key: "appFontSyncRow", category: "text", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.appFontSync"), toggles: [
      { key: "appFontSync", text: "" }
    ] },
    { key: "appFontSize", category: "text", kind: "slider", label: I18n.tr("settings.appFontSize"), step: 1, format: v => v + " pt" },
    { key: "monoFontFamily", category: "text", kind: "dropdown", label: I18n.tr("settings.monoFontFamily") },
    { key: "alacrittyFontSize", category: "text", kind: "slider", label: I18n.tr("settings.alacrittyFontSize"), step: 1, format: v => v + " pt" },
    { key: "barLayout", category: "layout", kind: "layoutEditor", label: "" },
    { key: "monitorPositions", category: "monitors", kind: "monitorEditor", label: "" },
    // The focused monitor's settings, not settings of their own: they go through MonitorLayout. A row whose `available` function returns false (the monitor can't do it) is left out.
    { key: "monitorMode", category: "monitors", kind: "dropdown", label: I18n.tr("settings.monitors.resolution", MonitorLayout.focused?.name ?? "") },
    { key: "monitorScale", category: "monitors", kind: "dropdown", label: I18n.tr("settings.monitors.scale", MonitorLayout.focused?.name ?? ""), available: () => MonitorLayout.focusedScaleOptions.length > 1 },
    { key: "monitorMirror", category: "monitors", kind: "dropdown", label: I18n.tr("settings.monitors.mirror", MonitorLayout.focused?.name ?? ""), available: () => MonitorLayout.focusedMirrorOptions.length > 1 },
    { key: "monitorDepth", category: "monitors", kind: "dropdown", label: I18n.tr("settings.monitors.depth", MonitorLayout.focused?.name ?? ""), available: () => MonitorLayout.depthOptions.length > 0 },
    { key: "monitorBrightness", category: "monitors", kind: "slider", range: [0, 100], step: 1, format: v => v + " %", label: I18n.tr("settings.monitors.brightness", MonitorLayout.focused?.name ?? ""), available: () => MonitorLayout.focusedBrightness !== null },
    { key: "monitorHdr", category: "monitors", kind: "dropdown", label: I18n.tr("settings.monitors.hdr", MonitorLayout.focused?.name ?? ""), available: () => MonitorLayout.hdrOptions.length > 0 },
    { key: "monitorIdentify", category: "monitors", kind: "action", label: I18n.tr("settings.monitors.identify"), available: () => MonitorLayout.monitors.length > 1 },
    { key: "mainMonitor", category: "wallpaper", kind: "dropdown", label: I18n.tr("settings.mainMonitor") },
    { key: "wallpaperTransition", category: "wallpaper", kind: "dropdown", label: I18n.tr("settings.wallpaperTransition") },
    { key: "wallpaperDuration", category: "wallpaper", kind: "slider", label: I18n.tr("settings.wallpaperDuration"), step: 0.5, format: v => v.toFixed(1) + " s" },
    { key: "wallpaperCarousel", category: "wallpaper", kind: "dropdown", label: I18n.tr("settings.carouselStyle") },
    { key: "wallpaperSideCount", category: "wallpaper", kind: "slider", label: I18n.tr("settings.wallpaperSideCount"), step: 1, format: v => String(v) },
    { key: "bingWallpapersRow", category: "wallpaper", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.bingWallpapers"), toggles: [
      { key: "bingWallpapers", text: "" }
    ] },
    { key: "bingWallpaperFolder", category: "wallpaper", kind: "path", browse: "folder", label: I18n.tr("settings.bingWallpaperFolder") },
    { key: "wallpaperFolders", category: "wallpaper", kind: "path", browse: "folders", label: I18n.tr("settings.wallpaperFolders"), placeholder: I18n.tr("settings.wallpaperFolders.hint") },
    { key: "themeMode", category: "theme", kind: "buttons", label: I18n.tr("settings.themeMode") },
    { key: "themePill", category: "theme", kind: "dropdown", label: I18n.tr("settings.themePill") },
    { key: "themeCarousel", category: "theme", kind: "dropdown", label: I18n.tr("settings.carouselStyle") },
    { key: "themeSideCount", category: "theme", kind: "slider", label: I18n.tr("settings.themeSideCount"), step: 1, format: v => String(v) },
    { key: "matugenScheme", category: "matugen", kind: "dropdown", label: I18n.tr("settings.matugenScheme") },
    { key: "matugenSource", category: "matugen", kind: "dropdown", label: I18n.tr("settings.matugenSource") },
    { key: "matugenContrast", category: "matugen", kind: "slider", label: I18n.tr("settings.matugenContrast"), step: 0.1, format: v => v === 0 ? I18n.tr("settings.matugen.standard") : "+" + Math.round(v * 100) + " %" },
    { key: "matugenLightness", category: "matugen", kind: "slider", label: I18n.tr("settings.matugenLightness"), step: 0.1, format: v => v === 0 ? I18n.tr("settings.matugen.standard") : (v > 0 ? "+" : "") + Math.round(v * 100) + " %" },
    { key: "matugenAccent", category: "matugen", kind: "buttons", label: I18n.tr("settings.matugenAccent") },
    { key: "themeAccent", category: "themeFixed", kind: "buttons", label: I18n.tr("settings.themeAccent") },
    { key: "themeExactAppsRow", category: "themeFixed", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.themeExactApps"), toggles: [
      { key: "themeExactApps", text: "" }
    ] },
    { key: "customBackground", category: "themeCustom", kind: "path", swatch: true, label: I18n.tr("settings.custom.background") },
    { key: "customPill", category: "themeCustom", kind: "path", swatch: true, label: I18n.tr("settings.custom.pill") },
    { key: "customBorder", category: "themeCustom", kind: "path", swatch: true, label: I18n.tr("settings.custom.border") },
    { key: "customText", category: "themeCustom", kind: "path", swatch: true, label: I18n.tr("settings.custom.text") },
    { key: "customAccent", category: "themeCustom", kind: "path", swatch: true, label: I18n.tr("settings.custom.accent") },
    { key: "customCopy", category: "themeCustom", kind: "action", label: I18n.tr("settings.custom.copy") },
    { key: "matugenAppsRow", category: "themeApps", kind: "toggles", label: I18n.tr("settings.matugenApps"), toggles: [
      { key: "matugenHyprland", text: "Hyprland" },
      { key: "matugenZen", text: "Zen" },
      { key: "matugenBrave", text: "Brave" },
      { key: "matugenAlacritty", text: "Alacritty" },
      { key: "matugenGtk", text: "GTK" },
      { key: "matugenQt", text: "Qt" },
      { key: "matugenStarship", text: "Starship" }
    ] },
    { key: "notificationTimeout", category: "notifications", kind: "slider", label: I18n.tr("settings.notificationTimeout"), step: 1, format: v => v + " s" },
    { key: "notificationMax", category: "notifications", kind: "slider", label: I18n.tr("settings.notificationMax"), step: 1, format: v => String(v) },
    { key: "notificationPosition", category: "notifications", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.notificationPosition") },
    { key: "notificationDndRow", category: "notifications", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.notificationDnd"), toggles: [
      { key: "notificationDnd", text: "" }
    ] },
    { key: "notificationActions", category: "notifications", kind: "action", label: I18n.tr("settings.notificationActions") },
    { key: "osdPosition", category: "osd", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.osdPosition") },
    { key: "osdMargin", category: "osd", kind: "slider", label: I18n.tr("settings.osdMargin"), step: 5, format: v => v + " px" },
    { key: "volumeOsdSameRow", category: "volumeOsd", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.osdSame"), toggles: [
      { key: "volumeOsdSame", text: "" }
    ] },
    { key: "volumeOsdPosition", category: "volumeOsd", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.osdPosition") },
    { key: "volumeOsdMargin", category: "volumeOsd", kind: "slider", label: I18n.tr("settings.osdMargin"), step: 5, format: v => v + " px" },
    { key: "lockKeysOsdSameRow", category: "lockKeysOsd", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.osdSame"), toggles: [
      { key: "lockKeysOsdSame", text: "" }
    ] },
    { key: "lockKeysOsdPosition", category: "lockKeysOsd", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.osdPosition") },
    { key: "lockKeysOsdMargin", category: "lockKeysOsd", kind: "slider", label: I18n.tr("settings.osdMargin"), step: 5, format: v => v + " px" },
    { key: "lockTimeout", category: "lock", kind: "slider", label: I18n.tr("settings.lockTimeout"), step: 1, format: v => v === 0 ? I18n.tr("settings.lockTimeout.never") : v + " min" },
    { key: "lockStayAwakeFullscreenRow", category: "lock", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.lockStayAwakeFullscreen"), toggles: [
      { key: "lockStayAwakeFullscreen", text: "" }
    ] },
    { key: "launcherTab", category: "launcher", kind: "buttons", label: I18n.tr("settings.launcherTab") },
    { key: "launcherResults", category: "launcher", kind: "slider", label: I18n.tr("settings.launcherResults"), step: 1, format: v => String(v) },
    { key: "launcherHistory", category: "launcher", kind: "slider", label: I18n.tr("settings.launcherHistory"), step: 1, format: v => String(v) },
    { key: "launcherAppGridRow", category: "launcher", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.launcherAppGrid"), toggles: [
      { key: "launcherAppGrid", text: "" }
    ] },
    { key: "launcherGridIconSize", category: "launcher", kind: "slider", label: I18n.tr("settings.launcherGridIconSize"), step: 8, format: v => v + " px" },
    { key: "launcherGridColumns", category: "launcher", kind: "slider", label: I18n.tr("settings.launcherGridColumns"), step: 1, format: v => String(v) },
    { key: "launcherGridRows", category: "launcher", kind: "slider", label: I18n.tr("settings.launcherGridRows"), step: 1, format: v => String(v) },
    { key: "panelPick", category: "panelOptions", kind: "dropdown", label: I18n.tr("settings.panelPick") },
    { key: "panelPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.all") },
    { key: "launcherPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.launcher") },
    { key: "settingsPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.settings") },
    { key: "shortcutsPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.shortcuts") },
    { key: "wallpaperPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.wallpaper") },
    { key: "themePlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.theme") },
    { key: "powerPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.power") },
    { key: "powerConfirmRow", category: "panelPower", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.powerConfirm"), toggles: [
      { key: "powerConfirm", text: "" }
    ] },
    { key: "notificationActionsPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.notificationActions") },
    { key: "switcherPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.switcher") },
    { key: "clockPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.category.clock") },
    { key: "notificationCenterPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.notificationCenter") },
    { key: "chatAiPlacement", category: "panels", kind: "dropdown", positionIcon: true, label: I18n.tr("settings.placement.chatAi") },
    // The tools the AI may use, on or off.
    { key: "chatAiFileTools", category: "chatAiAccess", kind: "toggles", label: I18n.tr("settings.chatAiFileTools"), toggles: [
      { key: "chatAiListDir", text: I18n.tr("settings.chatAiTool.listDir") },
      { key: "chatAiFindFiles", text: I18n.tr("settings.chatAiTool.findFiles") },
      { key: "chatAiSearchText", text: I18n.tr("settings.chatAiTool.searchText") },
      { key: "chatAiReadFile", text: I18n.tr("settings.chatAiTool.readFile") }
    ] },
    { key: "chatAiWebTools", category: "chatAiAccess", kind: "toggles", label: I18n.tr("settings.chatAiWebTools"), toggles: [
      { key: "chatAiWebSearch", text: I18n.tr("settings.chatAiTool.webSearch") },
      { key: "chatAiWebFetch", text: I18n.tr("settings.chatAiTool.webFetch") }
    ] },
    { key: "chatAiShellTools", category: "chatAiAccess", kind: "toggles", label: I18n.tr("settings.chatAiShellTools"), toggles: [
      { key: "chatAiShellDocs", text: I18n.tr("settings.chatAiTool.shellDocs") },
      { key: "chatAiShellIpc", text: I18n.tr("settings.chatAiTool.shellIpc") }
    ] },
    { key: "chatAiFolders", category: "chatAiAccess", kind: "path", browse: "folders", label: I18n.tr("settings.chatAiFolders"), placeholder: I18n.tr("settings.chatAiExclude.none") },
    { key: "chatAiExclude", category: "chatAiAccess", kind: "path", browse: "folders", label: I18n.tr("settings.chatAiExclude"), placeholder: I18n.tr("settings.chatAiExclude.none") },
    { key: "chatAiHistory", category: "chatAiHistory", kind: "slider", stepper: true, label: I18n.tr("settings.chatAiHistory"), step: 1, format: v => String(v) },
    { key: "chatAiShowUsageRow", category: "chatAiHistory", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.chatAiShowUsage"), toggles: [
      { key: "chatAiShowUsage", text: "" }
    ] },
    { key: "chatAiShowHintRow", category: "chatAiHistory", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.chatAiShowHint"), toggles: [
      { key: "chatAiShowHint", text: "" }
    ] },
    { key: "chatAiShowAccessRow", category: "chatAiHistory", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.chatAiShowAccess"), toggles: [
      { key: "chatAiShowAccess", text: "" }
    ] },
    { key: "switcherOrientation", category: "panelSwitcher", kind: "buttons", label: I18n.tr("settings.switcherOrientation") },
    { key: "switcherScope", category: "panelSwitcher", kind: "buttons", label: I18n.tr("settings.switcherScope") },
    { key: "switcherGroupAppsRow", category: "panelSwitcher", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.switcherGroupApps"), toggles: [
      { key: "switcherGroupApps", text: "" }
    ] },
    { key: "switcherTextRow", category: "panelSwitcher", kind: "toggles", label: I18n.tr("settings.switcherText"), toggles: [
      { key: "switcherShowTitle", text: I18n.tr("settings.switcherText.title") },
      { key: "switcherShowApp", text: I18n.tr("settings.switcherText.app") },
      { key: "switcherShowWorkspace", text: I18n.tr("settings.switcherText.workspace") }
    ] },
    { key: "switcherIconSize", category: "panelSwitcher", kind: "slider", label: I18n.tr("settings.switcherIconSize"), step: 4, format: v => v + " px" },
    { key: "switcherMaxShown", category: "panelSwitcher", kind: "slider", label: I18n.tr("settings.switcherMaxShown"), step: 1, format: v => String(v) },
    { key: "switcherReleaseSwitchRow", category: "panelSwitcher", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.switcherReleaseSwitch"), toggles: [
      { key: "switcherReleaseSwitch", text: "" }
    ] },
    { key: "clockTabsRow", category: "panelClock", kind: "toggles", label: I18n.tr("settings.clockTabs"), toggles: [
      { key: "clockShowAgenda", text: I18n.tr("clock.tab.agenda") }
    // The plugins' tabs that can be hidden (Plugins.clockTabToggles).
    ].concat(Plugins.clockTabToggles) },
    { key: "webAppCommand", category: "webApps", kind: "path", label: I18n.tr("settings.webAppCommand") },
    // The default applications, each a dropdown of the applications of its
    // kind (see services/DefaultApps.qml).
    { key: "defaultBrowser", category: "defaultApps", kind: "dropdown", defaultApp: "browser", label: I18n.tr("settings.defaultApps.browser") },
    { key: "defaultMail", category: "defaultApps", kind: "dropdown", defaultApp: "mail", label: I18n.tr("settings.defaultApps.mail") },
    { key: "defaultFileManager", category: "defaultApps", kind: "dropdown", defaultApp: "fileManager", label: I18n.tr("settings.defaultApps.fileManager") },
    { key: "defaultTextEditor", category: "defaultApps", kind: "dropdown", defaultApp: "textEditor", label: I18n.tr("settings.defaultApps.textEditor") },
    { key: "defaultTerminal", category: "defaultApps", kind: "dropdown", defaultApp: "terminal", label: I18n.tr("settings.defaultApps.terminal") },
    { key: "defaultImageViewer", category: "defaultApps", kind: "dropdown", defaultApp: "imageViewer", label: I18n.tr("settings.defaultApps.imageViewer") },
    { key: "defaultVideoPlayer", category: "defaultApps", kind: "dropdown", defaultApp: "videoPlayer", label: I18n.tr("settings.defaultApps.videoPlayer") },
    { key: "defaultMusicPlayer", category: "defaultApps", kind: "dropdown", defaultApp: "musicPlayer", label: I18n.tr("settings.defaultApps.musicPlayer") },
    { key: "defaultPdfViewer", category: "defaultApps", kind: "dropdown", defaultApp: "pdfViewer", label: I18n.tr("settings.defaultApps.pdfViewer") },
    { key: "defaultArchiveManager", category: "defaultApps", kind: "dropdown", defaultApp: "archiveManager", label: I18n.tr("settings.defaultApps.archiveManager") },
    { key: "defaultTorrentClient", category: "defaultApps", kind: "dropdown", defaultApp: "torrentClient", label: I18n.tr("settings.defaultApps.torrentClient") },
    // The login screen's SDDM theme, a system setting rather than one of the
    // shell's: a grid of their screenshots (LoginScreenGrid.qml), each with a
    // button previewing it, and the picked one a button applying it (asking
    // for the administrator password), all through LoginScreen.
    { key: "loginScreenTheme", category: "loginScreen", kind: "loginScreenGrid", label: "" },
    { key: "switcherPreviewsRow", category: "panelSwitcher", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.switcherPreviews"), toggles: [
      { key: "switcherPreviews", text: "" }
    ] },
    { key: "cpuLayout", category: "widgetCpu", kind: "dropdown", label: I18n.tr("settings.layout.label") },
    { key: "ramLayout", category: "widgetRam", kind: "dropdown", label: I18n.tr("settings.layout.label") },
    { key: "diskLayout", category: "widgetDisk", kind: "dropdown", label: I18n.tr("settings.layout.label") },
    { key: "networkLayout", category: "widgetNetwork", kind: "dropdown", label: I18n.tr("settings.layout.label") },
    { key: "volumeLayout", category: "widgetVolume", kind: "dropdown", label: I18n.tr("settings.layout.label") },
    { key: "clockDate", category: "widgetClock", kind: "dropdown", label: I18n.tr("settings.clockDate") },
    { key: "clockSecondsRow", category: "widgetClock", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.clockSeconds"), toggles: [
      { key: "clockSeconds", text: "" }
    ] },
    { key: "cpuAction", category: "widgetCpu", kind: "path", label: I18n.tr("settings.widgetAction"), placeholder: I18n.tr("settings.widgetAction.none") },
    { key: "cpuActionTerminalRow", category: "widgetCpu", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionTerminal"), toggles: [
      { key: "cpuActionTerminal", text: "" }
    ] },
    { key: "cpuActionFloatingRow", category: "widgetCpu", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionFloating"), toggles: [
      { key: "cpuActionFloating", text: "" }
    ] },
    { key: "ramAction", category: "widgetRam", kind: "path", label: I18n.tr("settings.widgetAction"), placeholder: I18n.tr("settings.widgetAction.none") },
    { key: "ramActionTerminalRow", category: "widgetRam", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionTerminal"), toggles: [
      { key: "ramActionTerminal", text: "" }
    ] },
    { key: "ramActionFloatingRow", category: "widgetRam", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionFloating"), toggles: [
      { key: "ramActionFloating", text: "" }
    ] },
    { key: "diskAction", category: "widgetDisk", kind: "path", label: I18n.tr("settings.widgetAction"), placeholder: I18n.tr("settings.widgetAction.none") },
    { key: "diskActionTerminalRow", category: "widgetDisk", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionTerminal"), toggles: [
      { key: "diskActionTerminal", text: "" }
    ] },
    { key: "diskActionFloatingRow", category: "widgetDisk", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionFloating"), toggles: [
      { key: "diskActionFloating", text: "" }
    ] },
    { key: "networkAction", category: "widgetNetwork", kind: "path", label: I18n.tr("settings.widgetAction"), placeholder: I18n.tr("settings.widgetAction.none") },
    { key: "networkActionTerminalRow", category: "widgetNetwork", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionTerminal"), toggles: [
      { key: "networkActionTerminal", text: "" }
    ] },
    { key: "networkActionFloatingRow", category: "widgetNetwork", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionFloating"), toggles: [
      { key: "networkActionFloating", text: "" }
    ] },
    { key: "connectionAction", category: "widgetConnection", kind: "path", label: I18n.tr("settings.widgetAction"), placeholder: I18n.tr("settings.widgetAction.none") },
    { key: "connectionActionTerminalRow", category: "widgetConnection", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionTerminal"), toggles: [
      { key: "connectionActionTerminal", text: "" }
    ] },
    { key: "connectionActionFloatingRow", category: "widgetConnection", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionFloating"), toggles: [
      { key: "connectionActionFloating", text: "" }
    ] },
    { key: "bluetoothAction", category: "widgetBluetooth", kind: "path", label: I18n.tr("settings.widgetAction"), placeholder: I18n.tr("settings.widgetAction.none") },
    { key: "bluetoothActionTerminalRow", category: "widgetBluetooth", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionTerminal"), toggles: [
      { key: "bluetoothActionTerminal", text: "" }
    ] },
    { key: "bluetoothActionFloatingRow", category: "widgetBluetooth", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionFloating"), toggles: [
      { key: "bluetoothActionFloating", text: "" }
    ] },
    { key: "agentDefault", category: "widgetAgent", kind: "dropdown", label: I18n.tr("settings.agentDefault") },
    { key: "agentClick", category: "widgetAgent", kind: "dropdown", label: I18n.tr("settings.agentClick") },
    { key: "agentMiddleClick", category: "widgetAgent", kind: "dropdown", label: I18n.tr("settings.agentMiddleClick") },
    { key: "agentFolder", category: "widgetAgent", kind: "path", browse: "folder", label: I18n.tr("settings.agentFolder") },
    { key: "agentFloatingRow", category: "widgetAgent", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.agentFloating"), toggles: [
      { key: "agentFloating", text: "" }
    ] },
    { key: "volumeAction", category: "widgetVolume", kind: "path", label: I18n.tr("settings.widgetAction"), placeholder: I18n.tr("settings.widgetAction.none") },
    { key: "volumeActionTerminalRow", category: "widgetVolume", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionTerminal"), toggles: [
      { key: "volumeActionTerminal", text: "" }
    ] },
    { key: "volumeActionFloatingRow", category: "widgetVolume", kind: "toggles", checkBoxes: true, label: I18n.tr("settings.widgetActionFloating"), toggles: [
      { key: "volumeActionFloating", text: "" }
    ] }
  ]

  // The settings a category holds, by key: the ones its rows change (the
  // widgets category has the bar's layout lists). The language, which the
  // general category also holds, is not a setting: see the functions below.
  function keysOf(categoryId) {
    if (categoryId === "plugins" || categoryId === "userPlugins") return ["disabledPlugins"]
    if (categoryId === "layout") return ["barLeft", "barCenter", "barRight", "barDividers", "barCollapsed", "barGroupsOff", "barDisabled"]
    const keys = []
    for (const row of root.rows) {
      if (row.category !== categoryId) continue
      if (Settings.defaults[row.key] !== undefined) keys.push(row.key)
      for (const toggle of row.toggles ?? []) keys.push(toggle.key)
      for (const key of row.settings ?? []) keys.push(key)
      // A slider's SameButton sets one of its own.
      if (row.same) keys.push(row.same)
    }
    // The launcher's engines have a row each, none named after the setting.
    if (categoryId === "launcher") keys.push("launcherEngines")
    // The monitor editor's buttons turn monitors off and on.
    if (categoryId === "monitors") keys.push("disabledMonitors")
    // Nor do the web apps.
    if (categoryId === "webApps") keys.push("webApps")
    // Nor do the chat AI's providers.
    if (categoryId === "chatAi") keys.push("chatAiProviders", "chatAiDefaultProvider")
    // Nor do the Other apps tab's added apps.
    if (categoryId === "themeApps") keys.push("matugenApps")
    // Nor do the dock's pinned applications.
    if (categoryId === "dockPinned") keys.push("dockPinned")
    // Nor do the App opacity tab's app opacities.
    if (categoryId === "appOpacity") keys.push("appOpacities")
    return keys
  }

  // Puts every setting, the language and the theme back to those of the
  // current profile (see services/Profiles.qml).
  function resetAll() {
    Profiles.apply(Profiles.current)
  }

  // Puts a page back to the settings of the current profile (the built-in
  // ones for the Factory profile, or a setting it lacks).
  function resetPage(categoryId) {
    Profiles.restore(root.keysOf(categoryId))
    if (categoryId === "general") I18n.select(Profiles.language(Profiles.current))
  }

  // Applies the built-in profile, and forgets where turned-off widgets were.
  function factoryResetAll() {
    Profiles.apply(Profiles.factory)
    Settings.forgetPlaces()
  }
}
