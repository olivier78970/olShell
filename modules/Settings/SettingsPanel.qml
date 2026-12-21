import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import qs.config
import qs.services

// Settings panel, toggled from outside via:
//   quickshell -p . ipc call settings toggle
// Each setting applies as soon as it's changed and is remembered (see
// Settings.qml; the language by I18n). Click or drag a slider, or use the
// keys: Up/Down select a row, Left/Right adjust it (Shift for bigger steps),
// PageUp/PageDown switch category, Tab/Shift+Tab switch tab on a category
// that has tabs, Escape closes. Enter opens the list of a
// dropdown row (Up/Down then move in it, Enter picks, Escape closes just the
// list); on the font style row, Left/Right move between the buttons and Enter
// switches one. The rows are grouped in categories, chosen with the icons on the left.
// Ctrl+F or / types in the search above them, which lists the matching rows
// of every page in place of the current page's: Down or Enter goes to them,
// Escape clears it, Enter (or a click) opens a row's page on it.
ModalPanel {
  id: root

  // The categories and their pages (see SettingsPages).
  readonly property var categories: SettingsPages.categories
  readonly property var pages: SettingsPages.pages

  // The tabs of the current category ([] for none), the one showing, and the
  // page they make current (the last tab while `tab` is still another
  // category's, past this one's tabs, as the category changes).
  readonly property var tabs: root.categories[root.category].tabs ?? []
  property int tab: SettingsPanelState.tab
  onTabChanged: SettingsPanelState.tab = root.tab
  readonly property string page: root.tabs.length > 0 ? root.tabs[Math.min(root.tab, root.tabs.length - 1)].id : root.categories[root.category].id

  // The rows of every category, top to bottom: the ones holding a setting
  // (see SettingsPages), then the launcher's engines, the web apps, the theme's added apps,
  // the profiles, the clocks and the app opacities.
  readonly property var allRows: SettingsPages.rows.concat(root.engineRows).concat(root.webAppRows).concat(root.chatAiProviderRows).concat(root.matugenAppRows).concat(root.profileRows).concat(root.appOpacityRows).concat(root.dockPinnedRows)

  // The Profiles category: a row typing in a name to save the current
  // configuration under (Enter saves; an existing name is replaced), then a
  // row for each saved profile, with buttons applying and deleting it.
  readonly property var profileRows: [{
    key: "profileSave",
    category: "profiles",
    kind: "path",
    label: I18n.tr("settings.profiles.save"),
    placeholder: I18n.tr("settings.profiles.hint", Profiles.maxNameLength)
  }].concat(Profiles.names.map((name, index) => ({
    key: "profile:" + name,
    category: "profiles",
    kind: "action",
    profile: name,
    label: name === Profiles.current ? I18n.tr("settings.profiles.current", root.profileLabel(name)) : root.profileLabel(name),
    title: index === 0 ? I18n.tr("settings.profiles.saved") : ""
  })))

  // What a profile is called in the list: the built-in one has a translated name.
  function profileLabel(name) {
    return name === Profiles.factory ? I18n.tr("settings.profiles.factory") : name
  }

  // The Dock category's Pinned applications tab: a row per pinned
  // application (a web app by its name) with a button taking it off (applications are pinned from
  // their icon's menu on the dock), or a row saying so while none is.
  readonly property var dockPinnedRows: Settings.dockPinned.length === 0
    ? [{ key: "dockPinnedNone", category: "dockPinned", kind: "action", label: I18n.tr("settings.dockPinned.none") }]
    : Settings.dockPinned.map((id, index) => ({
      key: "dockPinned:" + index,
      category: "dockPinned",
      kind: "action",
      pinnedId: id,
      label: id.startsWith("webapp:")
        ? Settings.webApps.find(app => "webapp:" + app.url === id)?.name ?? id.slice(7)
        : DesktopEntries.byId(id)?.name ?? id
    }))


  // The launcher category's search engines, a row each in their order (the
  // first with the list's title above it), then a row adding one. A row's
  // `engineIndex` is its engine's place in Settings.launcherEngines.
  readonly property var engineRows: Settings.launcherEngines.map((engine, index) => ({
    key: "engine:" + index,
    category: "launcher",
    kind: "engine",
    engine: engine,
    engineIndex: index,
    label: !engine.browser ? engine.name
      : WebSearch.browserEngine ? I18n.tr("settings.launcherEngines.browser", WebSearch.browserEngine.name)
      : I18n.tr("settings.launcherEngines.browserUnknown", Apps.webSearchFallback.name),
    title: index === 0 ? I18n.tr("settings.launcherEngines") : "",
    canMoveBack: index > 0,
    canMoveForward: index < Settings.launcherEngines.length - 1
  })).concat([{ key: "addEngine", category: "launcher", kind: "action", label: I18n.tr("settings.launcherEngines.add") }])

  // The web apps category's web apps, a row each in their order, shown like
  // a search engine's (SearchEngineRow, its check box saying whether the bar
  // widget's menu offers it; the first with the list's title above it), then
  // a row adding one. A row's `webApp` is
  // true, and its `engineIndex` is the app's place in Settings.webApps.
  readonly property var webAppRows: Settings.webApps.map((app, index) => ({
    key: "webApp:" + index,
    category: "webApps",
    kind: "engine",
    webApp: true,
    engine: app,
    engineIndex: index,
    label: app.name,
    title: index === 0 ? I18n.tr("settings.webApps") : "",
    canMoveBack: index > 0,
    canMoveForward: index < Settings.webApps.length - 1
  })).concat([{ key: "addWebApp", category: "webApps", kind: "action", label: I18n.tr("settings.webApps.add"), title: Settings.webApps.length === 0 ? I18n.tr("settings.webApps") : "" }])

  // Changes `fields` of the engine or web app of `row` (see setEngine and
  // setWebApp in Settings.qml).
  function setEngine(row, fields) {
    return row.webApp ? Settings.setWebApp(row.engineIndex, fields) : Settings.setEngine(row.engineIndex, fields)
  }

  // Takes the engine or web app of `row` out of its list.
  function removeEngine(row) {
    if (row.webApp) Settings.removeWebApp(row.engineIndex)
    else Settings.removeEngine(row.engineIndex)
  }

  // The chat AI category's default provider, a row adding one, then the
  // providers, two rows each (its name and key, and for an added one its
  // address; then its model, picked from its own list). `providerId` is the
  // provider's id (see services/ChatAi.qml).
  readonly property var chatAiProviderRows: [{
    key: "chatAiDefaultProvider",
    category: "chatAi",
    kind: "dropdown",
    label: I18n.tr("settings.chatAiDefaultProvider")
  }, {
    key: "addChatAiProvider",
    category: "chatAi",
    kind: "action",
    label: I18n.tr("settings.chatAiProviders.add")
  }].concat(ChatAi.known.reduce((rows, provider, index) => rows.concat([{
    key: "chatAiProvider:" + provider.id,
    category: "chatAi",
    kind: "chatAiProvider",
    provider: provider,
    providerId: provider.id,
    label: provider.name,
    separator: true
  }, {
    key: "chatAiModel:" + provider.id,
    category: "chatAi",
    kind: "dropdown",
    providerId: provider.id,
    label: I18n.tr("settings.chatAi.model")
  }]), []))

  // A provider's models to pick from, the one set first when its list
  // doesn't have it; while there is no list, only the one set, named by how
  // listing them went.
  function chatAiModelOptions(id) {
    const current = ChatAi.providerOf(id)?.model ?? ""
    const models = ChatAi.models[id] ?? []
    if (models.length === 0) return [{ value: current, text: current !== "" ? current : root.chatAiModelsStatus(id) }]
    const options = models.map(model => ({ value: model.id, text: model.name !== model.id ? model.name + "  ·  " + model.id : model.id }))
    return models.some(model => model.id === current) || current === "" ? options : [{ value: current, text: current }].concat(options)
  }

  // Why a provider's models can't be picked from yet, "" when they can.
  function chatAiModelsStatus(id) {
    const status = ChatAi.modelsStatus[id] ?? ""
    const provider = ChatAi.providerOf(id)
    if (status === "ok") return (ChatAi.models[id] ?? []).length > 0 ? "" : I18n.tr("settings.chatAi.models.none")
    if (status === "loading") return I18n.tr("settings.chatAi.models.loading")
    if (status !== "") return I18n.tr("settings.chatAi.models.error", status)
    return provider?.builtin && !ChatAi.hasKey[id] ? I18n.tr("settings.chatAi.models.noKey") : I18n.tr("settings.chatAi.models.loading")
  }

  // What the keys do on a provider's row, on what they are on (see
  // ChatAiProviderRow's stops): type in a field, or remove it.
  function pressChatAiProvider(row, index) {
    const stop = row.provider.builtin ? ["key"][index] : ["name", "url", "key", "remove"][index]
    if (stop === "remove") ChatAi.remove(row.providerId)
    else if (stop) root.editKey = row.key + ":" + stop
  }

  // A field of a provider typed in: the key goes to the keyring (empty, it
  // is taken out), the rest to the settings, a new address listing the
  // models again. False for a refused value (no name, or an address that
  // isn't a web one).
  function commitChatAiProvider(row, field, text) {
    if (field === "key") {
      const key = text.trim()
      // A saved key is only replaced or removed once confirmed (see
      // pendingKey); an empty field with no key saved changes nothing.
      if (ChatAi.hasKey[row.providerId]) {
        root.pendingKey = { providerId: row.providerId, key: key }
        // On Cancel, the safe answer.
        root.toggleFocus = 1
      } else if (key !== "") {
        ChatAi.setKey(row.providerId, key)
      }
      return true
    }
    const fields = {}
    fields[field] = text.trim()
    if (!Settings.setChatAiProvider(row.provider.index, fields)) return false
    if (field === "url") ChatAi.forgetModels(row.providerId)
    return true
  }

  // A change of a saved API key waiting for its confirmation, { providerId,
  // key } ("" to remove it), or null: the provider's row asks meanwhile. The
  // key is only held here until answered.
  property var pendingKey: null

  // What a provider's row asks about its key: "replace", "remove" or "".
  function askingOf(row) {
    if (!root.pendingKey || root.pendingKey.providerId !== row.providerId) return ""
    return root.pendingKey.key === "" ? "remove" : "replace"
  }

  // The answer to it: Confirm (0) saves or removes the key, Cancel (1) keeps
  // the one there was.
  function answerPendingKey(index) {
    const pending = root.pendingKey
    root.pendingKey = null
    root.toggleFocus = 0
    if (index === 0 && pending) ChatAi.setKey(pending.providerId, pending.key)
  }

  // Adds an OpenAI-compatible provider, selects its row and starts typing its
  // name.
  function addChatAiProvider() {
    if (!Settings.addChatAiProvider(I18n.tr("settings.chatAiProviders.new"), "https://api.example.com/v1")) return
    const added = Settings.chatAiProviders[Settings.chatAiProviders.length - 1]
    const key = "chatAiProvider:" + added.id
    Qt.callLater(() => {
      const index = root.rows.findIndex(row => row.key === key)
      if (index < 0) return
      root.selected = index
      root.toggleFocus = 0
      root.editKey = key + ":name"
    })
  }

  // The App opacity tab's apps with an opacity of their own: the row adding
  // one, picked among the apps with a window open, then a row for each (see
  // AppOpacityRow), by name, so one is easy to find. `appIndex` is the app's
  // place in Settings.appOpacities.
  readonly property var appOpacityRows: [{ key: "appOpacityAdd", category: "appOpacity", kind: "dropdown", label: I18n.tr("settings.appOpacity.add") }]
    .concat(Settings.appOpacities
      .map((app, index) => ({ key: "appOpacity:" + app.class, category: "appOpacity", kind: "appOpacity", app: app, appIndex: index, label: DesktopEntries.byId(app.class)?.name || app.class }))
      .sort((a, b) => a.label.localeCompare(b.label)))

  // An app's icon, from its desktop entry or else its class, "" for none.
  function appIcon(appClass) {
    const icon = DesktopEntries.byId(appClass)?.icon ?? ""
    if (icon.startsWith("/")) return "file://" + icon
    return Quickshell.iconPath(icon !== "" ? icon : appClass, true)
  }

  // Moves the opacity the keys are on, in an opacity row (see
  // AppOpacityRow's focusIndex: 0 and 2 are the sliders), `direction` steps
  // of 5 % (`steps` times); not one following another.
  function stepAppOpacity(row, direction, steps) {
    if (root.toggleFocus !== 0 && root.toggleFocus !== 2) return
    const field = root.toggleFocus === 2 ? "inactive" : "active"
    if (root.sameOf(row, field)) return
    const [low, high] = Settings.limits.appOpacity
    const value = Math.round(Math.max(low, Math.min(high, root.opacityOf(row, field) + direction * 0.05 * steps)) * 100) / 100
    root.setOpacity(row, field, value)
  }

  // An opacity row's value, "active" or "inactive", as it applies: the
  // windows' general one (the Hyprland tab's row: its own, or the shell's
  // opacity it follows), or an app's (its own, or the general one it
  // follows).
  function opacityOf(row, field) {
    const general = field === "active" ? HyprlandWindows.activeOpacity : HyprlandWindows.inactiveOpacity
    if (row.general) return general
    return root.sameOf(row, field) ? general : (row.app?.[field] ?? 1)
  }

  // Whether that value follows another (see opacityOf).
  function sameOf(row, field) {
    if (row.general) return Settings[field === "active" ? "windowActiveOpacitySame" : "windowInactiveOpacitySame"]
    return row.app?.[field + "Same"] ?? false
  }

  function toggleSame(row, field) {
    if (row.general) Settings.set(field === "active" ? "windowActiveOpacitySame" : "windowInactiveOpacitySame", !root.sameOf(row, field))
    else Settings.setAppOpacity(row.appIndex, { [field + "Same"]: !root.sameOf(row, field) })
  }

  function setOpacity(row, field, value) {
    if (root.sameOf(row, field)) return
    if (row.general) Settings.set(field === "active" ? "windowActiveOpacity" : "windowInactiveOpacity", value)
    else Settings.setAppOpacity(row.appIndex, { [field]: value })
  }

  // An app's name, from its desktop entry, with its class after it when that
  // says something else; the class alone without an entry.
  function appName(appClass) {
    const entry = DesktopEntries.byId(appClass)
    if (!entry || !entry.name) return appClass
    return entry.name.toLowerCase() === appClass.toLowerCase() ? entry.name : entry.name + " (" + appClass + ")"
  }

  // The classes of the apps with a window open, as Hyprland gives them, for
  // the row adding an app opacity: looked up each time the App opacity tab
  // shows.
  property var openClasses: []

  // (And whether each chat AI provider has a key, and its models, each time
  // its page shows.)
  onPageChanged: {
    if (root.page === "appOpacity") clientsProcess.running = true
    if (root.page === "chatAi") ChatAi.refreshKeys()
  }
  // What it shows, for plugins (see SettingsPanelState.shownPage), while open.
  Binding {
    target: SettingsPanelState
    property: "shownPage"
    value: root.open ? root.settingsPage : ""
  }
  Binding {
    target: SettingsPanelState
    property: "screenName"
    value: root.targetScreen?.name ?? ""
  }
  Binding {
    target: SettingsPanelState
    property: "panelWidth"
    value: root.panel.width
  }
  Binding {
    target: SettingsPanelState
    property: "panelX"
    value: root.panelX
  }
  Binding {
    target: SettingsPanelState
    property: "inBar"
    value: root.hostSlot !== null
  }
  Component.onDestruction: SettingsPanelState.shownPage = ""

  Component.onCompleted: {
    if (root.page === "appOpacity") clientsProcess.running = true
    // (Listed on every opening, so an application just installed is offered.)
    DefaultApps.refresh()
    // (And the login screen's themes, for one just installed, showing the
    // one in use rather than one picked before.)
    LoginScreen.picked = ""
    LoginScreen.refresh()
    if (root.page === "chatAi") ChatAi.refreshKeys()
  }

  Process {
    id: clientsProcess
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.openClasses = Array.from(new Set(JSON.parse(text).map(client => client.class).filter(appClass => appClass)))
        } catch (error) {
          root.openClasses = []
        }
      }
    }
  }

  // The apps that can be added: those open without an opacity of their own
  // yet, by name, after a first entry saying to pick one.
  readonly property var appOpacityOptions: [{ value: "", text: I18n.tr("settings.appOpacity.pick") }].concat(root.openClasses
    .filter(appClass => !Settings.appOpacities.some(app => app.class === appClass))
    .map(appClass => ({ value: appClass, text: root.appName(appClass) }))
    .sort((a, b) => a.text.localeCompare(b.text)))

  // The Other apps tab's added apps (after its row of the other apps), a row each,
  // and the row adding one. `appIndex` is its app's place in
  // Settings.matugenApps.
  readonly property var matugenAppRows: Settings.matugenApps.map((app, index) => ({
    key: "matugenApp:" + index,
    category: "themeApps",
    kind: "matugenApp",
    app: app,
    appIndex: index
  })).concat([{ key: "addMatugenApp", category: "themeApps", kind: "action", label: I18n.tr("settings.matugenApps.add") }])

  // The fields of an added app's row, by its focusIndex (see ThemeAppRow).
  readonly property var matugenAppFields: ["", "name", "template", "output", "hook"]

  // What the keys do on an added app's row, on what they are on: switch it
  // on or off, type in one of its fields, or remove it.
  function pressMatugenApp(row, index) {
    if (index === 0) Settings.setMatugenApp(row.appIndex, { on: !row.app.on })
    else if (index >= 1 && index <= 4) root.editKey = row.key + ":" + root.matugenAppFields[index]
    else if (index === 5) Settings.removeMatugenApp(row.appIndex)
  }

  // Adds an app, selects its row and starts typing its name.
  function addMatugenApp() {
    Settings.addMatugenApp(I18n.tr("settings.matugenApps.new"))
    const key = "matugenApp:" + (Settings.matugenApps.length - 1)
    Qt.callLater(() => {
      const index = root.rows.findIndex(row => row.key === key)
      if (index < 0) return
      root.selected = index
      root.toggleFocus = 1
      root.editKey = key + ":name"
    })
  }

  // What the keys do on an engine row, on what they are on (see
  // SearchEngineRow's focusIndex): switch it on or off, type in its name or
  // address, or remove it. The same on a web app's row, which also has a
  // button switching whether it opens in a floating window.
  function pressEngine(row, index) {
    if (index === 0) root.setEngine(row, { on: !row.engine.on })
    else if (index === 1) root.editKey = row.key + ":name"
    else if (index === 2) root.editKey = row.key + ":url"
    else if (index === 3 && row.webApp) Settings.setWebApp(row.engineIndex, { floating: !row.engine.floating })
    else if (index === (row.webApp ? 4 : 3)) root.removeEngine(row)
  }

  // Moves the engine or web app of `row` `steps` places, the selection going
  // with it.
  function moveEngine(row, steps) {
    const list = row.webApp ? Settings.webApps : Settings.launcherEngines
    const target = Math.max(0, Math.min(list.length - 1, row.engineIndex + steps))
    root.selectedKey = (row.webApp ? "webApp:" : "engine:") + target
    if (row.webApp) Settings.moveWebApp(row.engineIndex, steps)
    else Settings.moveEngine(row.engineIndex, steps)
  }

  // Adds a web app with a name and an address to be replaced, selects its
  // row and starts typing its name.
  function addWebApp() {
    if (!Settings.addWebApp(I18n.tr("settings.webApps.new"), "https://example.com")) return
    const key = "webApp:" + (Settings.webApps.length - 1)
    Qt.callLater(() => {
      const index = root.rows.findIndex(row => row.key === key)
      if (index < 0) return
      root.selected = index
      root.toggleFocus = 1
      root.editKey = key + ":name"
    })
  }

  // Adds a search engine with a name and an address to be replaced, selects
  // its row and starts typing its name.
  function addEngine() {
    if (!Settings.addEngine(I18n.tr("settings.launcherEngines.new"), "https://example.com/search?q=%s")) return
    const key = "engine:" + (Settings.launcherEngines.length - 1)
    Qt.callLater(() => {
      const index = root.rows.findIndex(row => row.key === key)
      if (index < 0) return
      root.selected = index
      root.toggleFocus = 1
      root.editKey = key + ":name"
    })
  }

  // The pop-up positions, named in the current language.
  readonly property var positionOptions: Settings.choices.notificationPosition
    .map(name => ({ value: name, text: I18n.tr("settings.position." + name) }))

  // The window title tabs' places, named in the current language, each with
  // its PositionIcon ("tab-<side>-<start|center|end>": "rightTop" is the
  // right side's start).
  readonly property var titleTabPositionOptions: Settings.choices.windowTitleTabPosition
    .map(name => {
      const parts = name.match(/^(top|bottom|left|right)(.*)$/)
      const along = ({ Left: "start", Top: "start", Center: "center", Right: "end", Bottom: "end" })[parts[2]]
      return { value: name, text: I18n.tr("settings.windowTitleTabPosition." + name), icon: "tab-" + parts[1] + "-" + along }
    })

  // The OSD positions, named in the current language.
  readonly property var osdPositionOptions: Settings.osdPositions
    .map(name => ({ value: name, text: I18n.tr("settings.position." + name) }))

  // The pickers' carousel styles, named in the current language.
  readonly property var carouselOptions: Settings.carouselStyles
    .map(name => ({ value: name, text: I18n.tr("settings.carousel." + name) }))

  // The wallpaper transitions, named in the current language.
  readonly property var transitionOptions: Settings.choices.wallpaperTransition
    .map(name => ({ value: name, text: I18n.tr("settings.transition." + name) }))

  // The choices of the theme rows (mode, widget background, and the
  // "Automatique" palette style, starting color and accent), named in the
  // current language; the accents show their color from the current palette.
  readonly property var matugenOptions: ({
    themeMode: Settings.choices.themeMode.map(name => ({ value: name, text: I18n.tr("settings.themeMode." + name) })),
    matugenScheme: Settings.choices.matugenScheme.map(name => ({ value: name, text: I18n.tr("settings.matugenScheme." + name) })),
    matugenSource: Settings.choices.matugenSource.map(name => ({ value: name, text: I18n.tr("settings.matugenSource." + name) })),
    matugenAccent: Settings.choices.matugenAccent.map(name => ({ value: name, text: I18n.tr("settings.matugenAccent." + name), swatch: GeneratedColors.matugenAccents[name] })),
    themePill: Settings.choices.themePill.map(name => ({ value: name, text: I18n.tr("settings.themePill." + name) }))
  })

  // The rows that only apply to the "Automatique" theme.
  readonly property var matugenAutoRows: ["matugenScheme", "matugenSource", "matugenContrast", "matugenLightness", "matugenAccent"]

  // The fixed theme's accents, as color dots, after its own default one
  // (none but the default while another kind of theme is used), and the
  // one of them in use: the default for a color the theme doesn't have.
  readonly property var themeAccentOptions: [{ value: "default", text: I18n.tr("settings.themeAccent.default") }]
    .concat(ThemePresets.accentNames
      .filter(name => ThemeState.active.accents?.[name] !== undefined)
      .map(name => ({ value: name, text: "", swatch: ThemeState.active.accents[name] })))
  readonly property string themeAccentCurrent: root.themeAccentOptions.some(option => option.value === Settings.themeAccent) ? Settings.themeAccent : "default"

  // The value a buttons or dropdown row shows as current.
  function currentOf(row) {
    if (row.key === "themeAccent") return root.themeAccentCurrent
    if (row.key === "widgetPick") return SettingsPanelState.widgetPage
    if (row.key === "panelPick") return SettingsPanelState.panelPage
    // Adding an app holds no value of its own.
    if (row.key === "appOpacityAdd") return ""
    if (row.key.startsWith("chatAiModel:")) return ChatAi.providerOf(row.providerId)?.model ?? ""
    if (row.key === "chatAiDefaultProvider") return ChatAi.defaultProviderId
    // Unset, the main monitor is the first one.
    if (row.key === "mainMonitor") return Matugen.mainMonitor
    if (row.key === "barMonitor") return Settings.activeBarMonitor
    if (row.key === "dockPosition") return Settings.activeDockPosition
    if (row.key === "monitorMode") return MonitorLayout.focused?.mode ?? ""
    if (row.key === "monitorScale") return MonitorLayout.focused?.scale ?? 1
    if (row.key === "monitorMirror") return MonitorLayout.focusedMirror
    if (row.key === "monitorDepth") return MonitorLayout.focused?.bitdepth ?? 8
    if (row.key === "monitorHdr") return MonitorLayout.focused?.hdr ?? false
    return Settings.get(row.key)
  }

  // The Nerd Font families installed (the shell's icons are Nerd Font glyphs),
  // plus the current one if it isn't among them, e.g. set by hand. Any other
  // installed family can be set with `ipc call settings choose fontFamily` (or monoFontFamily).
  // Qt only looks at the installed fonts when the shell starts, so a font
  // installed or removed since needs a restart. Made when the panel opens
  // rather than bound to the current font: picking a font must not change the
  // list under the pointer.
  property var fontOptions: []

  // The same list for the terminal font, kept to the families fontconfig
  // flags as monospace (a "Propo" Nerd Font or a proportional one patched
  // with icons is left out).
  property var monoFontOptions: []
  property var monoFamilies: []

  function refreshFontOptions() {
    const names = Qt.fontFamilies().filter(name => name.includes("Nerd Font"))
    const interfaceNames = names.slice()
    if (!interfaceNames.includes(Settings.fontFamily)) interfaceNames.push(Settings.fontFamily)
    root.fontOptions = interfaceNames.sort().map(name => ({ value: name, text: name }))
    const monoNames = names.filter(name => root.monoFamilies.includes(name))
    if (!monoNames.includes(Settings.monoFontFamily)) monoNames.push(Settings.monoFontFamily)
    root.monoFontOptions = monoNames.sort().map(name => ({ value: name, text: name }))
    monoFamiliesProcess.running = true
  }

  // The monospace families fontconfig knows (a line can list several names
  // of one font, separated by commas).
  Process {
    id: monoFamiliesProcess
    command: ["fc-list", ":spacing=mono", "family"]
    stdout: StdioCollector {
      onStreamFinished: {
        const families = Array.from(new Set(text.split(/[\n,]/).map(name => name.trim()).filter(name => name.length > 0)))
        const changed = families.join("|") !== root.monoFamilies.join("|")
        root.monoFamilies = families
        if (changed) root.refreshFontOptions()
      }
    }
  }

  // Which buttons of a toggle row are on, by setting key.
  function checkedOf(row) {
    const checked = {}
    for (const toggle of row.toggles ?? []) checked[toggle.key] = Settings.get(toggle.key) === true
    return checked
  }

  // The button of the selected toggle row the keys are on.
  property int toggleFocus: 0

  // The capitalizations, named in the current language.
  readonly property var capsOptions: Settings.choices.fontCaps
    .map(name => ({
      value: name,
      text: I18n.tr("settings.caps." + name),
      capitalization: name === "small" ? Font.SmallCaps : Font.MixedCase
    }))

  // An "action" row's button: what it says, and what it does.
  function actionButtonText(row) {
    if (row.goTo) return I18n.tr("settings.search.open")
    if (row.key === "notificationActions") return I18n.tr("settings.notificationActions.manage", NotificationActions.rules.length)
    if (row.key === "addEngine") return I18n.tr("settings.launcherEngines.addButton")
    if (row.key === "addWebApp") return I18n.tr("settings.launcherEngines.addButton")
    if (row.key === "customCopy") return I18n.tr("settings.custom.copyButton")
    if (row.key === "monitorIdentify") return I18n.tr("settings.monitors.identifyButton")
    // (No button while the theme picked is the one in use, or the password is asked.)
    if (row.key === "addMatugenApp") return I18n.tr("settings.launcherEngines.addButton")
    if (row.key === "addChatAiProvider") return I18n.tr("settings.launcherEngines.addButton")
    if (row.key.startsWith("dockPinned:")) return I18n.tr("settings.worldClocks.remove")
    // A plugin's action row (see PluginBase.settingsRows).
    if (row.buttonText !== undefined) return row.buttonText
    return ""
  }

  // The profile whose deletion or saving is waiting for a confirmation ("" for
  // none), and which of the two ("delete" or "save"): its row then asks, with
  // Confirm and Cancel instead of its buttons.
  property string confirmProfile: ""
  property string confirmProfileAction: "delete"

  // The buttons of a profile's row, each with the `id` of what it does:
  // apply it; save the current settings into it (the one used last only);
  // delete it (not the built-in one); or, while asking, confirm and cancel.
  function profileButtons(row) {
    if (root.confirmProfile === row.profile) return [
      { id: "confirm", text: I18n.tr("common.confirm"), enabled: true },
      { id: "cancel", text: I18n.tr("common.cancel"), enabled: true }
    ]
    const buttons = [{ id: "apply", text: I18n.tr("settings.profiles.apply"), enabled: true }]
    if (row.profile === Profiles.factory) return buttons
    if (row.profile === Profiles.current) buttons.push({ id: "save", text: I18n.tr("settings.profiles.saveCurrent"), enabled: true, highlight: Profiles.modified })
    buttons.push({ id: "delete", text: I18n.tr("settings.profiles.delete"), enabled: true })
    return buttons
  }

  // Asks to delete or save (`action`) a profile, not the built-in one, with
  // the focus on Cancel.
  function askProfile(name, action) {
    if (name === Profiles.factory) return
    root.confirmProfileAction = action
    root.confirmProfile = name
    root.toggleFocus = 1
  }

  // Presses button `index` of a profile's row.
  function pressProfile(row, index) {
    const id = root.profileButtons(row)[index]?.id
    if (id === "apply") Profiles.apply(row.profile)
    else if (id === "save" || id === "delete") root.askProfile(row.profile, id)
    else if (id === "confirm") {
      root.confirmProfile = ""
      if (root.confirmProfileAction === "save") Profiles.save(row.profile)
      else Profiles.remove(row.profile)
    } else if (id === "cancel") root.confirmProfile = ""
  }

  function runAction(row) {
    if (row.goTo) root.goTo(row.goTo, row.goToKey ?? "")
    if (row.key === "notificationActions") NotificationActionsState.open(true)
    if (row.key === "addEngine") root.addEngine()
    if (row.key === "addWebApp") root.addWebApp()
    if (row.key === "customCopy") root.copyToCustom()
    if (row.key === "monitorIdentify") MonitorLayout.identify()
    if (row.key === "addMatugenApp") root.addMatugenApp()
    if (row.key === "addChatAiProvider") root.addChatAiProvider()
    if (row.key.startsWith("dockPinned:")) Settings.unpinDockApp(row.pinnedId)
    if (typeof row.run === "function") row.run()
  }

  // Makes the custom theme's colors those of the theme in use (without its
  // widget background level, which the custom theme applies too).
  function copyToCustom() {
    const colors = ThemeState.active.baseColors ?? GeneratedColors.matugenBaseColors
    Settings.set("customBackground", String(colors.backgroundColor))
    Settings.set("customPill", String(colors.pillColor))
    Settings.set("customBorder", String(colors.borderColor))
    Settings.set("customText", String(colors.textColor))
    Settings.set("customAccent", String(colors.accentColor))
  }

  // Whether row `row` can be adjusted right now.
  function rowEnabled(row) {
    // A row a plugin makes can say (see PluginBase.settingsRows).
    if (typeof row.enabled === "function") return row.enabled()
    // A provider's model is picked from its list, once there is one.
    if (row.key.startsWith("chatAiModel:")) return root.chatAiModelsStatus(row.providerId) === ""
    if (row.key === "barAutoHideDelay") return Theme.barAutoHide
    if (row.key === "frameBarSideRow") return Theme.frameSize > 0
    if (row.key === "frameRadius") return Theme.frameSize > 0 && !Settings.frameRadiusSame
    if (row.key === "barRadius") return Theme.barStyle === "full" && !Settings.barRadiusSame
    if (row.key === "dockAutoHideDelay") return Settings.dockAutoHide
    if (row.key === "windowTitleTabHeight" || row.key === "windowTitleTabPosition") return Settings.windowTitleTabs
    if (["windowShadowRange", "windowShadowPower", "windowShadowOpacity"].includes(row.key)) return Settings.windowShadow
    if (row.key === "barMonitor") return !Settings.barAllMonitors
    // A click action opening a web app has no terminal or floating option.
    if (root.webAppActionOf(row) !== null) return false
    if (row.key === "monitorBrightness") return MonitorLayout.focused?.hdr || !MonitorLayout.brightnessIgnored[MonitorLayout.focused?.name]
    if (row.key.startsWith("monitor") && row.kind !== "action") return MonitorLayout.focused !== null
    // A font size only matters while its sync is on.
    if (row.key === "appFontSize") return Settings.appFontSync
    if (row.key === "borderOpaqueRow") return Theme.borderWidth > 0
    if (row.key === "animationDuration") return Settings.animations
    if (row.key === "hyprlandAnimationDuration") return Settings.hyprlandAnimations && !Settings.hyprlandAnimationSame
    if (["hyprlandWindowStyle", "hyprlandWorkspaceStyle"].includes(row.key)) return Settings.hyprlandAnimations
    if (row.key === "curvedJoinsRow") return Theme.panelGap <= 0 && Theme.borderWidth === 0
    // Hyprland's blur options only matter while the blur is on.
    if (root.blurRows.includes(row.key)) return Settings.blur
    // A window value following the shell's has nothing of its own to set.
    if (row.key === "windowBorderWidth") return !Settings.windowBorderSame
    if (row.key === "windowRounding") return !Settings.windowRoundingSame
    if (row.key === "dockSpacing") return !Settings.dockSpacingSame
    if (row.key === "windowGapsIn") return !Settings.windowGapsInSame
    if (row.key === "curvedJoinsRadiusSameRow") return Theme.panelGap <= 0 && Theme.curvedJoins
    if (row.key === "curvedJoinsRadius") return Theme.panelGap <= 0 && Theme.curvedJoins && !Settings.curvedJoinsRadiusSame
    // The folder only matters while Bing's picture of the day is downloaded.
    if (row.key === "bingWallpaperFolder") return Settings.bingWallpapers
    if (row.key === "workspaceCount") return !Settings.workspaceCountFromHyprland
    // Only the app switcher's cards have room for a window's picture.
    if (row.key === "switcherPreviewsRow") return Settings.switcherOrientation === "horizontal"
    // An OSD following the General tab has nothing of its own to set, and
    // one in the center of the screen touches no edge.
    if (row.key === "volumeOsdPosition") return !Settings.volumeOsdSame
    if (row.key === "lockKeysOsdPosition") return !Settings.lockKeysOsdSame
    if (row.key === "osdMargin") return Settings.osdPosition !== "center-center"
    if (row.key === "volumeOsdMargin") return !Settings.volumeOsdSame && Settings.volumeOsdPosition !== "center-center"
    if (row.key === "lockKeysOsdMargin") return !Settings.lockKeysOsdSame && Settings.lockKeysOsdPosition !== "center-center"
    // A fixed theme doesn't take its colors from the wallpaper.
    if (root.matugenAutoRows.includes(row.key)) return ThemeState.active.kind === "auto"
    // Only the "Automatique" theme and the fixed ones with a light version
    // can be light or dark.
    if (row.key === "themeMode") return ThemeState.active.hasLight
    if (row.key === "themeAccent") return ThemeState.active.kind === "fixed"
    if (row.key === "themeExactAppsRow") return ThemeState.active.kind !== "auto"
    return true
  }

  // The label of slider `row`: the workspace count's names the focused
  // monitor while the counts are per monitor.
  // The choices of default application row `row`: the installed
  // applications of its kind, the web apps that can compose a mail for the
  // mail client, and the saved one, marked missing, when it is neither.
  function defaultAppOptions(row) {
    const options = (DefaultApps.candidates[row.defaultApp] ?? []).map(app => ({ value: app.id, text: app.name }))
    if (row.defaultApp === "mail") {
      for (const app of DefaultApps.mailWebApps) options.push({ value: "webapp:" + app.name, text: I18n.tr("settings.defaultApps.webApp", app.name) })
    }
    // (Not marked missing while the applications are still being listed.)
    const saved = Settings.get(row.key)
    const name = saved.replace(/^webapp:/, "").replace(/\.desktop$/, "")
    if (!options.some(option => option.value === saved)) options.push({ value: saved, text: DefaultApps.candidates[row.defaultApp] ? I18n.tr("settings.defaultApps.missing", name) : name })
    return options
  }

  // The main monitor's choices: each connected monitor (and the saved one,
  // when it isn't connected right now).
  readonly property var mainMonitorOptions: {
    const names = Hyprland.monitors.values.map(monitor => monitor.name)
    if (Settings.mainMonitor !== "" && !names.includes(Settings.mainMonitor)) names.push(Settings.mainMonitor)
    return names.map(name => ({ value: name, text: name }))
  }

  // For a widget's "run it in a terminal" or "floating window" row, the web
  // app its click action opens (see WidgetActions.webAppOf), else null.
  function webAppActionOf(row) {
    const id = WidgetActions.ids.find(id => row.key === WidgetActions.keyOf(id) + "TerminalRow" || row.key === WidgetActions.keyOf(id) + "FloatingRow")
    return id !== undefined ? WidgetActions.webAppOf(Settings.get(WidgetActions.keyOf(id))) : null
  }

  // The choices of the monitor that keeps the bar: each connected monitor.
  readonly property var barMonitorOptions: Hyprland.monitors.values.map(monitor => ({ value: monitor.name, text: monitor.name }))

  // The range of a slider: its own (a monitor's brightness), else the setting's.
  function rangeOf(row) {
    return row.range ?? Settings.limits[row.key]
  }

  // Sets what a slider row controls: the monitor's brightness, or its setting.
  function setSlider(row, value) {
    if (row.key === "monitorBrightness") MonitorLayout.setBrightness(value)
    else Settings.set(row.key, value)
  }

  function sliderLabelOf(row) {
    if (row.key === "workspaceCount" && Settings.workspacesPerMonitor && Hyprland.focusedMonitor)
      return I18n.tr("settings.workspaceCount.monitor", Hyprland.focusedMonitor.name)
    if (row.key === "monitorBrightness" && MonitorLayout.focused?.hdr) return I18n.tr("settings.monitors.brightnessHdr", MonitorLayout.focused.name)
    return row.label
  }

  // What slider `row` shows: its setting's value, or for the workspace
  // count while it follows the Hyprland config, the count the bar shows, and
  // for the curves' radius while it follows the widgets', theirs.
  function sliderValueOf(row) {
    if (row.key === "monitorBrightness") return MonitorLayout.focusedBrightness ?? 0
    if (row.key === "workspaceCount" && Settings.workspacesPerMonitor) return Hyprland.focusedMonitor ? Settings.workspaceCountFor(Hyprland.focusedMonitor.name) : Settings.workspaceCount
    if (row.key === "workspaceCount") return WorkspaceRules.shownCount
    if (row.key === "curvedJoinsRadius") return Theme.joinRadius
    if (row.key === "frameRadius") return Theme.frameRadius
    if (row.key === "barRadius") return Theme.barRadius
    if (row.key === "windowBorderWidth") return HyprlandWindows.borderSize
    if (row.key === "windowRounding") return HyprlandWindows.rounding
    if (row.key === "windowGapsIn") return HyprlandWindows.gapsIn
    return Settings.get(row.key)
  }

  // The rows of Hyprland's blur options (see rowEnabled()).
  readonly property var blurRows: ["blurSize", "blurPasses", "blurVibrancy", "blurContrast", "blurBrightness", "blurNoise", "blurXrayRow", "blurVariant", "blurAcrylicAberration", "blurAcrylicBulb", "blurAcrylicClarity", "blurAcrylicRefraction", "blurAcrylicTint", "blurAcrylicTintAlpha", "blurAuroraColor1", "blurAuroraColor1Alpha", "blurAuroraColor2", "blurAuroraColor2Alpha", "blurAuroraIntensity", "blurAuroraSpeed", "blurDropsSpeed", "blurFluidColor", "blurFluidColorAlpha", "blurFluidDistortion", "blurFluidFill", "blurFluidMass", "blurFluidPrecision", "blurFluidSpeed", "blurFluidTurbulence", "blurHazeIntensity", "blurHazeIridescence", "blurShimmerSpeed", "blurRippleDuration", "blurRippleRadius", "blurRippleStrength", "blurRippleWidth", "blurWaterDamping", "blurWaterDuration", "blurWaterRadius", "blurWaterSpeed", "blurWaterStrength", "blurGlassRefraction", "blurGlassRoughness", "blurGlassSize"]

  // Why `row` is disabled right now, for its tooltip; "" when it isn't.
  function disabledReasonOf(row) {
    if (row.key === "monitorBrightness" && !root.rowEnabled(row)) return I18n.tr("settings.monitors.brightnessIgnored")
    if (row.key.startsWith("chatAiModel:")) return root.chatAiModelsStatus(row.providerId)
    if (root.blurRows.includes(row.key) && !Settings.blur) return I18n.tr("settings.blur.disabledOff")
    if (row.key === "windowBorderWidth" && Settings.windowBorderSame) return I18n.tr("settings.windowBorderSame.disabled")
    if (row.key === "windowRounding" && Settings.windowRoundingSame) return I18n.tr("settings.windowRoundingSame.disabled")
    if (row.key === "dockSpacing" && Settings.dockSpacingSame) return I18n.tr("settings.dockSpacingSame.disabled")
    if (row.key === "windowGapsIn" && Settings.windowGapsInSame) return I18n.tr("settings.windowGapsInSame.disabled")
    if (row.key === "appFontSize" && !Settings.appFontSync) return I18n.tr("settings.fontSize.disabled")
    if (row.key === "barMonitor" && Settings.barAllMonitors) return I18n.tr("settings.barMonitor.disabled")
    if (typeof row.enabled === "function" && !row.enabled()) return row.disabledReason ?? ""
    if (root.webAppActionOf(row) !== null) return I18n.tr("settings.widgetAction.webAppDisabled")
    if (row.key === "barAutoHideDelay" && !Theme.barAutoHide) return I18n.tr("settings.barAutoHide.disabledOff")
    if ((row.key === "frameBarSideRow" || row.key === "frameRadius") && Theme.frameSize <= 0) return I18n.tr("settings.frameBarSide.disabled")
    if (row.key === "frameRadius" && Settings.frameRadiusSame) return I18n.tr("settings.frameRadiusSame.disabled")
    if (row.key === "barRadius" && Theme.barStyle !== "full") return I18n.tr("settings.barRadius.disabled")
    if (row.key === "barRadius" && Settings.barRadiusSame) return I18n.tr("settings.barRadiusSame.disabled")
    if (row.key === "dockAutoHideDelay" && !Settings.dockAutoHide) return I18n.tr("settings.dockAutoHide.disabledOff")
    if ((row.key === "windowTitleTabHeight" || row.key === "windowTitleTabPosition") && !Settings.windowTitleTabs) return I18n.tr("settings.windowTitleTabHeight.disabled")
    if (["windowShadowRange", "windowShadowPower", "windowShadowOpacity"].includes(row.key) && !Settings.windowShadow) return I18n.tr("settings.windowShadow.disabled")
    if (row.key === "animationDuration" && !Settings.animations) return I18n.tr("settings.animationDuration.disabled")
    if (["hyprlandAnimationDuration", "hyprlandWindowStyle", "hyprlandWorkspaceStyle"].includes(row.key) && !Settings.hyprlandAnimations) return I18n.tr("settings.hyprlandAnimations.disabled")
    if (row.key === "hyprlandAnimationDuration" && Settings.hyprlandAnimationSame) return I18n.tr("settings.hyprlandAnimationSame.disabled", Settings.animationDuration)
    if (row.key === "borderOpaqueRow" && Theme.borderWidth === 0) return I18n.tr("settings.borderOpaque.disabledNone")
    if (row.key === "bingWallpaperFolder" && !Settings.bingWallpapers) return I18n.tr("settings.bingWallpaperFolder.disabled")
    if (row.key === "workspaceCount" && Settings.workspaceCountFromHyprland) return I18n.tr("settings.workspaceCount.disabledHyprland")
    if (row.key === "curvedJoinsRow" && Theme.panelGap > 0) return I18n.tr("settings.curvedJoins.disabledGap")
    if ((row.key === "curvedJoinsRadius" || row.key === "curvedJoinsRadiusSameRow") && Theme.panelGap > 0) return I18n.tr("settings.curvedJoins.disabledGap")
    if ((row.key === "curvedJoinsRow" || row.key === "curvedJoinsRadius" || row.key === "curvedJoinsRadiusSameRow") && Theme.borderWidth > 0) return I18n.tr("settings.curvedJoins.disabledBorder")
    if ((row.key === "curvedJoinsRadius" || row.key === "curvedJoinsRadiusSameRow") && !Theme.curvedJoins) return I18n.tr("settings.curvedJoinsRadius.disabledOff")
    if (row.key === "curvedJoinsRadius" && Settings.curvedJoinsRadiusSame) return I18n.tr("settings.curvedJoinsRadius.disabledSame")
    if (row.key === "switcherPreviewsRow" && Settings.switcherOrientation !== "horizontal") return I18n.tr("settings.switcherPreviews.disabled")
    if (["volumeOsdPosition", "volumeOsdMargin"].includes(row.key) && Settings.volumeOsdSame) return I18n.tr("settings.osdSame.disabled")
    if (["lockKeysOsdPosition", "lockKeysOsdMargin"].includes(row.key) && Settings.lockKeysOsdSame) return I18n.tr("settings.osdSame.disabled")
    if (row.key === "osdMargin" && Settings.osdPosition === "center-center") return I18n.tr("settings.osdMargin.disabledCenter")
    if (row.key === "volumeOsdMargin" && Settings.volumeOsdPosition === "center-center") return I18n.tr("settings.osdMargin.disabledCenter")
    if (row.key === "lockKeysOsdMargin" && Settings.lockKeysOsdPosition === "center-center") return I18n.tr("settings.osdMargin.disabledCenter")
    if (root.matugenAutoRows.includes(row.key) && ThemeState.active.kind !== "auto") return I18n.tr("settings.matugen.disabledFixed")
    if (row.key === "themeMode" && ThemeState.active.kind === "custom") return I18n.tr("settings.themeMode.disabledCustom")
    if (row.key === "themeMode" && !ThemeState.active.hasLight) return I18n.tr("settings.themeMode.disabledNoLight")
    if (row.key === "themeAccent" && ThemeState.active.kind !== "fixed") return I18n.tr("settings.themeAccent.disabled")
    if (row.key === "themeExactAppsRow" && ThemeState.active.kind === "auto") return I18n.tr("settings.themeExactApps.disabled")
    return ""
  }

  // The choices of a widget's layout: automatic, vertical, horizontal.
  readonly property var layoutOptions: Settings.choices.cpuLayout.map(name => ({ value: name, text: I18n.tr("settings.layout." + name) }))

  // The options of a buttons or dropdown row.
  function optionsOf(row) {
    if (row.key === "mainMonitor") return root.mainMonitorOptions
    if (row.key === "barMonitor") return root.barMonitorOptions
    if (row.defaultApp) return root.defaultAppOptions(row)
    if (row.key === "monitorMode") return MonitorLayout.focusedModeOptions
    if (row.key === "monitorScale") return MonitorLayout.focusedScaleOptions
    if (row.key === "monitorMirror") return MonitorLayout.focusedMirrorOptions
    if (row.key === "monitorDepth") return MonitorLayout.depthOptions
    if (row.key === "monitorHdr") return MonitorLayout.hdrOptions
    if (row.key === "fontFamily") return root.fontOptions
    if (row.key === "monoFontFamily") return root.monoFontOptions
    if (row.key === "widgetPick") return SettingsPages.widgetPages.map(page => ({ value: page.id, text: page.label }))
    if (row.key === "panelPick") return SettingsPages.panelPages.map(page => ({ value: page.id, text: page.label }))
    if (row.key.startsWith("chatAiModel:")) return root.chatAiModelOptions(row.providerId)
    if (row.key === "chatAiDefaultProvider") return ChatAi.known.map(provider => ({ value: provider.id, text: provider.name }))
    if (row.key === "appOpacityAdd") return root.appOpacityOptions
    if (row.key === "hyprlandWindowStyle" || row.key === "hyprlandWorkspaceStyle") return Settings.choices[row.key]
      .map(name => ({ value: name, text: I18n.tr("settings.hyprlandStyle." + name) }))
    if (row.key === "windowTitleTabPosition") return root.titleTabPositionOptions
    if (row.key === "fontCaps") return root.capsOptions
    if (row.key === "wallpaperTransition") return root.transitionOptions
    if (row.key === "wallpaperCarousel" || row.key === "themeCarousel") return root.carouselOptions
    if (root.matugenOptions[row.key] !== undefined) return root.matugenOptions[row.key]
    if (row.key === "themeAccent") return root.themeAccentOptions
    if (row.key === "notificationPosition") return root.positionOptions
    if (["osdPosition", "volumeOsdPosition", "lockKeysOsdPosition"].includes(row.key)) return root.osdPositionOptions
    if (row.key === "barStyle") return root.barStyleOptions
    if (row.key === "barPosition") return root.barPositionOptions
    if (row.key === "dockPosition") return root.dockPositionOptions
    if (row.key === "launcherTab") return root.launcherTabOptions
    if (row.key === "clockDate") return root.clockDateOptions
    if (row.key.endsWith("Layout") && Settings.choices[row.key]) return root.layoutOptions
    if (row.key === "switcherOrientation") return root.switcherOrientationOptions
    if (row.key === "switcherScope") return root.switcherScopeOptions
    if (row.key === "dockMonitors") return root.dockMonitorsOptions
    if (row.key === "dockApps") return root.dockAppsOptions
    if (row.key === "dockSize") return root.dockSizeOptions
    if (row.key === "blurVariant") return root.blurVariantOptions
    if (row.key === "agentDefault") return root.agentDefaultOptions
    if (row.key === "agentClick" || row.key === "agentMiddleClick") return root.agentClickOptions
    if (Settings.choices[row.key] === Settings.panelPlacements) return root.placementOptions
    if (row.key === "panelPlacement") return root.allPlacementOptions
    // A plugin's choice: each value named by the text `<optionPrefix>.<value>`.
    if (row.optionPrefix && Settings.choices[row.key]) return Settings.choices[row.key].map(name => ({ value: name, text: I18n.tr(row.optionPrefix + "." + name) }))
    return []
  }

  // Whether the bar has one background behind all its widgets ("full") or
  // each widget pill has its own ("widgets"), named in the current language.
  readonly property var barStyleOptions: Settings.choices.barStyle
    .map(name => ({ value: name, text: I18n.tr("settings.barStyle." + name) }))

  // Which edge of the screen the bar is on, named in the current language.
  readonly property var barPositionOptions: Settings.choices.barPosition
    .map(name => ({ value: name, text: I18n.tr("settings.barPosition." + name) }))
  // The dock's edges, named as the bar's, its corners along the top or
  // bottom edge, as the OSDs', and those along a side edge, drawn as an
  // upright tab against that side, at its start or end; not those on the
  // bar's edge, which the dock can't share.
  readonly property var dockPositionOptions: Settings.choices.dockPosition
    .filter(name => !Settings.dockOnBarEdge(name))
    .map(name => {
      const parts = name.split("-")
      if (parts.length === 1) return { value: name, text: I18n.tr("settings.barPosition." + name) }
      if (parts[0] === "top" || parts[0] === "bottom") return { value: name, text: I18n.tr("settings.position." + name) }
      return { value: name, text: I18n.tr("settings.dockPosition." + name), icon: "tab-" + parts[0] + "-" + (parts[1] === "top" ? "start" : "end") }
    })

  // Where a panel can open, named in the current language.
  readonly property var placementOptions: Settings.panelPlacements
    .map(name => ({ value: name, text: root.placementText(name) }))

  // The same for every panel at once, and "each" for when they differ.
  readonly property var allPlacementOptions: Settings.choices.panelPlacement
    .map(name => ({ value: name, text: root.placementText(name) }))

  // A placement's name in the current language: against a side bar, the
  // bar's (and the opposite edge's) "left" and "right" ends are its top and
  // bottom ones.
  function placementText(name) {
    const along = Theme.barVertical && /^(bar|opposite)-(left|right)$/.test(name)
    return I18n.tr("settings.placement." + name + (along ? ".side" : ""))
  }

  // The app switcher's directions, named in the current language.
  readonly property var switcherOrientationOptions: Settings.choices.switcherOrientation
    .map(name => ({ value: name, text: I18n.tr("settings.switcherOrientation." + name) }))

  // Which windows the app switcher lists, named in the current language.
  readonly property var switcherScopeOptions: Settings.choices.switcherScope
    .map(name => ({ value: name, text: I18n.tr("settings.switcherScope." + name) }))

  // The monitors with a dock.
  readonly property var dockMonitorsOptions: Settings.choices.dockMonitors
    .map(name => ({ value: name, text: I18n.tr("settings.dockMonitors." + name) }))
  // The open applications a dock shows.
  readonly property var dockAppsOptions: Settings.choices.dockApps
    .map(name => ({ value: name, text: I18n.tr("settings.dockApps." + name) }))
  // The dock's length.
  readonly property var dockSizeOptions: Settings.choices.dockSize
    .map(name => ({ value: name, text: I18n.tr("settings.dockSize." + name) }))
  readonly property var blurVariantOptions: Settings.choices.blurVariant
    .map(name => ({ value: name, text: I18n.tr("settings.blurVariant." + name) }))
  // The agents, each marked "(not installed)" when its command line isn't
  // there (it can't be picked then; see setValue()).
  // What a click on the agent widget does (the action and the alternative
  // action share their choices), named in the current language.
  readonly property var agentClickOptions: Settings.choices.agentClick
    .map(name => ({ value: name, text: I18n.tr("settings.agentClick." + name) }))
  readonly property var agentDefaultOptions: Settings.choices.agentDefault
    .map(name => ({ value: name, text: Agents.isInstalled(name) ? I18n.tr("settings.agentDefault." + name)
      : I18n.tr("settings.agentDefault.missing", I18n.tr("settings.agentDefault." + name)) }))

  // The launcher's tabs, named as in the launcher.
  readonly property var launcherTabOptions: Settings.choices.launcherTab
    .map(name => ({ value: name, text: I18n.tr("launcher.tab." + name) }))

  // The bar clock's date formats, each shown as today's date written that
  // way in the current language.
  readonly property var clockDateOptions: Settings.choices.clockDate
    .map(name => ({ value: name, text: name === "none" ? I18n.tr("settings.clockDate.none") : new Date().toLocaleDateString(I18n.locale, I18n.value("format.date." + name)) }))

  // Language choices: follow the system, or one of the supported languages.
  readonly property var languageOptions: [{ value: "auto", text: I18n.tr("settings.language.auto") }]
    .concat(I18n.supported.map(code => ({ value: code, text: I18n.languageNames[code] })))

  // The category shown, kept in SettingsPanelState between openings.
  property int category: SettingsPanelState.category
  onCategoryChanged: SettingsPanelState.category = root.category
  // The rows of the current page; `selected` indexes into these.
  // (The Widgets and Panels tabs show the picked page under the dropdown picking it.)
  // (A row with an `available` function is left out while it returns false.)
  // (While searching, the rows found on every page, see SettingsPages.search().)
  readonly property var rows: root.searching ? SettingsPages.search(root.query)
    : root.allRows.filter(row => (row.category === root.page
    || (root.page === "widgets" && row.category === SettingsPanelState.widgetPage)
    || (root.page === "panelOptions" && row.category === SettingsPanelState.panelPage)) && (row.available?.() ?? true))
  // What is typed in the search, and whether it lists rows (the panel is
  // built anew each time it opens, so a search is gone once it closes).
  readonly property string query: searchInput.text
  readonly property bool searching: root.query.trim() !== ""
  // A new search starts on its first row.
  onQueryChanged: root.selected = 0
  // The page whose settings the reset button acts on: the page
  // shown, or the picked widget's or panel's on the Widgets or Panels tab.
  readonly property string settingsPage: root.page === "widgets" ? SettingsPanelState.widgetPage
    : root.page === "panelOptions" ? SettingsPanelState.panelPage : root.page
  property int selected: 0
  // The width the panel needs for the current category: its widest row, or
  // its tabs if they are wider, and what surrounds them (the category rail,
  // its divider, the margins and the room for the scroll bar).
  readonly property real neededWidth: {
    let need = tabBar.visible ? tabBar.implicitWidth : 0
    for (let i = 0; i < rowsRepeater.count; i++) need = Math.max(need, rowsRepeater.itemAt(i)?.need ?? 0)
    return rail.width + 79 + need
  }
  // The key of the selected row, so the selection follows a row that moves
  // (a widget put in another section is listed elsewhere).
  property string selectedKey: ""

  function syncSelectedKey() {
    root.selectedKey = root.rows[root.selected]?.key ?? ""
  }

  onRowsChanged: {
    const index = root.rows.findIndex(row => row.key === root.selectedKey)
    if (index >= 0 && index !== root.selected) root.selected = index
    else if (root.selected >= root.rows.length && root.rows.length > 0) root.selected = root.rows.length - 1
    else root.syncSelectedKey()
  }
  // The row whose list of options is showing (its key, "" for none), and the
  // entry of that list the keys are on.
  property string openKey: ""
  property int highlight: 0
  // The row being typed into (its key, "" for none): a text field has the
  // keyboard then, and the panel's own keys are off.
  property string editKey: ""

  // The row the system file picker is choosing a value for (null while it is
  // closed). The panel hides while the picker is open, so the picker gets the
  // keyboard, and comes back as it was once it closes.
  property var browsing: null

  // Opens the file picker for `row` (a field with a `browse`: "file",
  // "folder", or "folders" for a comma-separated list, which the folder
  // picked is added to), starting where its value points.
  function browseFor(row) {
    if (filePicker.running) return
    root.editKey = ""
    root.browsing = row
    const current = row.submit ? "" : String(Settings.get(row.key) ?? "")
    filePicker.command = ["python3", Quickshell.shellPath("scripts/file-picker.py"), row.browse === "file" ? "file" : "folder", row.label, current]
    SettingsPanelState.resuming = true
    SettingsPanelState.visible = false
    filePicker.running = true
  }

  // Gives the row being browsed for the path picked.
  function applyPicked(path) {
    const row = root.browsing
    if (!row || path === "") return
    if (row.submit) {
      row.submit(path)
      return
    }
    if (row.browse === "folders") {
      const listed = String(Settings.get(row.key) ?? "").split(",").map(part => part.trim()).filter(part => part !== "")
      if (!listed.includes(path)) listed.push(path)
      Settings.set(row.key, listed.join(", "))
    } else {
      Settings.set(row.key, path)
    }
  }

  // The file picker (scripts/file-picker.py): prints the path picked, or
  // nothing when it is closed without a choice.
  Process {
    id: filePicker
    stdout: StdioCollector {
      onStreamFinished: root.applyPicked(text.trim())
    }
    stderr: StdioCollector {
      onStreamFinished: if (text.trim() !== "") console.warn("file-picker:", text.trim())
    }
    onExited: {
      SettingsPanelState.visible = true
      Qt.callLater(() => root.browsing = null)
    }
  }
  // Whether what the keys are on in the selected row (a field, a button) is
  // marked: not once typing in a field ends (Enter, Escape), so the field
  // doesn't look still active, until the keys move or another row is picked
  // (the row itself stays highlighted).
  property bool showSelection: true
  onEditKeyChanged: root.showSelection = root.editKey !== "" || root.pendingKey !== null

  // Wide enough for the widest row of the category: the names are longer in
  // some languages (French), and so is what they share a row with. Never
  // narrower than the usual size.
  maxPanelWidth: Math.max(920, root.neededWidth)
  placement: Settings.settingsPlacement
  // Tall enough for the whole page (its title, tabs and rows, with the
  // margins around them, and the keys hint under them), never shorter than
  // the usual size; the screen still caps it (see ModalPanel), the rows
  // scrolling past that.
  // Nor shorter than the category rail, which has a button for each category.
  readonly property real neededHeight: Math.max(rail.height + 40, 20 + titleRow.height + 10 + (tabBar.visible ? tabBar.height + 10 : 0) + rowsColumn.height + 10 + hint.height + 20)
  maxPanelHeight: Math.max(780, root.neededHeight)

  open: SettingsPanelState.visible
  // Closing keeps what was being typed: ending the typing commits it.
  onOpenChanged: {
    if (root.open) return
    root.editKey = ""
    root.pendingKey = null
  }
  // Escape closes an open list first, then the panel.
  onCloseRequested: {
    if (root.pendingKey) root.answerPendingKey(1)
    else if (root.confirmProfile !== "") root.confirmProfile = ""
    else if (root.editKey !== "") root.editKey = ""
    else if (root.openKey !== "") root.openKey = ""
    else if (root.query !== "") root.clearSearch()
    else SettingsPanelState.visible = false
  }
  onOpened: {
    root.showSelection = true
    if (SettingsPanelState.resuming) {
      SettingsPanelState.resuming = false
      return
    }
    searchInput.text = ""
    root.selected = 0
    root.openKey = ""
    root.refreshFontOptions()
    // For the browser's engine row, in case it changed.
    WebSearch.refresh()
  }
  onSelectedChanged: {
    root.pendingKey = null
    root.syncSelectedKey()
    root.openKey = ""
    root.editKey = ""
    root.confirmProfile = ""
    root.toggleFocus = 0
    // (After clearing editKey, which hides it.)
    root.showSelection = true
  }

  function selectCategory(index) {
    root.clearSearch()
    root.pendingKey = null
    root.openKey = ""
    root.editKey = ""
    root.confirmProfile = ""
    root.category = Math.max(0, Math.min(root.categories.length - 1, index))
    root.selectTab(0)
  }

  // Shows tab `index` of the current category, wrapping around at both ends.
  function selectTab(index) {
    root.pendingKey = null
    root.openKey = ""
    root.editKey = ""
    root.confirmProfile = ""
    root.tab = root.tabs.length > 0 ? (index + root.tabs.length) % root.tabs.length : 0
    // A click sets the tab bar's own index (no longer bound): keep it right.
    tabBar.currentIndex = root.tab
    root.selected = 0
  }

  // Ends the search: the current page's rows again, the keys on them.
  function clearSearch() {
    searchInput.text = ""
    if (searchInput.activeFocus) root.focusTarget.forceActiveFocus()
  }

  // Shows page `pageId` (a widget's or panel's through its tab), on the row
  // `key` if it's there (a search's row, opened on its page).
  function goTo(pageId, key) {
    const tabId = SettingsPages.widgetPages.some(page => page.id === pageId) ? "widgets"
      : SettingsPages.panelPages.some(page => page.id === pageId) ? "panelOptions" : pageId
    if (tabId === "widgets") SettingsPanelState.widgetPage = pageId
    if (tabId === "panelOptions") SettingsPanelState.panelPage = pageId
    root.selectCategory(root.categories.findIndex(category => category.id === tabId || (category.tabs ?? []).some(tab => tab.id === tabId)))
    root.selectTab(Math.max(0, root.tabs.findIndex(tab => tab.id === tabId)))
    const index = root.rows.findIndex(row => row.key === key)
    if (index >= 0) root.selected = index
  }

  // How many things of a row the keys can be on (see toggleFocus): its
  // buttons, check boxes and fields, or the row as a whole for 1.
  function stopsOf(row) {
    if (row.kind === "toggles") return row.toggles.length
    if (row.kind === "engine") return row.engine.browser ? 1 : row.webApp ? 5 : 4
    if (row.kind === "matugenApp") return 6
    if (row.kind === "chatAiProvider") return root.askingOf(row) !== "" ? 2 : row.provider.builtin ? 1 : 4
    if (row.kind === "appOpacity") return row.general ? 4 : 5
    if (row.profile !== undefined) return root.profileButtons(row).length
    return 1
  }

  // Tab / Shift+Tab: the next / previous thing of the row, then on to the
  // next / previous row (on its first / last thing), around at the ends.
  function tabThrough(direction) {
    const stops = root.stopsOf(root.rows[root.selected])
    const at = Math.max(0, Math.min(stops - 1, root.toggleFocus))
    if (at + direction >= 0 && at + direction < stops) {
      root.toggleFocus = at + direction
      return
    }
    const next = (root.selected + direction + root.rows.length) % root.rows.length
    root.selected = next
    // (After the selection: changing it puts the keys on the first.)
    root.toggleFocus = direction > 0 ? 0 : root.stopsOf(root.rows[next]) - 1
  }

  // Sets a buttons or dropdown row's value: the widget pick is the panel's
  // own, not a setting.
  function setValue(row, value) {
    if (row.key === "widgetPick") SettingsPanelState.widgetPage = value
    else if (row.key === "panelPick") SettingsPanelState.panelPage = value
    else if (row.key === "monitorMode") MonitorLayout.setMode(value)
    else if (row.key === "monitorScale") MonitorLayout.setScale(value)
    else if (row.key === "monitorMirror") MonitorLayout.setMirror(value)
    else if (row.key === "monitorDepth") MonitorLayout.setDepth(value)
    else if (row.key === "monitorHdr") MonitorLayout.setHdr(value)
    // An agent that isn't installed can't be the default one.
    else if (row.key === "agentDefault" && !Agents.isInstalled(value)) return
    else Settings.set(row.key, value)
  }

  // Moves the selected row's value one step (or `steps` of them) up or down.
  function adjust(direction, steps) {
    const row = root.rows[root.selected]
    if (!root.rowEnabled(row)) return
    if (row.kind === "slider") {
      root.setSlider(row, (row.key === "monitorBrightness" || (row.key === "workspaceCount" && Settings.workspacesPerMonitor) ? root.sliderValueOf(row) : Settings.get(row.key)) + direction * row.step * steps)
    } else if ((row.kind === "dropdown" && row.key !== "appOpacityAdd" && !row.key.startsWith("monitor")) || row.kind === "buttons") {
      // (Stepping through the apps to add would add each of them, and through
      // the modes would change them one flicker at a time.)
      const values = root.optionsOf(row).map(option => option.value)
      const next = ((values.indexOf(root.currentOf(row)) + direction * steps) % values.length + values.length) % values.length
      root.setValue(row, values[next])
    } else if (row.kind === "loginScreenGrid") {
      // (Only the pick moves: nothing is applied without the Apply button.)
      const ids = LoginScreen.themes.map(theme => theme.id)
      if (ids.length === 0) return
      const at = ids.indexOf(LoginScreen.selected)
      LoginScreen.picked = ids[Math.max(0, Math.min(ids.length - 1, (at < 0 ? 0 : at + direction * steps)))]
    } else if (row.kind === "choice") {
      const values = root.languageOptions.map(option => option.value)
      const next = (values.indexOf(I18n.setting) + direction + values.length) % values.length
      I18n.select(values[next])
    }
  }

  // Opens (or closes) the list of a dropdown row, on the current value.
  function toggleDropdown(row) {
    if (root.openKey === row.key) {
      root.openKey = ""
      return
    }
    // The agents may have been installed or removed since.
    if (row.key === "agentDefault") Agents.lookUp()
    const values = root.optionsOf(row).map(option => option.value)
    root.highlight = Math.max(0, values.indexOf(root.currentOf(row)))
    root.openKey = row.key
  }

  // Keys while a list is open: they move in it, pick from it, or (Escape)
  // just close it, without closing the panel itself.
  function listKeyPressed(event) {
    const row = root.rows.find(candidate => candidate.key === root.openKey)
    const options = root.optionsOf(row)
    const last = options.length - 1
    if (event.key === Qt.Key_Down) root.highlight = Math.min(last, root.highlight + 1)
    else if (event.key === Qt.Key_Up) root.highlight = Math.max(0, root.highlight - 1)
    else if (event.key === Qt.Key_PageDown) root.highlight = Math.min(last, root.highlight + 8)
    else if (event.key === Qt.Key_PageUp) root.highlight = Math.max(0, root.highlight - 8)
    else if (event.key === Qt.Key_Home) root.highlight = 0
    else if (event.key === Qt.Key_End) root.highlight = last
    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
      // Close first: applying it may rebuild what the list belongs to.
      root.openKey = ""
      root.setValue(row, options[root.highlight].value)
    } else if (event.key === Qt.Key_Escape) {
      root.openKey = ""
    }
    event.accepted = true
  }

  onKeyPressed: event => {
    // A key shows the selection again (hidden once typing ended).
    if (root.editKey === "") root.showSelection = true
    // While typing in a text field, its keys are its own (it took the ones
    // it uses; the rest, like Page Up, are not the panel's).
    if (root.editKey !== "") {
      event.accepted = true
      return
    }
    if (root.openKey !== "") {
      root.listKeyPressed(event)
      return
    }
    // While typing in the search, the keys it leaves are not the panel's
    // either (Left at the start of the text, say).
    if (searchInput.activeFocus) {
      event.accepted = true
      return
    }
    // Ctrl+F or /: type in the search.
    if ((event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) || event.text === "/") {
      searchInput.forceActiveFocus()
      searchInput.selectAll()
      event.accepted = true
      return
    }
    // A search finding nothing has no row for the keys (Escape still clears it).
    if (root.rows.length === 0) {
      if (event.key !== Qt.Key_Escape) event.accepted = true
      return
    }
    // Up on a search's first row: back to the search.
    if (root.searching && event.key === Qt.Key_Up && root.selected === 0) {
      searchInput.forceActiveFocus()
      event.accepted = true
      return
    }
    const big = (event.modifiers & Qt.ShiftModifier) !== 0
    const kind = root.rows[root.selected].kind
    if ((kind === "path" || (kind === "slider" && root.rows[root.selected].stepper)) && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
      // Enter: type in the field (a path's, or a stepper's value), unless the row is disabled.
      if (root.rowEnabled(root.rows[root.selected])) root.editKey = root.rows[root.selected].key
      event.accepted = true
    } else if (kind === "engine" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
      // Left / Right: what the keys are on (check box, name, address, a web
      // app's floating window button, remove); with Shift: the engine earlier / later
      // in the list.
      const row = root.rows[root.selected]
      const direction = event.key === Qt.Key_Left ? -1 : 1
      if (big) root.moveEngine(row, direction)
      else root.toggleFocus = Math.max(0, Math.min(row.engine.browser ? 0 : root.stopsOf(row) - 1, root.toggleFocus + direction))
      event.accepted = true
    } else if (kind === "chatAiProvider" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
      // Left / Right: what the keys are on (the fields, remove).
      const last = root.stopsOf(root.rows[root.selected]) - 1
      root.toggleFocus = Math.max(0, Math.min(last, root.toggleFocus + (event.key === Qt.Key_Left ? -1 : 1)))
      event.accepted = true
    } else if (kind === "chatAiProvider" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
      if (root.askingOf(root.rows[root.selected]) !== "") root.answerPendingKey(root.toggleFocus)
      else root.pressChatAiProvider(root.rows[root.selected], root.toggleFocus)
      event.accepted = true
    } else if (kind === "matugenApp" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
      // Left / Right: what the keys are on (check box, the fields, remove).
      root.toggleFocus = Math.max(0, Math.min(5, root.toggleFocus + (event.key === Qt.Key_Left ? -1 : 1)))
      event.accepted = true
    } else if (kind === "matugenApp" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
      root.pressMatugenApp(root.rows[root.selected], root.toggleFocus)
      event.accepted = true
    } else if (kind === "engine" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
      root.pressEngine(root.rows[root.selected], root.toggleFocus)
      event.accepted = true
    } else if (kind === "appOpacity" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
      // Left / Right: on a slider, its opacity a step down / up (with Shift,
      // five); on a button, the thing before / after it in the row.
      const row = root.rows[root.selected]
      const direction = event.key === Qt.Key_Left ? -1 : 1
      const at = root.toggleFocus >= 0 && root.toggleFocus <= 4 ? root.toggleFocus : 0
      if (at === 0 || at === 2) root.stepAppOpacity(row, direction, big ? 5 : 1)
      else root.toggleFocus = Math.max(0, Math.min(row.general ? 3 : 4, at + direction))
      event.accepted = true
    } else if (kind === "appOpacity" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
      // On a slider, goes on to its link button;
      // on a link button, switches it; on the remove button, takes the app
      // out.
      const row = root.rows[root.selected]
      const at = root.toggleFocus >= 0 && root.toggleFocus <= 4 ? root.toggleFocus : 0
      if (at === 0 || at === 2) root.toggleFocus = at + 1
      else if (at === 1 || at === 3) root.toggleSame(row, at === 1 ? "active" : "inactive")
      else if (!row.general) Settings.removeAppOpacity(row.appIndex)
      event.accepted = true
    } else if (kind === "appOpacity" && event.key === Qt.Key_Delete && !root.rows[root.selected].general) {
      // Delete: takes the app out, whatever the keys are on.
      Settings.removeAppOpacity(root.rows[root.selected].appIndex)
      event.accepted = true
    } else if (kind === "action" && root.rows[root.selected].profile !== undefined && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
      // Move between the row's buttons.
      root.toggleFocus = Math.max(0, Math.min(root.profileButtons(root.rows[root.selected]).length - 1, root.toggleFocus + (event.key === Qt.Key_Left ? -1 : 1)))
      event.accepted = true
    } else if (kind === "action" && root.rows[root.selected].profile !== undefined && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
      root.pressProfile(root.rows[root.selected], root.toggleFocus)
      event.accepted = true
    } else if (kind === "action" && root.rows[root.selected].profile !== undefined && event.key === Qt.Key_Delete) {
      root.askProfile(root.rows[root.selected].profile, "delete")
      event.accepted = true
    } else if (kind === "loginScreenGrid" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
      // (The picked theme's Apply button; it asks for the password.)
      LoginScreen.apply(LoginScreen.selected)
      event.accepted = true
    } else if (kind === "action" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
      root.runAction(root.rows[root.selected])
      event.accepted = true
    } else if (kind === "toggles" && event.key === Qt.Key_Delete && typeof root.rows[root.selected].action === "function") {
      // Delete: the row's icon button (a user plugin's Remove).
      root.rows[root.selected].action()
      event.accepted = true
    } else if (kind === "toggles" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
      // Move between the buttons of the row.
      const last = root.rows[root.selected].toggles.length - 1
      root.toggleFocus = Math.max(0, Math.min(last, root.toggleFocus + (event.key === Qt.Key_Left ? -1 : 1)))
      event.accepted = true
    } else if (kind === "slider" && root.rows[root.selected].same && event.key === Qt.Key_Space) {
      // Space: the slider's SameButton (follow the shell's value, or not).
      const key = root.rows[root.selected].same
      Settings.set(key, !Settings.get(key))
      event.accepted = true
    } else if (kind === "toggles" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
      if (root.rowEnabled(root.rows[root.selected])) {
        const key = root.rows[root.selected].toggles[root.toggleFocus].key
        Settings.set(key, !Settings.get(key))
      }
      event.accepted = true
    } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
        && root.rows[root.selected].kind === "dropdown") {
      root.toggleDropdown(root.rows[root.selected])
      event.accepted = true
    } else if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && (event.modifiers & Qt.ControlModifier)) {
      // Ctrl+Tab / Ctrl+Shift+Tab: the next / previous tab, on a category
      // that has them.
      if (root.tabs.length > 0) root.selectTab(root.tab + (event.key === Qt.Key_Backtab || big ? -1 : 1))
      event.accepted = true
    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
      root.tabThrough(event.key === Qt.Key_Backtab || big ? -1 : 1)
      event.accepted = true
    } else if (event.key === Qt.Key_Down) {
      root.selected = Math.min(root.rows.length - 1, root.selected + 1)
      event.accepted = true
    } else if (event.key === Qt.Key_Up) {
      root.selected = Math.max(0, root.selected - 1)
      event.accepted = true
    } else if (event.key === Qt.Key_PageDown) {
      root.selectCategory(root.category + 1)
      event.accepted = true
    } else if (event.key === Qt.Key_PageUp) {
      root.selectCategory(root.category - 1)
      event.accepted = true
    } else if (event.key === Qt.Key_Left) {
      root.adjust(-1, big ? 5 : 1)
      event.accepted = true
    } else if (event.key === Qt.Key_Right) {
      root.adjust(1, big ? 5 : 1)
      event.accepted = true
    }
  }

  // Not shown: the category names, only to find the widest one (in the
  // current font and language) so every rail button can be that wide.
  Column {
    id: railLabels
    opacity: 0

    Repeater {
      model: root.categories

      ThemedText {
        required property var modelData
        text: modelData.label
      }
    }
  }

  // The column of controls: past the longest label of these kinds of rows
  // (and of the steppers) on the current page. Text fields and steppers
  // start in it; check boxes, buttons and lists stay against the right edge,
  // but the page is as wide as if they started in it too. A slider is under
  // its label, so it doesn't count. Not shown: the labels, only to measure
  // them in the current font and language.
  readonly property var alignedKinds: ["toggles", "path", "dropdown", "buttons", "choice"]
  // The space between the longest label and the column.
  readonly property real labelGap: 32
  readonly property real controlX: 12 + rowLabels.implicitWidth + root.labelGap

  Column {
    id: rowLabels
    opacity: 0

    Repeater {
      model: root.rows.filter(row => root.alignedKinds.includes(row.kind) || (row.kind === "slider" && row.stepper))

      ThemedText {
        required property var modelData
        text: modelData.label
      }
    }
  }

  // Every value a slider (not a stepper) of any category can show: its
  // steps, up to a hundred of them evenly spread, and both ends.
  readonly property var sliderValueTexts: {
    const texts = new Set()
    for (const row of root.allRows) {
      if (row.kind !== "slider" || row.stepper) continue
      const [from, to] = root.rangeOf(row)
      const count = Math.round((to - from) / row.step)
      const every = Math.max(1, Math.ceil(count / 100))
      for (let i = 0; i <= count; i += every) texts.add(row.format(Math.round((from + i * row.step) * 1000) / 1000))
      texts.add(row.format(to))
    }
    return Array.from(texts)
  }

  // Not shown: those values, to give every slider's value the width of the
  // widest, in the current font and language.
  Column {
    id: sliderValues
    opacity: 0

    Repeater {
      model: root.sliderValueTexts

      ThemedText {
        required property string modelData
        text: modelData
      }
    }
  }

  // Category buttons, one per category: an icon and the name.
  Column {
    id: rail
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.leftMargin: 14
    anchors.topMargin: 20
    spacing: 6

    // The search, as wide as the category buttons under it, its icon in line
    // with theirs. Typing lists the matching rows of every page.
    Rectangle {
      id: searchBox
      width: 44 + railLabels.implicitWidth + 14
      height: 40
      radius: Theme.radiusFor(height)
      color: "transparent"
      border.color: searchInput.activeFocus ? Theme.accentColor : Theme.outlineColor
      border.width: 1

      ThemedText {
        id: searchIcon
        width: 44
        horizontalAlignment: Text.AlignHCenter
        anchors.verticalCenter: parent.verticalCenter
        text: "󰍉"
        color: searchInput.activeFocus || root.searching ? Theme.accentColor : Theme.textColor
        opacity: searchInput.activeFocus || root.searching ? 1 : 0.7
      }

      TextInput {
        id: searchInput
        anchors.left: searchIcon.right
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        color: Theme.textColor
        selectionColor: Theme.accentColor
        selectedTextColor: Theme.backgroundColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize()
        font.weight: Theme.fontWeight
        font.letterSpacing: Theme.fontLetterSpacing

        // Down or Enter: on to the rows found; Escape: the search cleared,
        // the keys back on the page.
        Keys.onPressed: event => {
          if (event.key === Qt.Key_Down || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.searching && root.rows.length > 0) {
              root.selected = 0
              root.focusTarget.forceActiveFocus()
            }
            event.accepted = true
          } else if (event.key === Qt.Key_Escape) {
            root.clearSearch()
            root.focusTarget.forceActiveFocus()
            event.accepted = true
          } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            event.accepted = true
          }
        }

        ThemedText {
          visible: searchInput.text.length === 0
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width
          elide: Text.ElideRight
          text: I18n.tr("settings.search.placeholder")
          opacity: 0.5
        }
      }
    }

    Repeater {
      model: root.categories

      Item {
        id: categoryButton

        required property var modelData
        required property int index
        readonly property bool current: categoryButton.index === root.category
        // The Profiles button stands out while the settings differ from the
        // current profile, the Plugins one while a user plugin has an update.
        readonly property bool unsaved: (categoryButton.modelData.id === "profiles" && Profiles.modified)
          || (categoryButton.modelData.id === "pluginsCategory" && Plugins.updatesAvailable)

        width: 44 + railLabels.implicitWidth + 14
        height: 44

        Rectangle {
          anchors.fill: parent
          radius: Theme.radiusFor(height)
          color: categoryButton.current
            ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.14)
            : (categoryMouse.containsMouse ? Theme.borderColor : "transparent")
          border.color: categoryButton.current ? Theme.accentColor : "transparent"
          border.width: 1
        }

        // The icon, centered in the first 44 pixels.
        ThemedText {
          width: 44
          horizontalAlignment: Text.AlignHCenter
          anchors.verticalCenter: parent.verticalCenter
          text: categoryButton.modelData.icon
          sizeScale: 1.4
          font.weight: categoryButton.unsaved ? Font.Bold : Theme.fontWeight
          color: categoryButton.current || categoryMouse.containsMouse || categoryButton.unsaved ? Theme.accentColor : Theme.textColor
        }

        ThemedText {
          anchors.left: parent.left
          anchors.leftMargin: 44
          anchors.verticalCenter: parent.verticalCenter
          text: categoryButton.modelData.label
          font.weight: categoryButton.unsaved ? Font.Bold : Theme.fontWeight
          color: categoryButton.current || categoryMouse.containsMouse || categoryButton.unsaved ? Theme.accentColor : Theme.textColor
        }

        MouseArea {
          id: categoryMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.selectCategory(categoryButton.index)
        }
      }
    }
  }

  Rectangle {
    id: railDivider
    anchors.left: rail.right
    anchors.leftMargin: 14
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.topMargin: 20
    anchors.bottomMargin: 20
    width: 1
    color: Theme.separatorColor
  }

  // Where the open list of a dropdown row floats: over everything, the click
  // catcher below included.
  Item {
    id: listLayer
    anchors.fill: parent
    z: 30
  }

  // A click anywhere while typing in the search gives the keys back to the
  // page, then goes on to what is under it (the search itself takes them
  // again).
  MouseArea {
    anchors.fill: parent
    z: 40
    enabled: searchInput.activeFocus
    onPressed: mouse => {
      root.focusTarget.forceActiveFocus()
      mouse.accepted = false
    }
  }

  // Clicking anywhere else closes an open list (the click goes no further).
  // Above the rows, whose scrolling area would otherwise take the click.
  MouseArea {
    anchors.fill: parent
    z: 20
    enabled: root.openKey !== ""
    onClicked: root.openKey = ""
  }

  Column {
    anchors.left: railDivider.right
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: hint.top
    anchors.margins: 20
    anchors.bottomMargin: 10
    spacing: 10
    // Above the click-away area while a list is open, so it can be used.
    z: root.openKey !== "" ? 10 : 0

    Item {
      id: titleRow
      width: parent.width
      height: resetButton.implicitHeight

      ThemedText {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.searching ? I18n.tr("settings.search.title") : root.categories[root.category].label
        sizeScale: 1.2
      }

      PowerMenuOption {
        id: resetButton
        // The profiles page holds no settings to reset, and a search's rows
        // no one page.
        visible: root.page !== "profiles" && !root.searching
        anchors.right: parent.right
        label: I18n.tr("settings.reset")
        // This page only: to the current profile's settings.
        onClicked: SettingsPages.resetPage(root.settingsPage)
      }
    }

    // The tabs of a category that has them.
    TabBar {
      id: tabBar
      visible: root.tabs.length > 0 && !root.searching
      width: parent.width
      model: root.tabs
      maxVisible: 6
      // The panel is built anew each time it opens, on the tab last shown.
      currentIndex: root.tab
      onCurrentIndexChanged: if (currentIndex !== root.tab) root.selectTab(currentIndex)
    }

    // The rows of the category, scrolling when there are more than fit (the
    // widgets category has one per bar widget).
    Item {
      id: viewport
      width: parent.width
      height: parent.height - titleRow.height - parent.spacing - (tabBar.visible ? tabBar.height + parent.spacing : 0)

      Flickable {
        id: scroller
        // The mouse wheel, with an acceleration and a glide (components/WheelScroll.qml).
        WheelScroll { flickable: scroller }
        anchors.fill: parent
        contentWidth: width
        contentHeight: rowsColumn.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // Scrolls just enough to have row `index` fully in view.
        function reveal(index) {
          const item = rowsRepeater.itemAt(index)
          if (!item) return
          if (item.y < scroller.contentY) scroller.contentY = item.y
          else if (item.y + item.height > scroller.contentY + scroller.height) scroller.contentY = Math.min(item.y, item.y + item.height - scroller.height)
        }

        Connections {
          target: root

          // (Later: a row that moved is only in its new place by then.)
          function onSelectedChanged() {
            Qt.callLater(() => scroller.reveal(root.selected))
          }

          // A list that opens makes its row taller: show all of it.
          function onOpenKeyChanged() {
            Qt.callLater(() => scroller.reveal(root.selected))
          }

          function onPageChanged() {
            scroller.contentY = 0
          }
        }

        Column {
          id: rowsColumn
          // Leaves room for the scroll bar.
          width: scroller.width - 10
          spacing: 6

          Repeater {
            id: rowsRepeater
            model: ScriptModel {
              values: root.rows
              objectProp: "key"
            }

            Item {
              id: row

              required property var modelData
              required property int index

              // A title over the row: the row's own `title` (the launcher's
              // engines, the settings' sections).
              readonly property string title: row.modelData.title ?? ""
              readonly property real titleHeight: row.title !== "" ? 34 : 0
              readonly property real gapHeight: row.modelData.separator === true ? 16 : 0
              readonly property real above: row.titleHeight + row.gapHeight
              // The least width this row needs: that of the row shown in it
              // (a dropdown's list has its own width, and does not count).
              readonly property real need: [sliderRow, engineRow, appOpacityRow, matugenAppRow, chatAiProviderRow, layoutLoader, monitorLoader, loginScreenLoader, toggleRow, pathRow, buttonsRow, choiceRow, dropdown]
                .reduce((most, item) => item.visible ? Math.max(most, item.implicitWidth + item.anchors.leftMargin) : most, 0)

              width: parent.width
              height: row.modelData.kind === "layoutEditor" ? layoutLoader.implicitHeight + row.above : row.modelData.kind === "monitorEditor" ? monitorLoader.implicitHeight + row.above : row.modelData.kind === "loginScreenGrid" ? loginScreenLoader.implicitHeight + row.above : row.modelData.kind === "matugenApp" ? 84 + row.above : row.modelData.kind === "engine" || row.modelData.kind === "appOpacity" || row.modelData.kind === "chatAiProvider" ? 44 + row.above : ((row.modelData.kind === "slider" ? sliderRow.implicitHeight + 10 : 64) + row.above)

              // The name of the section, with a line after it.
              ThemedText {
                id: titleText
                visible: row.titleHeight > 0
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.bottom: parent.top
                anchors.bottomMargin: -row.titleHeight + 6
                text: row.title
                sizeScale: 0.75
                font.bold: true
                color: titleMouse.containsMouse ? Theme.accentColor : Theme.textColor
                opacity: titleMouse.containsMouse ? 1 : 0.7

                // A search's title (where its rows are) opens that page.
                MouseArea {
                  id: titleMouse
                  anchors.fill: parent
                  enabled: root.searching
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.goTo(row.modelData.category, "")
                }
              }

              Rectangle {
                visible: row.titleHeight > 0
                anchors.left: titleText.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.verticalCenter: titleText.verticalCenter
                height: 1
                color: Theme.separatorColor
                opacity: 0.6
              }

              // A line across the gap above a row with `separator` (between the
              // chat AI's providers).
              Rectangle {
                visible: row.modelData.separator === true
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: 8
                height: 1
                color: Theme.separatorColor
                opacity: 0.6
              }

              // A row with a button that opens something (the notification
              // actions panel).
              DefaultsRow {
                visible: row.modelData.kind === "action"
                anchors.fill: parent
                anchors.topMargin: row.above
                label: row.modelData.profile !== undefined && root.confirmProfile === row.modelData.profile ? I18n.tr(root.confirmProfileAction === "save" ? "settings.profiles.confirmSave" : "settings.profiles.confirm", root.profileLabel(row.modelData.profile)) : row.modelData.label
                buttons: row.modelData.kind !== "action" ? []
                  : row.modelData.profile !== undefined ? root.profileButtons(row.modelData)
                  : root.actionButtonText(row.modelData) === "" ? []
                  : [{ text: root.actionButtonText(row.modelData), enabled: true }]
                highlightLabel: row.modelData.profile !== undefined && row.modelData.profile === Profiles.current && Profiles.modified
                selected: root.selected === row.index
                focusIndex: row.modelData.profile !== undefined && root.showSelection ? root.toggleFocus : 0
                // A search's row opens its page, wherever it's clicked: once the
                // click is over, since opening it takes this row away.
                onActivated: row.modelData.goTo ? Qt.callLater(root.runAction, row.modelData) : root.selected = row.index
                onPressed: index => row.modelData.goTo ? undefined : row.modelData.profile !== undefined ? root.pressProfile(row.modelData, index) : root.runAction(row.modelData)
              }

              SettingSlider {
                id: sliderRow
                controlX: root.controlX
                visible: row.modelData.kind === "slider"
                anchors.fill: parent
                anchors.topMargin: row.above
                label: root.sliderLabelOf(row.modelData)
                from: row.modelData.kind === "slider" ? root.rangeOf(row.modelData)[0] : 0
                to: row.modelData.kind === "slider" ? root.rangeOf(row.modelData)[1] : 1
                stepSize: row.modelData.step ?? 1
                valueWidth: sliderValues.implicitWidth
                value: row.modelData.kind === "slider" ? root.sliderValueOf(row.modelData) : 0
                valueText: row.modelData.kind === "slider" ? row.modelData.format(root.sliderValueOf(row.modelData)) : ""
                selected: root.selected === row.index
                interactive: root.rowEnabled(row.modelData)
                disabledReason: root.disabledReasonOf(row.modelData)
                tooltip: row.modelData.tooltip ?? ""
                stepper: row.modelData.stepper ?? false
                // Only a slider row's: every row holds every kind of control, hidden
                // but for its own, and another kind's hidden field took the keyboard.
                editing: row.modelData.kind === "slider" && root.editKey === row.modelData.key
                onEditRequested: root.editKey = row.modelData.key
                // (Typing left for another field has moved editKey on already.)
                onCommitted: value => {
                  if (root.editKey === row.modelData.key) root.editKey = ""
                  root.setSlider(row.modelData, value)
                }
                onCancelled: root.editKey = ""
                onReleased: root.focusTarget.forceActiveFocus()
                sameText: row.modelData.sameText ?? ""
                same: row.modelData.same ? Settings.get(row.modelData.same) : false
                onSameToggled: Settings.set(row.modelData.same, !Settings.get(row.modelData.same))
                note: row.modelData.key === "workspaceCount" ? I18n.tr("settings.workspaceCount.note", WorkspaceRules.configured.length) : ""
                onActivated: root.selected = row.index
                onMoved: value => root.setSlider(row.modelData, value)
              }

              SearchEngineRow {
                id: engineRow
                readonly property string prefix: row.modelData.key + ":"

                visible: row.modelData.kind === "engine"
                anchors.fill: parent
                anchors.topMargin: row.above
                browser: row.modelData.engine?.browser ?? false
                label: row.modelData.label
                name: row.modelData.engine?.name ?? ""
                url: row.modelData.engine?.url ?? ""
                iconSource: row.modelData.webApp ? WebApps.iconOf(row.modelData.engine) : ""
                fallbackIcon: row.modelData.webApp ? "󰖟" : ""
                floatable: row.modelData.webApp ?? false
                floating: row.modelData.engine?.floating ?? false
                onFloatingToggled: Settings.setWebApp(row.modelData.engineIndex, { floating: !row.modelData.engine.floating })
                on: row.modelData.engine?.on ?? false
                canMoveBack: row.modelData.canMoveBack ?? false
                canMoveForward: row.modelData.canMoveForward ?? false
                selected: root.selected === row.index
                focusIndex: root.showSelection ? root.toggleFocus : -1
                editing: row.modelData.kind === "engine" && root.editKey.startsWith(engineRow.prefix) ? root.editKey.slice(engineRow.prefix.length) : ""
                onActivated: root.selected = row.index
                onToggled: root.setEngine(row.modelData, { on: !row.modelData.engine.on })
                onMoved: steps => root.moveEngine(row.modelData, steps)
                onRemoved: root.removeEngine(row.modelData)
                onEditRequested: field => {
                  root.toggleFocus = field === "name" ? 1 : 2
                  root.editKey = engineRow.prefix + field
                }
                // A refused value (no name, or an address without %s for
                // an engine) leaves the field open to be typed again.
                onCommitted: (field, text) => {
                  const fields = {}
                  fields[field] = text.trim()
                  if (root.setEngine(row.modelData, fields) && root.editKey === engineRow.prefix + field) root.editKey = ""
                }
                onCancelled: root.editKey = ""
                onReleased: root.focusTarget.forceActiveFocus()
              }

              // The bar layout editor, made only for its own row.
              Loader {
                id: layoutLoader
                visible: row.modelData.kind === "layoutEditor"
                active: visible
                anchors.fill: parent
                anchors.topMargin: row.above
                sourceComponent: BarLayoutEditor {}
              }

              // The monitor layout editor, made only for its own row.
              Loader {
                id: monitorLoader
                visible: row.modelData.kind === "monitorEditor"
                active: visible
                anchors.fill: parent
                anchors.topMargin: row.above
                sourceComponent: MonitorLayoutEditor {}
              }

              // The login screen's themes, made only for their own row.
              Loader {
                id: loginScreenLoader
                visible: row.modelData.kind === "loginScreenGrid"
                active: visible
                anchors.fill: parent
                anchors.topMargin: row.above
                sourceComponent: LoginScreenGrid {
                  selected: root.selected === row.index
                  onActivated: root.selected = row.index
                }
              }

              AppOpacityRow {
                id: appOpacityRow
                visible: row.modelData.kind === "appOpacity"
                anchors.fill: parent
                anchors.topMargin: row.above
                name: row.modelData.label ?? ""
                icon: row.modelData.kind === "appOpacity" && !row.modelData.general ? root.appIcon(row.modelData.app.class) : ""
                glyph: row.modelData.general ? "" : "󰀻"
                removable: !row.modelData.general
                sameText: I18n.tr(row.modelData.general ? "settings.windowOpacitySame" : "settings.appOpacity.same")
                activeSame: row.modelData.kind === "appOpacity" && root.sameOf(row.modelData, "active")
                inactiveSame: row.modelData.kind === "appOpacity" && root.sameOf(row.modelData, "inactive")
                onSameToggled: field => root.toggleSame(row.modelData, field)
                active: row.modelData.kind === "appOpacity" ? root.opacityOf(row.modelData, "active") : 1
                inactive: row.modelData.kind === "appOpacity" ? root.opacityOf(row.modelData, "inactive") : 1
                from: Settings.limits.appOpacity[0]
                to: Settings.limits.appOpacity[1]
                selected: root.selected === row.index
                focusIndex: root.showSelection ? root.toggleFocus : -1
                onActivated: root.selected = row.index
                onMoved: (field, value) => root.setOpacity(row.modelData, field, value)
                onRemoved: Settings.removeAppOpacity(row.modelData.appIndex)
              }

              ThemeAppRow {
                id: matugenAppRow
                readonly property string prefix: row.modelData.key + ":"

                visible: row.modelData.kind === "matugenApp"
                anchors.fill: parent
                anchors.topMargin: row.above
                name: row.modelData.app?.name ?? ""
                template: row.modelData.app?.template ?? ""
                output: row.modelData.app?.output ?? ""
                hook: row.modelData.app?.hook ?? ""
                on: row.modelData.app?.on ?? false
                selected: root.selected === row.index
                focusIndex: root.showSelection ? root.toggleFocus : -1
                editing: row.modelData.kind === "matugenApp" && root.editKey.startsWith(matugenAppRow.prefix) ? root.editKey.slice(matugenAppRow.prefix.length) : ""
                onActivated: root.selected = row.index
                onToggled: Settings.setMatugenApp(row.modelData.appIndex, { on: !row.modelData.app.on })
                onRemoved: Settings.removeMatugenApp(row.modelData.appIndex)
                onEditRequested: field => {
                  root.toggleFocus = root.matugenAppFields.indexOf(field)
                  root.editKey = matugenAppRow.prefix + field
                }
                // An empty name is refused: the field stays open to be typed again.
                onCommitted: (field, text) => {
                  const fields = {}
                  fields[field] = text.trim()
                  if (Settings.setMatugenApp(row.modelData.appIndex, fields) && root.editKey === matugenAppRow.prefix + field) root.editKey = ""
                }
                onCancelled: root.editKey = ""
                onReleased: root.focusTarget.forceActiveFocus()
              }

              ChatAiProviderRow {
                id: chatAiProviderRow
                readonly property string prefix: row.modelData.key + ":"

                visible: row.modelData.kind === "chatAiProvider"
                anchors.fill: parent
                anchors.topMargin: row.above
                builtin: row.modelData.provider?.builtin ?? false
                name: row.modelData.provider?.name ?? ""
                url: row.modelData.provider?.url ?? ""
                hasKey: ChatAi.hasKey[row.modelData.providerId ?? ""] === true
                selected: root.selected === row.index
                focusIndex: root.showSelection ? root.toggleFocus : -1
                editing: row.modelData.kind === "chatAiProvider" && root.editKey.startsWith(chatAiProviderRow.prefix) ? root.editKey.slice(chatAiProviderRow.prefix.length) : ""
                asking: row.modelData.kind === "chatAiProvider" ? root.askingOf(row.modelData) : ""
                onAnswered: index => {
                  root.toggleFocus = index
                  root.answerPendingKey(index)
                }
                onActivated: root.selected = row.index
                onRemoved: ChatAi.remove(row.modelData.providerId)
                onEditRequested: field => {
                  root.toggleFocus = chatAiProviderRow.stops.indexOf(field)
                  root.editKey = chatAiProviderRow.prefix + field
                }
                // A refused value leaves the field open to be typed again.
                onCommitted: (field, text) => {
                  if (root.commitChatAiProvider(row.modelData, field, text) && root.editKey === chatAiProviderRow.prefix + field) root.editKey = ""
                }
                onCancelled: root.editKey = ""
                onReleased: root.focusTarget.forceActiveFocus()
              }

              ToggleRow {
                id: toggleRow
                controlX: root.controlX
                visible: row.modelData.kind === "toggles"
                anchors.fill: parent
                anchors.topMargin: row.above
                label: row.modelData.label
                // (A function for a subtitle or icon that changes: read
                // again when it does, without making the rows anew.)
                subtitle: typeof row.modelData.subtitle === "function" ? row.modelData.subtitle() : (row.modelData.subtitle ?? "")
                labelLink: row.modelData.labelLink ?? ""
                actionIcon: typeof row.modelData.actionIcon === "function" ? row.modelData.actionIcon() : (row.modelData.actionIcon ?? "")
                actionHighlight: typeof row.modelData.actionHighlight === "function" ? row.modelData.actionHighlight() : false
                actionEnabled: typeof row.modelData.actionEnabled === "function" ? row.modelData.actionEnabled() : true
                extraIcon: typeof row.modelData.extraIcon === "function" ? row.modelData.extraIcon() : (row.modelData.extraIcon ?? "")
                extraLabel: typeof row.modelData.extraLabel === "function" ? row.modelData.extraLabel() : (row.modelData.extraLabel ?? "")
                extraEnabled: typeof row.modelData.extraEnabled === "function" ? row.modelData.extraEnabled() : true
                options: row.modelData.toggles ?? []
                checkBoxes: row.modelData.checkBoxes ?? false
                checked: root.checkedOf(row.modelData)
                selected: root.selected === row.index
                focusIndex: root.showSelection ? root.toggleFocus : -1
                interactive: root.rowEnabled(row.modelData)
                disabledReason: root.disabledReasonOf(row.modelData)
                onActivated: {
                  root.selected = row.index
                }
                onActionClicked: row.modelData.action?.()
                onExtraClicked: row.modelData.extra?.()
                onToggled: key => {
                  root.toggleFocus = (row.modelData.toggles ?? []).findIndex(option => option.key === key)
                  Settings.set(key, !Settings.get(key))
                }
              }

              PathRow {
                id: pathRow
                controlX: root.controlX
                visible: row.modelData.kind === "path"
                anchors.fill: parent
                anchors.topMargin: row.above
                label: row.modelData.label
                // The rows adding a place, saving a profile or doing what a
                // plugin's row does (`submit`, e.g. typing in the Gmail
                // password) hold no setting: always empty.
                value: row.modelData.kind === "path" && !["worldClockAdd", "profileSave"].includes(row.modelData.key) && !row.modelData.submit ? String(Settings.get(row.modelData.key)) : ""
                secret: row.modelData.secret ?? false
                // A widget's click action completes "webapp:" with the web apps' names.
                completionPrefix: WidgetActions.ids.some(id => row.modelData.key === WidgetActions.keyOf(id)) ? "webapp:" : ""
                completions: Settings.webApps.map(app => app.name)
                completionEmptyText: I18n.tr("settings.widgetAction.noWebApps")
                overlayHost: listLayer
                placeholder: row.modelData.placeholder ?? ""
                interactive: root.rowEnabled(row.modelData)
                disabledReason: root.disabledReasonOf(row.modelData)
                swatch: row.modelData.swatch ? String(Settings.get(row.modelData.key)) : ""
                selected: root.selected === row.index
                editing: row.modelData.kind === "path" && root.editKey === row.modelData.key
                onActivated: root.selected = row.index
                onEditRequested: root.editKey = row.modelData.key
                browse: row.modelData.browse ?? ""
                onBrowseRequested: root.browseFor(row.modelData)
                // Only while emptying it changes something: what a setting
                // that can't be empty is given then (its default) may be
                // what it already holds.
                clearable: row.modelData.kind === "path" && !row.modelData.submit && (row.modelData.browse ?? "") !== ""
                  && String(Settings.valid(row.modelData.key, "")) !== String(Settings.get(row.modelData.key))
                onClearRequested: Settings.set(row.modelData.key, "")
                onCommitted: text => {
                  if (root.editKey === row.modelData.key) root.editKey = ""
                  if (row.modelData.key === "profileSave") Profiles.save(text)
                  else if (row.modelData.submit) row.modelData.submit(text)
                  else Settings.set(row.modelData.key, text)
                }
                onCancelled: root.editKey = ""
                onReleased: root.focusTarget.forceActiveFocus()
                onPicked: value => Settings.set(row.modelData.key, value)
                // Out of the way while a color is picked from the screen.
                // (Resuming first, so the panel stays built while hidden.)
                onScreenPickStarted: {
                  SettingsPanelState.resuming = true
                  SettingsPanelState.visible = false
                }
                onScreenPickFinished: SettingsPanelState.visible = true
              }

              DropdownRow {
                id: dropdown
                controlX: root.controlX
                visible: row.modelData.kind === "dropdown"
                anchors.fill: parent
                anchors.topMargin: row.above
                label: row.modelData.label
                options: root.optionsOf(row.modelData)
                current: row.modelData.kind === "dropdown" ? root.currentOf(row.modelData) : null
                selected: root.selected === row.index
                headerHeight: 64
                open: root.openKey === row.modelData.key
                highlighted: root.highlight
                previewFonts: row.modelData.key === "fontFamily" || row.modelData.key === "monoFontFamily"
                positionIcon: row.modelData.positionIcon ?? false
                // Every list floats over the panel, so nothing moves when one opens.
                overlay: true
                overlayHost: listLayer
                interactive: root.rowEnabled(row.modelData)
                disabledReason: root.disabledReasonOf(row.modelData)
                onActivated: root.selected = row.index
                onToggled: root.toggleDropdown(row.modelData)
                onHighlightRequested: index => root.highlight = index
                onChosen: value => {
                  // Close first: applying it may rebuild what the list belongs to.
                  root.openKey = ""
                  root.setValue(row.modelData, value)
                }
              }

              ChoiceRow {
                id: buttonsRow
                controlX: root.controlX
                visible: row.modelData.kind === "buttons"
                anchors.fill: parent
                anchors.topMargin: row.above
                literal: true
                label: row.modelData.label
                options: root.optionsOf(row.modelData)
                current: row.modelData.kind === "buttons" ? root.currentOf(row.modelData) : null
                selected: root.selected === row.index
                interactive: root.rowEnabled(row.modelData)
                disabledReason: root.disabledReasonOf(row.modelData)
                onActivated: root.selected = row.index
                onChosen: value => Settings.set(row.modelData.key, value)
              }

              ChoiceRow {
                id: choiceRow
                controlX: root.controlX
                visible: row.modelData.kind === "choice"
                anchors.fill: parent
                anchors.topMargin: row.above
                label: row.modelData.label
                options: root.languageOptions
                current: I18n.setting
                selected: root.selected === row.index
                onActivated: root.selected = row.index
                onChosen: value => I18n.select(value)
              }
            }
          }
        }
      }

      // A search that finds nothing says so.
      ThemedText {
        visible: root.searching && root.rows.length === 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 20
        text: I18n.tr("settings.search.none", root.query.trim())
        opacity: 0.6
      }

      // Where the visible part is, when the rows don't all fit.
      Rectangle {
        visible: scroller.visibleArea.heightRatio < 1
        anchors.right: parent.right
        y: scroller.visibleArea.yPosition * scroller.height
        width: 4
        height: scroller.visibleArea.heightRatio * scroller.height
        radius: 2
        color: Theme.textColor
        opacity: 0.4
      }
    }
  }

  ThemedText {
    id: hint
    anchors.left: railDivider.right
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.margins: 20
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
    text: I18n.tr("settings.hint")
    opacity: 0.5
    sizeScale: 0.65
  }
}
