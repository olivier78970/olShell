pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// What a click on a configurable bar widget does. Each of the CPU, RAM,
// storage, network speed, network, Bluetooth, volume and active window
// widgets (and plugins' widgets, such as Gmail and the printer) has a command in the
// settings (`<id>Action`, empty to do nothing), whether it runs in a terminal
// (`<id>ActionTerminal`) and whether its window opens floating in the middle
// of the screen (`<id>ActionFloating`). If the application it started is still
// open, a click switches to its window instead of starting another one: a
// terminal one has a window class of its own (`quickshell-<id>`), the others
// are found by the program's name being their window class (blueman-manager
// has the class "blueman-manager"); an application whose class differs is
// simply started again. A floating one opens like a terminal application of
// the launcher (see TerminalApps.qml), a tiled one is started as it is.
// The command's words are run without a shell. A command "webapp:<name>"
// opens that web app instead (see WebApps.qml; its name in any case), or
// switches to its window, and the terminal and floating options don't apply.
Singleton {
  id: root

  // The widgets with such an action, by id: the shell's, and the plugins'
  // with an `action` in their manifest (Plugins.widgetActions).
  readonly property var ids: ["cpu", "ram", "disk", "network", "connection", "bluetooth", "volume", "activeWindow"].concat(Object.keys(Plugins.widgetActions))

  // The key of the setting holding widget `id`'s command: `<id>Action`, or
  // for a plugin's widget the one its manifest names ("<plugin>.<name>");
  // the terminal and floating settings are that key + "Terminal" / "Floating".
  function keyOf(id) {
    return Plugins.widgetActions[id] ?? id + "Action"
  }

  // The action being run: { words, terminal, floating, windowClass }, once the open
  // windows are known.
  property var pending: null

  // The web app a command names ("webapp:<name>"), as { name, app }: `app`
  // is null when no web app has that name. Null for any other command.
  function webAppOf(command) {
    const match = /^\s*webapp:(.*)$/i.exec(command ?? "")
    if (!match) return null
    const name = match[1].trim()
    return { name: name, app: Settings.webApps.find(app => app.name.toLowerCase() === name.toLowerCase()) ?? null }
  }

  // Runs widget `id`'s action, if it has one: false when it has none, or
  // names a web app that doesn't exist (for a widget with something else to
  // do then). A web app opens on `address` when given (a Gmail
  // notification's mail), else as it is.
  function run(id, address) {
    const command = Settings.get(root.keyOf(id))
    const webApp = root.webAppOf(command)
    if (webApp) {
      if (webApp.app) WebApps.launch(webApp.app, address ?? "")
      return webApp.app !== null
    }
    const words = WebApps.split(command)
    if (words.length === 0) return false
    const terminal = Settings.get(root.keyOf(id) + "Terminal")
    root.pending = {
      words: words,
      terminal: terminal,
      floating: Settings.get(root.keyOf(id) + "Floating"),
      windowClass: terminal ? "quickshell-" + id : words[0].split("/").pop()
    }
    probe.running = true
    return true
  }

  // Switches to the window of the pending action when it is open, else starts it.
  function start(clients) {
    const action = root.pending
    const wanted = action.windowClass.toLowerCase()
    const open = clients.find(client => client.class.toLowerCase() === wanted)
    if (open) Hyprland.dispatch("hl.dsp.focus({ window = " + JSON.stringify("address:" + open.address) + " })")
    else if (action.floating) TerminalApps.launchFloating(action.terminal ? TerminalApps.terminalCommand(action.words, action.windowClass) : action.words)
    else Quickshell.execDetached(action.terminal ? TerminalApps.terminalCommand(action.words, action.windowClass) : action.words)
  }

  // The open windows, asked of Hyprland itself so it's right even after a
  // shell reload.
  Process {
    id: probe
    command: ["hyprctl", "clients", "-j"]

    stdout: StdioCollector {
      onStreamFinished: {
        let clients = []
        try {
          clients = JSON.parse(text)
        } catch (e) {
          // Unreadable answer: start the application.
        }
        root.start(clients)
      }
    }
  }
}
