pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The places of the clock panel's clocks tab (the setting worldClocks.places) and
// their time now. The shell's JavaScript can't convert between time zones,
// so each zone's UTC offset (daylight saving time included) comes from
// timezones.py, asked again when the places change and every ten
// minutes, so a change of daylight saving time is caught. A place is added
// by name: Open-Meteo's place search (as for the weather) gives its time
// zone.
Singleton {
  id: root

  // Whether the plugin is on (this singleton outlives it being turned off).
  readonly property bool on: Plugins.enabled("worldClocks")
  // The places, in order: [{ name, zone }], a name to show and an IANA time
  // zone ("Asia/Tokyo"); those saved that aren't valid are left out.
  readonly property var places: (Settings.pluginValue("worldClocks.places") ?? [])
    .filter(clock => clock !== null && typeof clock === "object"
      && typeof clock.name === "string" && clock.name.trim().length > 0
      && typeof clock.zone === "string" && /^[A-Za-z_]+(\/[A-Za-z0-9_+-]+)*$/.test(clock.zone))
    .map(clock => ({ name: clock.name.trim(), zone: clock.zone }))

  // Adds a place (not twice the same).
  function addPlace(name, zone) {
    if (root.places.some(clock => clock.name === name && clock.zone === zone)) return
    Settings.set("worldClocks.places", root.places.concat([{ name: name, zone: zone }]))
  }

  // Takes place `index` (from 0) out of the list.
  function remove(index) {
    Settings.set("worldClocks.places", root.places.filter((clock, other) => other !== index))
  }

  // Moves place `index` `steps` places later (negative: earlier).
  function move(index, steps) {
    const list = root.places.slice()
    const target = Math.max(0, Math.min(list.length - 1, index + steps))
    if (index < 0 || index >= list.length || target === index) return
    list.splice(target, 0, list.splice(index, 1)[0])
    Settings.set("worldClocks.places", list)
  }

  // Each zone's offset now, by zone: { offset (seconds east of UTC), abbrev }.
  property var zones: ({})
  // The zones wanted: the places'.
  readonly property var wanted: [...new Set(root.places.map(clock => clock.zone))]
  // What the last search for a place to add gave: "" (nothing yet, or it was
  // added), "searching", or "notFound" / "network" with `searched` the name.
  property string status: ""
  property string searched: ""

  // The offset of the zone this computer is in, in seconds east of UTC.
  function localOffset() {
    return -new Date().getTimezoneOffset() * 60
  }

  // The time now in `zone`, as a Date whose own (local) fields read the
  // zone's wall clock time, or null while its offset isn't known.
  function timeIn(zone, now) {
    const known = root.zones[zone]
    if (!known) return null
    return new Date(now.getTime() + (known.offset - root.localOffset()) * 1000)
  }

  // Looks `name` up and adds the place found, with its time zone.
  function add(name) {
    const text = name.trim()
    if (text === "") return
    root.searched = text
    root.status = "searching"
    const request = new XMLHttpRequest()
    request.onreadystatechange = () => {
      if (request.readyState !== XMLHttpRequest.DONE) return
      let found = null
      try {
        if (request.status !== 200) return root.status = "network"
        found = JSON.parse(request.responseText).results?.[0] ?? null
      } catch (e) {
        return root.status = "network"
      }
      if (!found?.timezone) return root.status = "notFound"
      root.addPlace(found.name + (found.country ? ", " + found.country : ""), found.timezone)
      root.status = ""
    }
    request.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=1&language=" + I18n.language + "&name=" + encodeURIComponent(text))
    request.send()
  }

  function refresh() {
    if (root.wanted.length === 0) return
    reader.command = ["python3", Plugins.path("worldClocks", "timezones.py")].concat(root.wanted)
    reader.running = true
  }

  onWantedChanged: root.refresh()

  Process {
    id: reader

    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.zones = JSON.parse(this.text)
        } catch (e) {
          root.zones = {}
        }
      }
    }
  }

  // Every ten minutes, for daylight saving time.
  Timer {
    interval: 10 * 60 * 1000
    repeat: true
    running: root.wanted.length > 0
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  IpcHandler {
    target: "worldClocks"
    enabled: root.on

    // The places, as JSON: [{ name, zone }].
    function list(): string {
      return JSON.stringify(root.places)
    }

    // Looks a place up by name and adds it, with its time zone.
    function add(name: string): void {
      root.add(name)
    }

    // Takes place `index` (from 0) out of the list, or moves it `steps`
    // places later (negative: earlier).
    function remove(index: int): void {
      root.remove(index)
    }

    function move(index: int, steps: int): void {
      root.move(index, steps)
    }
  }
}
