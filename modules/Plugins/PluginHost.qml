import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Loads the Plugin.qml of each plugin that is on (Plugins.loading), and hands
// it to Plugins, which passes on what it provides. A plugin whose Plugin.qml
// doesn't load is noted in Plugins.loadErrors and left out; the rest of the
// shell runs on. Turning a plugin off unloads it. Also answers the `plugins`
// IPC calls.
Scope {
  Instantiator {
    // A loader per usable plugin, active while the plugin is on. The list
    // only changes when a plugin is added or removed on disk, so turning one
    // on or off touches no other plugin's loader.
    model: Plugins.loaders

    Loader {
      id: loader

      required property var modelData
      readonly property string pluginId: loader.modelData.id
      // The plugin's entry point, by its path: Quickshell resolves a path
      // within the shell its own way, which is what lets it `import qs.*`.
      readonly property string url: loader.modelData.dir + "/Plugin.qml"

      active: Plugins.loading.includes(loader.pluginId)
      source: loader.url

      onStatusChanged: {
        if (loader.status === Loader.Ready) {
          Plugins.setLoadError(loader.pluginId, "")
          Plugins.register(loader.pluginId, loader.item)
        } else if (loader.status === Loader.Error) {
          // The Loader doesn't say why; a component made from the same file does.
          const component = Qt.createComponent(loader.url)
          Plugins.setLoadError(loader.pluginId, component.errorString().trim() || "Plugin.qml didn't load")
          Plugins.register(loader.pluginId, null)
        }
      }

      // Nothing is written to Plugins when the loader goes (when the plugin is
      // turned off, or the shell quits): changing bindings while the shell is
      // being torn down crashes it. Plugins.live leaves out the plugins that
      // are no longer on instead.
    }
  }

  IpcHandler {
    target: "plugins"

    // Every plugin found, as JSON: its id, folder ("plugins" for a bundled
    // one, "userPlugins" for a linked one), version, what it adds ("widget",
    // "panel", "clockTab", or "service" for none of them), whether it is on,
    // what is wrong with it ("" for nothing), and its repository's web page
    // ("" for none).
    function list(): string {
      return JSON.stringify(Plugins.found.map(plugin => ({
        id: plugin.id,
        folder: plugin.folder,
        version: plugin.manifest.version ?? "",
        types: Plugins.typesOf(plugin),
        enabled: Plugins.enabled(plugin.id),
        loaded: Plugins.live[plugin.id] !== undefined,
        error: Plugins.errorOf(plugin.id),
        repository: plugin.repository
      })))
    }

    // Turns plugin `id` on (it loads, and its widgets come back to the bar).
    function enable(id: string): void {
      Settings.setPluginEnabled(id, true)
    }

    // Turns plugin `id` off (it unloads; its widgets keep their place on the
    // bar for when it is on again).
    function disable(id: string): void {
      Settings.setPluginEnabled(id, false)
    }

    // Installs a plugin from `source`, a git URL (cloned into
    // ~/.local/share/olShell/plugins/<id>) or a plugin's folder (used where
    // it is), into this shell and the other copy, puts its widgets on the bar
    // and restarts the shell. "" once started, else why it can't be; a
    // failure on the way shows on the settings' Plugins page.
    function install(source: string): string {
      return Plugins.install(source)
    }

    // Removes user plugin `id` for good (never a bundled one): its link
    // leaves this shell and the other copy, and its settings are forgotten;
    // its own folder is kept. "" once started, else why it can't be; a
    // failure on the way shows on its settings row.
    function remove(id: string): string {
      return Plugins.remove(id)
    }

    // The user plugins whose repository has a release tag newer than their
    // version, as JSON ({ id: tag }), from the last check (half a minute after the shell starts,
    // then every three hours, or checkUpdates()).
    function updates(): string {
      return JSON.stringify(Plugins.updatable)
    }

    // Checks now which user plugins have an update waiting (nothing is
    // downloaded). "" once started, else why it can't be.
    function checkUpdates(): string {
      return Plugins.checkUpdates()
    }

    // Updates user plugin `id` to its repository's newest release tag (only
    // one updates() lists), then restarts the shell. "" once started, else why
    // it can't be; a failure on the way shows on its settings row.
    function update(id: string): string {
      return Plugins.update(id)
    }

    // What is wrong with each plugin that has a problem, as JSON, by id.
    function errors(): string {
      const errors = {}
      for (const plugin of Plugins.found) {
        const error = Plugins.errorOf(plugin.id)
        if (error !== "") errors[plugin.id] = error
      }
      return JSON.stringify(errors)
    }
  }
}
