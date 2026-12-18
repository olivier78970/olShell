pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The plugins: features kept in a folder of their own, bundled in plugins/ or
// linked into userPlugins/ from a repository of their own (see
// docs/plugins.md). This finds them, reads their manifests and texts, says
// which are on, and gathers what the loaded ones provide (bar widgets,
// panels), for Settings, I18n, Panels and BarWidgets to add to their own.
//
// The plugin folders are listed in plugins/index.json and userPlugins/index.json,
// written by scripts/plugins.py along with the Imports.qml next to them, which
// is what makes Quickshell register each plugin's own QML module.
Singleton {
  id: root

  // The version of the plugin interface this shell offers; a plugin asking
  // for another one isn't loaded.
  readonly property int apiVersion: 1

  // The folders plugins are found in, relative to the shell.
  readonly property var folders: ["plugins", "userPlugins"]

  // Every plugin found, in the order of the folders then of their index:
  // { id, folder, dir, manifest, error, repository } (`repository`: the web
  // address of a user plugin's repository, see webAddressOf(), else ""). `error` is "" for a usable one;
  // one with an error is never loaded.
  readonly property var found: {
    const list = []
    const seen = new Set()
    for (let i = 0; i < manifestViews.count; i++) {
      const view = manifestViews.objectAt(i)
      if (!view) continue
      const manifest = view.manifest
      let error = view.loadError
      if (error === "" && manifest.id !== view.pluginId) error = "manifest id \"" + manifest.id + "\" isn't its folder's name"
      else if (error === "" && manifest.apiVersion !== root.apiVersion) error = "needs plugin interface " + manifest.apiVersion + ", this shell has " + root.apiVersion
      else if (error === "" && seen.has(view.pluginId)) error = "another plugin has the same id"
      seen.add(view.pluginId)
      list.push({ id: view.pluginId, folder: view.folder, dir: view.dir, manifest: manifest, error: error, repository: view.repository })
    }
    return list
  }
  // The usable ones (no error), by id.
  readonly property var usable: root.found.filter(plugin => plugin.error === "")
  readonly property var byId: {
    const map = {}
    for (const plugin of root.usable) map[plugin.id] = plugin
    return map
  }

  // Whether plugin `id` is on: usable, and not turned off (Settings.disabledPlugins).
  function enabled(id) {
    return root.byId[id] !== undefined && !Settings.disabledPlugins.includes(id)
  }

  // The plugins to load: the usable ones that are on.
  readonly property var active: root.usable.filter(plugin => root.enabled(plugin.id))
  // What PluginHost makes a loader for: every usable plugin as { id, dir },
  // changed only when one is added or removed on disk (`usable` is made anew
  // whenever a manifest is read, and each new list would build every plugin
  // again). Turning a plugin on or off doesn't change it: its loader's
  // `active` follows `loading` instead.
  property var loaders: []
  // The ids of the plugins whose loader is active: `active`, changed only
  // when one is turned on or off.
  property var loading: []

  function updateLoading() {
    const loaders = root.usable.map(plugin => ({ id: plugin.id, dir: plugin.dir }))
    if (JSON.stringify(loaders) !== JSON.stringify(root.loaders)) root.loaders = loaders
    const loading = root.active.map(plugin => plugin.id)
    if (JSON.stringify(loading) !== JSON.stringify(root.loading)) root.loading = loading
  }

  // (On the next turn: a plugin loaded at once would read the settings and
  // texts that depend on `active` before they are made again.)
  onActiveChanged: Qt.callLater(root.updateLoading)
  Component.onCompleted: root.updateLoading()

  // Errors met while loading a plugin's Plugin.qml, by id (set by PluginHost).
  property var loadErrors: ({})

  function setLoadError(id, error) {
    const errors = Object.assign({}, root.loadErrors)
    if (error) errors[id] = error
    else delete errors[id]
    root.loadErrors = errors
  }

  // What is wrong with plugin `id`, "" for nothing.
  function errorOf(id) {
    return root.found.find(plugin => plugin.id === id)?.error || root.loadErrors[id] || ""
  }

  // Installing a plugin (see install()): the source waiting for a
  // confirmation ("" for none), the one being installed, and why the last
  // installation failed ("" for nothing).
  property string installAsked: ""
  property string installing: ""
  property string installError: ""

  // Asks for a confirmation before installing the plugin `source` names (a
  // git URL or a folder): the settings show it, with an Install button.
  function askInstall(source) {
    root.installAsked = String(source).trim()
    root.installError = ""
  }

  // Installs the plugin `source` names: a git URL is cloned into
  // ~/.local/share/olShell/plugins/<id>, a folder used where it is. Once
  // scripts/plugins.py has checked it and linked it into this shell and the
  // other copies, its widgets are put on the bar and the shell restarts, as
  // Quickshell only registers a new plugin's module when it starts. Returns
  // "" when it started, else why not.
  function install(source) {
    source = String(source).trim()
    if (source === "") return "no source given"
    if (root.installing !== "") return "already installing " + root.installing
    root.installAsked = ""
    root.installError = ""
    root.installing = source
    installer.command = ["python3", Paths.pluginsScript, "install", source, Paths.shellDir, "--running"]
    installer.running = true
    return ""
  }

  Process {
    id: installer

    stdout: StdioCollector {
      id: installerOutput
    }

    stderr: StdioCollector {
      id: installerErrors
    }

    onExited: code => {
      const line = installerOutput.text.split("\n").find(text => text.startsWith("RESULT "))
      let result = null
      try {
        result = line ? JSON.parse(line.slice("RESULT ".length)) : null
      } catch (error) {
        result = null
      }
      if (code !== 0 || !result) {
        root.installError = installerErrors.text.trim() || "scripts/plugins.py install failed (" + code + ")"
        console.warn("plugins: installing " + root.installing + ": " + root.installError)
        root.installing = ""
        return
      }
      Settings.placeNewPlugin(result.id, root.asArray(result.widgets))
      console.info("plugins: installed " + result.id + ", restarting")
      // Detached, so it outlives this shell, which it stops.
      Quickshell.execDetached(["python3", Paths.pluginsScript, "restart", Paths.shellDir])
    }
  }

  // Removing a user plugin (see remove()): the one whose removal waits for
  // a confirmation ("" for none), the one being removed, and why the last
  // removal of each failed, by id.
  property string removeAsked: ""
  property string removing: ""
  property var removeErrors: ({})

  // Asks for a confirmation before removing user plugin `id`: the settings'
  // Remove button then confirms, for a few seconds.
  function askRemove(id) {
    root.removeAsked = id
    removeAskTimer.restart()
  }

  Timer {
    id: removeAskTimer
    interval: 5000
    onTriggered: root.removeAsked = ""
  }

  // Removes user plugin `id` (one of userPlugins/, never a bundled one) for
  // good: this shell forgets its settings, then scripts/plugins.py takes its
  // link out of this shell and of the other copies linking the same folder
  // (a folder copied in goes to the trash) and forgets its settings there.
  // The plugin's own folder is kept. Returns "" when it started, else why not.
  function remove(id) {
    const plugin = root.found.find(other => other.id === id)
    if (!plugin) return "no plugin " + id
    if (plugin.folder !== "userPlugins") return id + " is a bundled plugin: turn it off instead"
    if (root.removing !== "") return "already removing " + root.removing
    root.removeAsked = ""
    root.removing = id
    const errors = Object.assign({}, root.removeErrors)
    delete errors[id]
    root.removeErrors = errors
    Settings.forgetPlugin(id, root.asArray(plugin.manifest.widgets).map(widget => widget.id))
    remover.command = ["python3", Paths.pluginsScript, "remove", id, Paths.shellDir, "--running"]
    remover.running = true
    return ""
  }

  Process {
    id: remover

    stderr: StdioCollector {
      id: removerErrors
    }

    onExited: code => {
      if (code !== 0) {
        const errors = Object.assign({}, root.removeErrors)
        errors[root.removing] = removerErrors.text.trim() || "scripts/plugins.py remove failed (" + code + ")"
        root.removeErrors = errors
        console.warn("plugins: removing " + root.removing + ": " + errors[root.removing])
      }
      root.removing = ""
    }
  }

  // Updating user plugins: the newest release tag of each whose repository
  // has one newer than its version, by id (checked by checkUpdates(), half a
  // minute after the shell starts then every three hours), the one being
  // updated, and why the last update of each failed, by id.
  property var updatable: ({})
  // Whether any user plugin has an update waiting: the settings button on
  // the bar, the Plugins category and its User plugins tab stand out.
  readonly property bool updatesAvailable: Object.keys(root.updatable).length > 0
  // Whether a check is running, and whether one has finished since the
  // shell started (until then, the settings don't say all are up to date).
  readonly property bool checkingUpdates: updateChecker.running
  property bool updatesChecked: false
  property string updating: ""
  property var updateErrors: ({})

  // Asks scripts/plugins.py which user plugins have a newer release tag on
  // their repository (nothing is downloaded). Returns "" when
  // it started, else why not.
  function checkUpdates() {
    if (updateChecker.running) return "already checking"
    updateChecker.command = ["python3", Paths.pluginsScript, "updates", Paths.shellDir]
    updateChecker.running = true
    return ""
  }

  Timer {
    id: updateTimer
    // The first check waits for the network, after a login.
    interval: 30 * 1000
    running: true
    repeat: true
    onTriggered: {
      updateTimer.interval = 3 * 60 * 60 * 1000
      root.checkUpdates()
    }
  }

  Process {
    id: updateChecker

    stdout: StdioCollector {
      id: updateCheckerOutput
    }

    onExited: code => {
      const line = updateCheckerOutput.text.split("\n").find(text => text.startsWith("RESULT "))
      if (code !== 0 || !line) return
      try {
        const found = JSON.parse(line.slice("RESULT ".length))
        root.updatable = found && typeof found === "object" && !Array.isArray(found) ? found : {}
        root.updatesChecked = true
      } catch (error) {
        console.warn("plugins: checking for updates: " + error)
      }
    }
  }

  // Updates user plugin `id` to the newest release tag of its repository (a
  // fast-forward; scripts/plugins.py checks it and puts it back if the
  // update breaks it), then restarts the shell, as a plugin's new files may
  // be modules Quickshell only registers when it starts. Returns "" when it
  // started, else why not.
  function update(id) {
    if (root.updatable[id] === undefined) return "no update for " + id
    if (root.updating !== "") return "already updating " + root.updating
    root.updating = id
    const errors = Object.assign({}, root.updateErrors)
    delete errors[id]
    root.updateErrors = errors
    updater.command = ["python3", Paths.pluginsScript, "update", id, Paths.shellDir]
    updater.running = true
    return ""
  }

  Process {
    id: updater

    stdout: StdioCollector {
      id: updaterOutput
    }

    stderr: StdioCollector {
      id: updaterErrors
    }

    onExited: code => {
      if (code !== 0 || !updaterOutput.text.includes("RESULT ")) {
        const errors = Object.assign({}, root.updateErrors)
        errors[root.updating] = updaterErrors.text.trim() || "scripts/plugins.py update failed (" + code + ")"
        root.updateErrors = errors
        console.warn("plugins: updating " + root.updating + ": " + errors[root.updating])
        root.updating = ""
        return
      }
      console.info("plugins: updated " + root.updating + ", restarting")
      const left = Object.assign({}, root.updatable)
      delete left[root.updating]
      root.updatable = left
      // Detached, so it outlives this shell, which it stops.
      Quickshell.execDetached(["python3", Paths.pluginsScript, "restart", Paths.shellDir])
    }
  }

  // What plugin `plugin` (an entry of `found`) adds to the shell, from its
  // manifest (so it is known while the plugin is off): "widget" (bar
  // widgets), "panel" (full-screen panels), "clockTab" (clock panel tabs),
  // or "service" for none of them.
  function typesOf(plugin) {
    const manifest = plugin.manifest ?? {}
    const types = []
    if (root.asArray(manifest.widgets).length > 0) types.push("widget")
    if (root.asArray(manifest.panels).length > 0) types.push("panel")
    if (root.asArray(manifest.clockTabs).length > 0) types.push("clockTab")
    return types.length > 0 ? types : ["service"]
  }

  // The bar widgets of every usable plugin (on or not, so a plugin turned off
  // keeps its widgets' places on the bar): their ids, and their icons for
  // the layout editor, by id.
  readonly property var widgetIds: root.usable.reduce((ids, plugin) => ids.concat(root.asArray(plugin.manifest.widgets).map(widget => widget.id)), [])
  readonly property var widgetIcons: {
    const icons = {}
    for (const plugin of root.usable)
      for (const widget of root.asArray(plugin.manifest.widgets)) icons[widget.id] = widget.icon ?? ""
    return icons
  }
  // The widgets with a click action (see services/WidgetActions.qml): the
  // key of the setting holding its command, by widget id. The manifest's
  // `action` names it, and `<it>Terminal` and `<it>Floating` go with it.
  readonly property var widgetActions: {
    const actions = {}
    for (const plugin of root.usable)
      for (const widget of root.asArray(plugin.manifest.widgets)) if (widget.action) actions[widget.id] = plugin.id + "." + widget.action
    return actions
  }
  // The plugin each widget belongs to, by widget id.
  readonly property var widgetOwners: {
    const owners = {}
    for (const plugin of root.usable)
      for (const widget of root.asArray(plugin.manifest.widgets)) owners[widget.id] = plugin.id
    return owners
  }

  // The settings of every usable plugin, by key ("<plugin id>.<name>"): their
  // default, and their range or choices (a list, or the name of one of
  // Settings' lists, like "panelPlacements"). Settings merges them with its
  // own, so they save, reset and go into profiles like any other setting.
  readonly property var settingSpecs: {
    const specs = {}
    for (const plugin of root.usable) {
      const settings = plugin.manifest.settings ?? {}
      for (const name of Object.keys(settings)) specs[plugin.id + "." + name] = settings[name]
    }
    return specs
  }

  // The settings panel's rows of the plugins that are on, as SettingsPages.rows
  // has them: the manifest's `rows`, each on the page its `page` names, its
  // label (and choices' names) looked up in the texts (a plugin's key is
  // written without its plugin id in the manifest), and the rows its
  // Plugin.qml makes itself (PluginBase.settingsRows), each after the row
  // its `after` names, else at the end.
  readonly property var settingsRows: root.active.reduce((rows, plugin) => {
    const own = root.asArray(plugin.manifest.rows).map(row => root.rowOf(plugin, row))
    for (const row of root.asArray(root.live[plugin.id]?.settingsRows)) {
      const index = own.findIndex(other => other.key === row.after)
      own.splice(index >= 0 ? index + 1 : own.length, 0, row)
    }
    return rows.concat(own)
  }, [])

  function rowOf(plugin, row) {
    const key = plugin.id + "." + row.key
    const made = {
      key: row.kind === "toggle" ? key + "Row" : key,
      category: row.page,
      kind: row.kind === "toggle" ? "toggles" : row.kind === "text" ? "path" : row.kind,
      label: I18n.tr(row.label),
      plugin: plugin.id
    }
    if (row.tooltip) made.tooltip = I18n.tr(row.tooltip)
    if (row.placeholder) made.placeholder = I18n.tr(row.placeholder)
    // A heading above the row, starting a group of rows.
    if (row.title) made.title = I18n.tr(row.title)
    if (row.kind === "toggle") Object.assign(made, { checkBoxes: true, toggles: [{ key: key, text: "" }] })
    if (row.kind === "slider") {
      const prefix = row.prefix ?? ""
      const unit = row.unit ?? ""
      const decimals = row.decimals ?? 0
      Object.assign(made, { step: row.step ?? 1, format: value => prefix + Number(value).toFixed(decimals) + unit })
    }
    if (row.positionIcon) made.positionIcon = true
    // A text row with a button opening the system file picker ("file" or
    // "folder").
    if (row.kind === "text" && ["file", "folder"].includes(row.browse)) made.browse = row.browse
    // Greyed out unless the plugin's settings it names have the values it
    // gives (`enabledWhen`: { name: value }).
    if (row.enabledWhen && typeof row.enabledWhen === "object") {
      const wanted = row.enabledWhen
      made.enabled = () => Object.keys(wanted).every(name => Settings.pluginValue(plugin.id + "." + name) === wanted[name])
    }
    // A color setting's text row has a swatch opening a color picker.
    if (row.kind === "text" && root.settingSpecs[key]?.color === true) made.swatch = true
    // A choice's name is the text `<optionPrefix>.<value>`.
    if (row.optionPrefix) made.optionPrefix = row.optionPrefix
    return made
  }

  // The clock panel's tabs of the plugins that are on, from their manifests'
  // `clockTabs`: { id, plugin, label (a text key), icon, after (the id of the
  // tab it goes after), shownKey (the yes/no setting showing it, "" for
  // always) }. The page is the plugin's (PluginBase.clockTabs, by tab id).
  // In the order they show in, each after the tab its `after` names (the
  // agenda, the clock panel's own tab, or another plugin's), whatever order
  // the plugins come in; one naming no tab placed comes at the end.
  readonly property var clockTabs: {
    const all = root.active.reduce((tabs, plugin) => tabs.concat(root.asArray(plugin.manifest.clockTabs).map(tab => ({
      id: tab.id,
      plugin: plugin.id,
      label: tab.label,
      icon: tab.icon ?? "",
      after: tab.after ?? "",
      shownKey: tab.shown ? plugin.id + "." + tab.shown : ""
    }))), [])
    const order = ["agenda"]
    let pending = all
    // Each round places the tabs whose `after` is placed (or names none);
    // those left when a round places nothing go at the end.
    while (pending.length > 0) {
      const ready = pending.filter(tab => tab.after === "" || order.includes(tab.after))
      const next = ready.length > 0 ? ready : pending
      for (const tab of next) {
        const index = order.indexOf(tab.after)
        order.splice(index >= 0 ? index + 1 : order.length, 0, tab.id)
      }
      pending = pending.filter(tab => !next.includes(tab))
    }
    return all.slice().sort((a, b) => order.indexOf(a.id) - order.indexOf(b.id))
  }
  // The check boxes the plugins' tabs add to the Panels › Clock page's Tabs
  // row, for those with a `shown` setting.
  readonly property var clockTabToggles: root.clockTabs.filter(tab => tab.shownKey !== "").map(tab => ({ key: tab.shownKey, text: I18n.tr(tab.label) }))

  // The settings pages plugins add to the Bar widgets › Widgets dropdown
  // (`widgetPages`) and the Panels › Panels dropdown (`panelPages`):
  // { id, label }, from the manifests' `pages`.
  readonly property var widgetPages: root.pagesOf("widget")
  readonly property var panelPages: root.pagesOf("panel")

  function pagesOf(kind) {
    return root.active.reduce((pages, plugin) => pages.concat(root.asArray(plugin.manifest.pages)
      .filter(page => page.kind === kind)
      .map(page => ({ id: page.id, label: I18n.tr(page.label) }))), [])
  }

  // The texts of every usable plugin, by language, then key.
  readonly property var translations: {
    const all = {}
    for (let i = 0; i < manifestViews.count; i++) {
      const view = manifestViews.objectAt(i)
      if (!view || !root.byId[view.pluginId]) continue
      for (const language of Object.keys(view.texts)) all[language] = Object.assign(all[language] ?? {}, view.texts[language])
    }
    return all
  }

  // The loaded Plugin.qml of each plugin that is on, by id (PluginHost sets
  // them), and what they provide: their widgets' components, by widget id,
  // the States of their panels (which join Panels.all), and the panel each of
  // their widgets opens, by widget id (which join Panels.widgetPanels).
  property var instances: ({})
  // Those of plugins still on: a plugin turned off isn't unregistered (see
  // PluginHost), its entry is only left out here.
  readonly property var live: {
    const live = {}
    for (const plugin of root.active) if (root.instances[plugin.id]) live[plugin.id] = root.instances[plugin.id]
    return live
  }

  function register(id, instance) {
    const instances = Object.assign({}, root.instances)
    if (instance) instances[id] = instance
    else delete instances[id]
    root.instances = instances
  }

  readonly property var widgetComponents: {
    const components = {}
    for (const id of Object.keys(root.live)) Object.assign(components, root.live[id].widgets ?? {})
    return components
  }
  readonly property var panels: Object.keys(root.live).reduce((panels, id) => panels.concat(root.asArray(root.live[id].panels)), [])
  readonly property var widgetPanels: {
    const panels = {}
    for (const id of Object.keys(root.live)) Object.assign(panels, root.live[id].widgetPanels ?? {})
    return panels
  }

  // The path of file `file` of plugin `id` (its data, next to its QML).
  function path(id, file) {
    const plugin = root.found.find(other => other.id === id)
    return plugin ? plugin.dir + "/" + file : ""
  }

  // `list` as a real array (a list read from a file is array-like).
  function asArray(list) {
    return list !== null && typeof list === "object" && typeof list.length === "number" ? Array.from(list) : []
  }

  // The two index files: the ids of the plugins of their folder.
  FileView {
    id: bundledIndex
    path: Quickshell.shellPath("plugins/index.json")
    blockLoading: true
    printErrors: false
    watchChanges: true
    onFileChanged: reload()

    JsonAdapter {
      property var plugins: []
    }
  }

  FileView {
    id: userIndex
    path: Quickshell.shellPath("userPlugins/index.json")
    blockLoading: true
    printErrors: false
    watchChanges: true
    onFileChanged: reload()

    JsonAdapter {
      property var plugins: []
    }
  }

  // The url of remote "origin" in the text of a .git/config, "" for none.
  function originOf(config) {
    let inOrigin = false
    for (const line of String(config).split("\n")) {
      const section = line.match(/^\s*\[(.*)\]\s*$/)
      if (section) {
        inOrigin = section[1].trim() === 'remote "origin"'
        continue
      }
      const url = line.match(/^\s*url\s*=\s*(.+?)\s*$/)
      if (inOrigin && url) return url[1]
    }
    return ""
  }

  // The web page of git remote `url`: an https address as it is, an ssh one
  // (git@host:owner/repo, ssh://git@host/owner/repo) as its https
  // equivalent, without ".git"; "" for a local one.
  function webAddressOf(url) {
    url = String(url ?? "").trim()
    let match = url.match(/^[\w.-]+@([\w.-]+):(.+)$/)
    if (match) url = "https://" + match[1] + "/" + match[2]
    match = url.match(/^ssh:\/\/(?:[^@\/]+@)?([^\/:]+)(?::\d+)?\/(.+)$/)
    if (match) url = "https://" + match[1] + "/" + match[2]
    if (!/^https?:\/\//.test(url)) return ""
    return url.replace(/\/+$/, "").replace(/\.git$/, "")
  }

  // Each plugin's manifest and texts, read as they are on disk (and again
  // when they change, so a plugin can be worked on while the shell runs).
  Instantiator {
    id: manifestViews

    model: root.asArray(bundledIndex.adapter.plugins).map(id => ({ folder: "plugins", id: id }))
      .concat(root.asArray(userIndex.adapter.plugins).map(id => ({ folder: "userPlugins", id: id })))

    QtObject {
      id: view

      required property var modelData
      readonly property string pluginId: String(view.modelData.id)
      readonly property string folder: view.modelData.folder
      readonly property string dir: Quickshell.shellPath(view.folder + "/" + view.pluginId)
      // The manifest as read, {} until then or if it can't be.
      property var manifest: ({})
      property string loadError: "no plugin.json"
      property var texts: ({})

      property FileView manifestFile: FileView {
        path: view.dir + "/plugin.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
          try {
            view.manifest = JSON.parse(text())
            view.loadError = ""
          } catch (error) {
            view.manifest = {}
            view.loadError = "plugin.json: " + error
          }
        }
        onLoadFailed: {
          view.manifest = {}
          view.loadError = "no plugin.json"
        }
      }

      // A user plugin's repository on the web: its manifest's "repository",
      // else the origin of the git repository its folder is ("" for none).
      property string origin: ""
      readonly property string repository: typeof view.manifest.repository === "string" && view.manifest.repository !== ""
        ? view.manifest.repository : root.webAddressOf(view.origin)

      property FileView gitConfigFile: FileView {
        path: view.folder === "userPlugins" ? view.dir + "/.git/config" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: view.origin = root.originOf(text())
        onLoadFailed: view.origin = ""
      }

      property FileView textsFile: FileView {
        path: view.dir + "/translations.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
          try {
            view.texts = JSON.parse(text())
          } catch (error) {
            view.texts = {}
            console.warn("plugin " + view.pluginId + ": translations.json: " + error)
          }
        }
        onLoadFailed: view.texts = {}
      }
    }
  }
}
