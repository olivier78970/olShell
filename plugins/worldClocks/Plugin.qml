import QtQuick
import Quickshell
import qs.components
import qs.config

// The world clocks plugin: the clock panel's Clocks tab (WorldClockTab.qml),
// the time in the places set in the settings (WorldClock.qml, which also
// answers the `worldClocks` IPC calls).
PluginBase {
  // Creates the service as soon as the plugin is on (its IPC calls, the
  // time zones' offsets).
  readonly property var started: WorldClock.wanted

  clockTabs: ({ worldClocks: page })

  // The Clock page's places, a row each with a button taking it out, then a
  // row typing in a place to add (Enter searches for it and adds it), which
  // says how a search went while there's news.
  settingsRows: WorldClock.places.map((clock, index) => ({
    key: "worldClocks.place:" + index,
    category: "panelClock",
    kind: "action",
    label: clock.name + "  (" + clock.zone + ")",
    title: index === 0 ? I18n.tr("settings.worldClocks") : "",
    buttonText: I18n.tr("settings.worldClocks.remove"),
    run: () => WorldClock.remove(index)
  })).concat([{
    key: "worldClocks.add",
    category: "panelClock",
    kind: "path",
    label: I18n.tr("settings.worldClocks.add"),
    title: WorldClock.places.length === 0 ? I18n.tr("settings.worldClocks") : "",
    placeholder: WorldClock.status === "searching" ? I18n.tr("settings.worldClocks.searching", WorldClock.searched)
      : WorldClock.status === "notFound" ? I18n.tr("settings.worldClocks.notFound", WorldClock.searched)
      : WorldClock.status === "network" ? I18n.tr("settings.worldClocks.network")
      : I18n.tr("settings.worldClocks.hint"),
    submit: text => WorldClock.add(text),
    // The page's Reset empties the list.
    settings: ["worldClocks.places"]
  }])

  Component {
    id: page

    WorldClockTab {}
  }
}
