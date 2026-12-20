## Plugins

A plugin is a feature kept in a folder of its own: bar widgets, full-screen panels, clock panel tabs, settings and texts, written and turned on or off without touching the rest of the shell. The emoji panel is one ([plugins/emoji](../plugins/emoji)), and the example to copy.

- **Bundled** plugins live in [plugins/](../plugins), in this repository.
- **External** plugins live in a repository of their own, anywhere (e.g. `~/.local/share/olShell/plugins/<id>`), and are linked into `userPlugins/` (git-ignored) of the shell that uses them.

The settings' **Plugins** category lists every plugin found, the bundled ones on its **Bundled** tab and the user's (`userPlugins/`) on its **User plugins** tab, with a check box turning it on or off, what it adds under its name (**Bar widget**, **Panel**, **Clock tab**, or **Service** for none of them; from its manifest's `widgets`, `panels` and `clockTabs`), and in its tooltip what it does, or why it didn't load. From a script:

```sh
quickshell -p . ipc call plugins list          # every plugin as JSON: folder, version, what it adds, on or off, loaded, problem
quickshell -p . ipc call plugins disable emoji # off: unloaded, its widgets leave the bar (keeping their place) and its IPC calls go
quickshell -p . ipc call plugins enable emoji  # on again
quickshell -p . ipc call plugins errors        # what is wrong with each plugin that has a problem, by id
quickshell -p . ipc call plugins install https://github.com/someone/myPlugin.git # install one (see below)
quickshell -p . ipc call plugins remove myPlugin # a user plugin removed for good (see below)
quickshell -p . ipc call plugins updates       # the user plugins with a newer release, as JSON { id: tag } (see below)
quickshell -p . ipc call plugins checkUpdates  # look for updates now
quickshell -p . ipc call plugins update myPlugin # update one, then restart the shell
```

A plugin that doesn't load (a QML error, a manifest for another interface version) is left out and reported there; the rest of the shell runs on.

### Installing a plugin

The **User plugins** tab of the settings' **Plugins** category starts with an **Install a plugin** field: paste a git URL or the path of a plugin's folder (or pick the folder with the folder button) and press Enter, then confirm with **Install** (a plugin's code runs with your rights: install only what you trust). `plugins install <url or folder>` is the same through IPC, without the confirmation, and `scripts/plugins.py install <url or folder>` from a terminal, which then asks for a restart.

- A git URL is cloned into `~/.local/share/olShell/plugins/<id>` (installing it again uses that clone); a folder, such as one you are developing, is used where it is.
- The plugin is checked first (its manifest, interface version and texts, and that no plugin has its id); one that fails isn't installed, and the reason shows under the field.
- It is linked into this shell and the other copy (the deployed one or a checkout, as for removing), its widgets go at the end of the bar's right zone, and the shell restarts on its own: Quickshell only registers a new plugin when it starts.

### Updating a user plugin

A plugin's releases are its repository's version tags, `v1.2.0` or `1.2.0`, each on a commit whose `plugin.json` gives that `version`. Each user plugin's name on the **User plugins** tab has its installed version beside it (`v1.2.0`, from its `plugin.json`), and clicking the name opens its repository in the browser. Half a minute after the shell starts, then every three hours, or when you press **Check for updates** at the top of the **User plugins** tab (which then says how many it found, or that all are up to date), the shell asks each user plugin's repository (one cloned from git, with an `origin`) for its tags; nothing is downloaded for that. A plugin whose newest tag is a higher version than its `plugin.json` gives, on a commit its folder doesn't hold yet, gets an **Update to v1.2.0** button on its row of the **User plugins** tab, beside its trash icon, and only then. While one has, the settings icon on the bar, the **Plugins** category and its **User plugins** tab are in the accent color, and hovering the settings icon lists the updates (each plugin's version now and the release available). The button fetches that tag (the row's subtitle says while it updates, or why it couldn't) and fast-forwards the folder to it, checks the plugin as installing does (putting it back as it was if the release breaks it), then restarts the shell. A folder with uncommitted changes, or commits of its own that the tag doesn't follow, isn't updated; one past the tag (a plugin being developed) is offered nothing. `plugins update <id>` is the same through IPC, `scripts/plugins.py updates` and `scripts/plugins.py update <id>` from a terminal (restart the shell after). The other copy linking the same folder gets the update at its next start.

To publish a release of your plugin: raise `version` in `plugin.json`, commit, then `git tag v1.2.0 && git push --tags`.

### Linking an external plugin

From the olShell checkout:

```sh
.claude/skills/test-deploy/scripts/shell.sh plugin link ~/src/myPlugin   # into both the checkout and the deployed copy
.claude/skills/test-deploy/scripts/shell.sh plugin unlink myPlugin
scripts/plugins.py link ~/src/myPlugin [shell dir...]                     # the same, for any shell folder (this one by default)
```

Then restart the shell: Quickshell only registers a new plugin's QML module when it starts. After that, editing the plugin's files reloads it live like the rest of the shell. A deploy (`shell.sh deploy`) leaves `userPlugins/` alone.

### Removing a user plugin

The **User plugins** tab of the settings' **Plugins** category has a trash icon beside each plugin's check box (those of `userPlugins/`; a bundled one can only be turned off), or the Delete key on its row, clicked twice: the first asks for the confirmation, which the plugin's subtitle explains; `plugins remove <id>` is the same through IPC. It takes the plugin out of the running shell and of the other copy linking the same folder (the deployed one or a checkout: `scripts/plugins.py` remembers the shell folders it has worked on, in `~/.local/state/olShell/shells`), with no restart, and forgets its settings, its being off and its widgets' places on the bar in each, so linked again it starts afresh. The plugin's own folder is kept; one copied into `userPlugins/` rather than linked goes to the trash. The other shells' settings files are backed up first, in `~/.cache/olshell-backups`.

With no shell running, `scripts/plugins.py remove <id> [shell dir]` does the same. Unlinking (`shell.sh plugin unlink`) only takes the link out, and keeps the settings.

### Developing a plugin with Claude

Claude Code only reads a repository's skills when it starts in it, so a plugin's own repository doesn't see olShell's. Export the plugin skill into it, from the olShell checkout:

```sh
.claude/skills/add-plugin/scripts/export-skill.py ~/src/myPlugin   # writes ~/src/myPlugin/.claude/skills/olshell-plugin/
```

The skill holds what writing a plugin needs: the steps before the first edit (finding the olShell checkout, which Claude uses for the checks and the tests, linking the plugin, restarting the shell), the rules, this page, and the emoji, printer, weather and world clocks plugins as examples. Commit it with the plugin, and export it again when the shell changes (the skill says when its plugin interface version no longer matches the shell's). Claude started in the plugin's repository then uses it for any change; it finds the olShell checkout it was exported from (wherever that is cloned), or the one `$OLSHELL` names.

### What a plugin is made of

```
myPlugin/                  the folder is named after the plugin's id, in camelCase
  plugin.json              the manifest
  Plugin.qml               the entry point, built while the plugin is on
  translations.json        its texts, in en, fr and es
  MyPluginButton.qml ...   its widgets (named *Button.qml or *Widget.qml), panels, State singletons, data
```

The folder is a QML module of its own, `qs.plugins.<id>` or `qs.userPlugins.<id>`, so its files see each other (singletons included) without an import, and import the shell's as usual: `qs.config` (Settings, Theme, I18n, Panels, Plugins), `qs.components`, `qs.services`.

**plugin.json:**

```json
{
  "id": "myPlugin",
  "apiVersion": 1,
  "version": "1.0.0",
  "widgets": [ { "id": "myPlugin", "icon": "󰐱", "action": "action" } ],
  "panels": [ "MyPluginState" ],
  "settings": {
    "placement": { "default": "bar-center", "choices": "panelPlacements" },
    "count": { "default": 3, "limits": [1, 10] },
    "loud": { "default": false },
    "mode": { "default": "fast", "choices": ["fast", "slow"] },
    "greeting": { "default": "" },
    "action": { "default": "" },
    "actionTerminal": { "default": false },
    "actionFloating": { "default": false }
  },
  "pages": [ { "id": "myPluginWidget", "kind": "widget", "label": "myPlugin.plugin.name" } ],
  "rows": [
    { "key": "placement", "page": "panels", "kind": "dropdown", "positionIcon": true, "label": "settings.placement.myPlugin" },
    { "key": "count", "page": "myPluginWidget", "kind": "slider", "label": "myPlugin.count", "step": 1, "unit": " items" },
    { "key": "loud", "page": "myPluginWidget", "kind": "toggle", "label": "myPlugin.loud" },
    { "key": "mode", "page": "myPluginWidget", "kind": "buttons", "label": "myPlugin.mode", "optionPrefix": "myPlugin.mode" },
    { "key": "greeting", "page": "myPluginWidget", "kind": "text", "label": "myPlugin.greeting", "placeholder": "myPlugin.greeting.hint" },
    { "key": "action", "page": "myPluginWidget", "kind": "text", "label": "settings.widgetAction", "placeholder": "settings.widgetAction.none" },
    { "key": "actionTerminal", "page": "myPluginWidget", "kind": "toggle", "label": "settings.widgetActionTerminal" },
    { "key": "actionFloating", "page": "myPluginWidget", "kind": "toggle", "label": "settings.widgetActionFloating" }
  ]
}
```

- `repository` (optional): the web page of its repository, which its name on the **User plugins** tab opens; without it, the name opens the web page of the git `origin` of its folder (an `https` remote as it is, an ssh one such as `git@github.com:owner/repo.git` as its `https` address), and a plugin with neither isn't a link.
- `apiVersion`: the plugin interface it was written for; the shell has version 1 (`Plugins.apiVersion`) and doesn't load a plugin asking for another.
- `panels`: the State singletons of its full-screen panels (their files' names without `.qml`), the same as Plugin.qml's `panels`; the settings' Plugins page says from it that the plugin adds a panel, even while it is off.
- `widgets`: its bar widgets, each with the icon the layout editor shows. A widget id is the plugin's id or starts with it (`myPluginClock`), and its name in the layout editor is the text `settings.widget.<widget id>`. They go on the bar like the shell's own: from the layout editor, or `settings place <widget> <zone>`. A widget's `action` names a text setting holding the command a click runs, like the shell's configurable widgets (see [Widget click actions](panels-and-apps.md#widget-click-actions)), with the yes/no settings `<it>Terminal` and `<it>Floating` beside it; the widget runs it with `WidgetActions.run("<widget id>")` (`import qs.services`), which is false when there is none, and its text row completes `webapp:` names.
- `settings`: each setting's built-in value and, for a number, its `limits` (and `decimals`, none by default); for a choice, its `choices`, a list or `"panelPlacements"` (where a panel can open, as the shell's panels). Text without choices takes any text; with `"color": true` it is a color, `"#rrggbb"` (its default too; anything else saved gives the default), and its `text` row has a swatch opening a color picker; with `"path": true` it is a folder or file, `~` for the home folder, and anything that isn't then an absolute path is the default. A setting's key is `<plugin id>.<name>` (`myPlugin.count`): `Settings.pluginValue("myPlugin.count")` reads it, and `Settings.set`, the settings IPC calls (`set`, `choose`, `get`, `getChoice`, `map`), a page's Reset and the profiles treat it like any other. A setting moved into a plugin from the shell gives its former key as `formerKey`, so the value saved under it, and in the profiles, still counts.
- `pages`: settings pages of its own, in the **Bar widgets › Widgets** dropdown (`kind: "widget"`) or the **Panels › Panels** dropdown (`kind: "panel"`). Their ids start with the plugin's id.
- `rows`: the settings panel's rows, each on a page: one of its own `pages`, or any of the shell's by id (`panels` for the Placement tab; `settings map` lists them). `kind` is `toggle`, `slider` (`step`, `decimals` shown, `prefix` and `unit` around the value), `dropdown`, `buttons` or `text` (a field typed in, with a `placeholder`, and with `"browse": "file"` or `"folder"` a button opening the system file picker); a setting whose default is a list (`[]`) holds anything JSON (the plugin checks its entries), edited by rows of its own (see `settingsRows`); `label`, `tooltip`, `placeholder` and `title` (a heading above the row) are text keys; a choice among its own values names each one with the text `<optionPrefix>.<value>`. A row with `"enabledWhen": { "<setting>": <value>, … }` is greyed out unless those settings of the plugin's have those values (e.g. `{ "caps": true }`, or `{ "image": "" }` for a color used only without a picture).

**translations.json:** `{ "en": { "key": "text", … }, "fr": { … }, "es": { … } }`, the same keys in each, `{0}`, `{1}`… for the arguments, as in [config/Translations.qml](../config/Translations.qml). Every visible text goes through `I18n.tr("key")`, which looks in the shell's texts, then the plugins'. A plugin's keys start with its id (but `settings.widget.<widget id>` and `settings.placement.<id>`), and `check` refuses one that is already the shell's or another plugin's. `<id>.plugin.name` and `<id>.plugin.description` name and describe it on the Plugins page.

**Plugin.qml:**

```qml
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

PluginBase {
  // Its bar widgets' components, by widget id.
  widgets: ({ myPlugin: button })
  // Its panels' States, which join Panels.all, and the panel each widget opens.
  panels: [MyPluginState]
  widgetPanels: ({ myPlugin: MyPluginState })
  // Rows the manifest can't describe (see below).
  settingsRows: []

  Component {
    id: button

    MyPluginButton {}
  }

  IpcHandler {
    target: "myPlugin"
    enabled: Settings.widgetEnabled("myPlugin")

    function toggle(): void {
      MyPluginState.toggle()
    }
  }

  // The panel is built only while it is open, and stays a moment after it closes, to animate away.
  Linger {
    id: linger
    when: MyPluginState.visible
  }

  LazyLoader {
    active: linger.active && Settings.widgetEnabled("myPlugin")

    MyPluginPanel {}
  }
}
```

A panel State opens through `Panels.open()`, which closes the other panels first. One with `readonly property bool keepsOthers: true` (like the workspace cube's) opens over them instead: the panels, menus and pop-ups already open stay open under it, the bar pausing its focus grab and its click catcher meanwhile (`Panels.othersKept`). Where the panels, menus and pop-ups show on each screen is in `Panels.areasOn(<screen name>)` (each bar and each panel in a window of its own registers its areas, see `Panels.areaSources`), which the cube uses to draw them on its faces.

Its children (IPC targets, loaders, processes) run as long as the plugin is on. A singleton of the plugin is only made when something uses it, and it outlives the plugin being turned off: one with an IPC target, a process or a timer stops itself with `Plugins.enabled("<id>")` (a widget's `Settings.widgetEnabled("<widget>")` already includes it). One that has to run from the start one that has to run from the start (a watcher, an IPC target) gets a `readonly property var x: MySingleton.prop` in Plugin.qml, as the printer plugin does.

`settingsRows` holds rows that change with the plugin's state or do something other than set a setting, in the format of [SettingsPages.qml](../modules/Settings/SettingsPages.qml)'s rows: `key`, `category` (the page), `kind`, `label`, `placeholder`, and `after`, the key of the row it goes after (else at the end of the plugin's rows). A text row (`kind: "path"`, `secret: true` to hide what is typed) with `submit: text => …` holds no setting: Enter calls it, and the field shows empty. `enabled: () => …` greys the row out while it returns false, with `disabledReason` as the tooltip. The Gmail plugin's app password row is one (a user plugin, in a repository of its own: its `Plugin.qml`). An `"action"` row has a button: `buttonText`, and `run: () => …` for what it does. `settings: ["<plugin>.<name>"]` on a row puts a setting no row is named after (a list edited by such rows) in the page's **Reset**. The world clocks plugin's rows are both ([plugins/worldClocks/Plugin.qml](../plugins/worldClocks/Plugin.qml)). A full-screen panel follows the shell's: a `pragma Singleton` State with `visible` and a `toggle()` that opens through `Panels.open()` (which closes the other panels first), and a panel extending `ModalPanel` with `placement: Settings.pluginValue("myPlugin.placement")`; see the `add-panel` skill for the rest. A widget follows the bar's click rules (left the action, middle an alternative action, right a menu; see the `add-bar-widget` skill). `Plugins.path(id, file)` gives the path of a file of the plugin's folder, for its data. Anything kept between openings goes in the State: a plugin turned off and on again is built anew.

### A tab of the clock panel

A plugin can add a tab to the clock panel (opened from the bar's clock). The panel itself only has the Agenda: its other tabs are plugins. [plugins/weather](../plugins/weather) is the example (the Weather tab, its service and its settings); [plugins/performance](../plugins/performance) and [plugins/media](../plugins/media) are the smallest (a page and its check box), and [plugins/worldClocks](../plugins/worldClocks) adds rows of its own to the Clock settings page (a list of places, each with a Remove button).

The manifest declares it, with a text key for its name and an icon:

```json
"clockTabs": [ { "id": "myPluginTab", "label": "myPlugin.tab", "icon": "󰎞", "shown": "showTab", "after": "media" } ],
"settings": { "showTab": { "default": true } }
```

- `id` is the plugin's id, or starts with it.
- `shown` (optional) names a yes/no setting of the plugin's that shows or hides the tab: its check box joins the **Tabs** row of the settings' **Panels › Panels › Clock** page. Without it, the tab shows while the plugin is on.
- `after` (optional) is the tab it comes after: `agenda`, or another plugin's tab (`performance`, `media`, `weather`, `worldClocks`...), whichever order the plugins are found in; else it comes last.

Plugin.qml gives its page, by tab id:

```qml
clockTabs: ({ myPluginTab: page })

Component {
  id: page

  MyPluginPage {}
}
```

The page is an Item as wide as the panel, which sets its own `implicitHeight` (the panel grows and shrinks to the tab shown). It is built while the panel is open, like the other tabs, and again when the plugin is turned on: what it keeps goes in a singleton. Tab and Shift+Tab reach it like the others. Its settings rows go on the Clock page with `"page": "panelClock"` (a `title` text key puts a heading above the first one).

### Following the settings panel

While the settings panel is open, `SettingsPanelState` ([config/SettingsPanelState.qml](../config/SettingsPanelState.qml)) says what it shows: `shownPage`, the id of the page whose settings are on screen (a plugin's own page id when the picked widget or panel is the plugin's; `""` while the panel is closed), `screenName`, the screen it is on, and `panelWidth`, its width; `Settings.settingsPlacement` says where it sits. A plugin can show something beside it while its page is shown, as the workspace cube shows a live preview of itself ([plugins/cube/CubePreview.qml](../plugins/cube/CubePreview.qml)). A window shown beside an open panel, to be clicked without closing it, counts itself in `Panels.pickersOpen` (which pauses the bar's focus grab) and registers with `BarSlots.registerBesidePanel(window)` (unregistering as it goes), giving `screen`, `holeX`, `holeY`, `holeWidth` and `holeHeight`, its place on that screen: the bar's click catcher, which closes a panel attached to the bar on a click outside it, then leaves a hole over it.

### Taking over workspace switches

The shell's own workspace switches, the `workspaces focus <n>` IPC call (which workspace shortcuts call) and the bar's workspaces widget, go through `WorkspaceSwitch.focus(id)` ([config/WorkspaceSwitch.qml](../config/WorkspaceSwitch.qml)). A plugin can play them its own way by setting `WorkspaceSwitch.handler` to a function taking the workspace id: it returns `true` when it switches itself (with `Hyprland.dispatch`), `false` to leave it to a plain switch. Set it while the feature is on and put it back to `null` when it goes, as the workspace cube does ([plugins/cube/CubeSwitch.qml](../plugins/cube/CubeSwitch.qml)). One plugin at a time can hold it.

### Checking a plugin

```sh
scripts/plugins.py check     # every plugin: manifest, texts in the three languages, rows, panel States
.claude/scripts/check-all.sh # with the shell's other checks
```

`scripts/plugins.py sync` writes `index.json` and `Imports.qml` in `plugins/` and `userPlugins/` (`link` and `unlink` run it): the list of plugins the shell reads, and the imports that make Quickshell register each plugin's module. Run it after adding or removing a bundled plugin; `check` says when they are out of date.
