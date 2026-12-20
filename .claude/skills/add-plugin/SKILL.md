---
name: add-plugin
description: Write an olShell plugin - a feature in a folder of its own (plugins/<id> bundled, or an external repository linked into userPlugins/) giving bar widgets, full-screen panels, settings and en/fr/es texts through plugin.json, Plugin.qml and translations.json, with no edit to the shell's own files - or turn an existing feature into one. Use it whenever the user wants a plugin, an add-on, an extension, a feature developed independently or in its own repository, or a built-in feature moved out of the core, even if they don't say "plugin".
---

# Writing an olShell plugin

[docs/plugins.md](../../../docs/plugins.md) is the reference: the folder, `plugin.json`, `translations.json`, `Plugin.qml`, linking an external one. [plugins/emoji](../../../plugins/emoji) is the example to copy. This skill lists what is easy to get wrong.

## Bundled or external

- **Bundled** (`plugins/<id>/`, tracked): a feature of this repository that can be turned off. Run `scripts/plugins.py sync` after adding or removing the folder, and commit the regenerated `plugins/index.json` and `plugins/Imports.qml`.
- **External** (a repository of its own): link it with `.claude/skills/test-deploy/scripts/shell.sh plugin link <dir>`. It lands in `userPlugins/` of both shells, git-ignored, untouched by a deploy. Never commit `userPlugins/`. Installing one from a git URL or a folder (checked, linked into both shells, its widgets placed, the shell restarted) is `plugins install <source>` through IPC, or the Install a plugin field on the settings' Plugins page; removing it for good (link and settings, in both shells) is `plugins remove <id>` through IPC, or the trash icon beside its check box on the settings' Plugins page.
- **External plugin developed with Claude in its own repository**: export the `olshell-plugin` skill into it with `.claude/skills/add-plugin/scripts/export-skill.py <plugin dir>`. That writes `<plugin dir>/.claude/skills/olshell-plugin/`: this skill's rules and testing, docs/plugins.md and example plugins, generated from `export/SKILL.md.in`. Edit the template or this file, never the export, and export again after changing them.
- A new plugin folder needs a **shell restart**, not a live reload: Quickshell registers a QML module only at start. Without one, its singletons are `ReferenceError`s.

## Rules the checks enforce

`scripts/plugins.py check` (part of `.claude/scripts/check-all.sh`) checks these:
- The folder name is the id, in camelCase, and so is `plugin.json`'s `id`. `apiVersion` is `Plugins.apiVersion` (1).
- Widget ids are the plugin's id, or start with it. Each has a `settings.widget.<widget id>` text. Widget files are named `*Button.qml` or `*Widget.qml`, so `check-clicks.py` checks their click rules.
- Each setting has a `default`. A number has `limits` around it, and a choice's `choices` is a list holding the default, or `"panelPlacements"`. Each row's `key` is a setting of the plugin's, with its key written **without** the plugin id. A choice row among its own values has an `optionPrefix`, with a text per value.
- Every text key exists in en, fr and es with the same placeholders. None is the shell's own or another plugin's.
- A panel State (a singleton with `visible`) opens through `Panels.open()` and is listed in Plugin.qml's `panels` and in the manifest's `panels` (which the settings' Plugins page reads to say the plugin adds a panel).

## What the checks can't see

- **Don't edit the shell's files** for a plugin: not `Settings.qml`, `BarWidgets.qml`, `Panels.qml`, `Translations.qml` or `shell.qml`. If the plugin needs something the interface doesn't give, extend the interface (config/Plugins.qml, components/PluginBase.qml, docs/plugins.md) for every plugin, and say so.
- Settings are read with `Settings.pluginValue("<id>.<name>")`, which is reactive in bindings. Don't add them to `Defaults.qml`.
- A plugin turned off and on again is built anew: what it keeps goes in a State singleton of its folder.
- A plugin's singletons outlive its being turned off: one with an IPC target, a process or a timer stops itself with `Plugins.enabled("<id>")` (a widget's `Settings.widgetEnabled("<widget>")` already includes it).
- Its data files are found with `Plugins.path("<id>", "<file>")`, not `Quickshell.shellPath` (an external plugin isn't under the shell).
- `Plugin.qml` imports `QtQuick` for `Component`.
- A singleton that must run from the start (a watcher, an IPC target) is only made once used: reference it from Plugin.qml (`readonly property var x: MySingleton.prop`), as the printer plugin does. Bind yes/no settings as `Settings.pluginValue(...) === true`: the value can be `undefined` for a moment while the manifests load.
- A clock panel tab: `clockTabs` in the manifest (id, label, icon, `shown`, `after`) and in Plugin.qml (the page's Component, by tab id), as the weather plugin does; see docs/plugins.md.
- A row that does something other than set a setting (a password sent to the keyring), or changes with the plugin's state, goes in Plugin.qml's `settingsRows` (`submit`, `enabled`, `after`), not the manifest.
- **Moving a built-in feature into a plugin:** give each moved setting its old key as `formerKey`, so the saved value and the profiles' carry over. Keep the widget id, so the saved bar layout still places it. Move its texts out of `Translations.qml` with their keys unchanged. Then use the `remove-feature` skill's leftover search on the old names.

## Testing

With the checkout running (`test-deploy` skill):

```sh
S=.claude/skills/test-deploy/scripts/shell.sh
$S ipc plugins list            # loaded, no error
$S ipc plugins errors          # {} when all is well
$S ipc <its target> <function>
$S ipc settings choose <id>.<name> <value>; $S ipc settings getChoice <id>.<name>
$S ipc plugins disable <id>; $S ipc <its target> <function>   # "Target not found."
$S ipc plugins enable <id>
$S errors
```

Then tell the user where its rows are: the settings' **Plugins** category, and the pages its rows are on.
