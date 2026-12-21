pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config

// The login screen's theme: SDDM's [Theme] Current, a system setting rather
// than one of the shell's (it isn't in Settings.json, profiles or resets).
// It lists the installed themes, previews one in SDDM's greeter in test mode
// (a window, without logging out) and makes one the login screen's through
// pkexec, which asks for the administrator password (scripts/sddm-theme.py).
// Each listing checks every theme (`check`: its files, and the greeter
// loading it without falling back to SDDM's embedded theme), keeping its QML
// errors and warnings; only a theme with no problem can be applied.
// The preview acts as a panel (config/LoginScreenPreviewState.qml): the
// greeter fullscreen on the focused monitor, as at login (a Hyprland rule set
// just before it opens), under a backdrop of the shell's closing it on Escape
// (modules/LoginScreen/LoginScreenPreviewPanel.qml). Hyprland runs in a
// submap of the preview's meanwhile, whose only binds are Super+Q and
// Escape: the other keybindings, those dragging and resizing a window
// included, do nothing until it closes. The greeter stays the active window,
// so Super+Q, closing the active window, closes it.
// The user's own themes (~/.local/share/olShell/sddm-themes) are listed with
// the system's: SDDM can't read the user's home folder at login, so applying
// one copies it into SDDM's theme folder first (and updates the copy when
// the user's has changed). The olShell theme among them (the lock screen as
// a login screen) shows what the shell keeps in step in its data folder:
// the main monitor's wallpaper, the colors, the font and the texts, written
// whenever they change, into the user's copy and into the installed one,
// whose data folder is the user's (no password).
//   quickshell -p . ipc call loginScreen list
//   quickshell -p . ipc call loginScreen current
//   quickshell -p . ipc call loginScreen preview <theme>
//   quickshell -p . ipc call loginScreen closePreview
//   quickshell -p . ipc call loginScreen apply <theme>
//   quickshell -p . ipc call loginScreen remove <theme>
Singleton {
  id: root

  // The themes, the system's and the user's ([{ id, name, qt, screenshot,
  // dir, user, installed, upToDate }], sorted by name; the screenshot a path,
  // "" for none; see scripts/sddm-theme.py), empty until listed.
  property var themes: []

  // The theme SDDM uses, "" for its built-in one.
  property string current: ""

  // Whether the list has been read once (until then `current` means nothing).
  property bool listed: false

  // The theme picked in the settings, previewed and applied from there: the
  // one in use until another is picked.
  property string picked: ""
  readonly property string selected: root.picked !== "" ? root.picked : root.current

  // Whether pkexec is asking for the password or the theme is being written.
  readonly property bool applying: applier.running || remover.running || userRemover.running

  // Whether theme `id` can be removed: one of the user's, not in use.
  function canRemove(id) {
    const theme = root.themeOf(id)
    return theme !== null && theme.user && id !== root.current
  }

  // Removes user theme `id` (see canRemove()): its installed copy first,
  // through pkexec, then, once that worked, the user's folder, without
  // asking again. The password is the confirmation, so it is asked even for
  // a theme never applied (which has no copy to delete).
  function remove(id) {
    if (!root.canRemove(id) || root.applying) return
    const theme = root.themeOf(id)
    userRemover.command = ["python3", "-I", Paths.sddmThemeScript, "remove-user", id]
    remover.command = ["pkexec", "/usr/bin/python3", "-I", Paths.sddmThemeScript, "remove", id, theme.dir, Quickshell.env("USER")]
    remover.running = true
  }

  // (A cancelled password removes nothing, the user's folder included.)
  Process {
    id: remover
    stderr: StdioCollector {
      onStreamFinished: if (this.text.trim() !== "") console.warn("LoginScreen:", this.text.trim())
    }
    onExited: code => {
      if (code === 0) userRemover.running = true
      else root.refresh()
    }
  }

  Process {
    id: userRemover
    stderr: StdioCollector {
      onStreamFinished: if (this.text.trim() !== "") console.warn("LoginScreen:", this.text.trim())
    }
    onExited: root.refresh()
  }

  // What the olShell theme shows: the main monitor's wallpaper, then the
  // values of its data/theme.conf (see sddm/olshell/Main.qml).
  readonly property string olshellWallpaper: BingWallpaper.resolve(ThemeState.wallpaperOf(Settings.activeMainMonitor))
  readonly property var olshellValues: ({
    backgroundColor: String(Theme.backgroundColor),
    textColor: String(Theme.textColor),
    accentColor: String(Theme.accentColor),
    pillColor: String(Theme.pillColor),
    warningColor: String(Theme.warningColor),
    fontFamily: Theme.fontFamily,
    fontWeight: String(Theme.fontWeight),
    fontSize: String(Theme.fontSize()),
    radius: String(Theme.radius),
    locale: I18n.value("format.locale") ?? "en_US",
    timeFormat: I18n.value("lock.timeFormat"),
    dateFormat: I18n.value("lock.dateFormat"),
    prompt: I18n.tr("lock.prompt"),
    checking: I18n.tr("lock.checking"),
    wrong: I18n.tr("lock.wrong"),
    welcome: I18n.tr("login.welcome", "{0}"),
    session: I18n.tr("login.session", "{0}"),
    suspend: I18n.tr("power.suspend"),
    reboot: I18n.tr("power.restart"),
    shutdown: I18n.tr("power.shutdown")
  })
  // All of it, which changes whenever any of it does.
  readonly property bool hasOlshell: root.themeOf("olshell")?.user ?? false
  readonly property string olshellWanted: JSON.stringify([root.olshellWallpaper, root.olshellValues, root.hasOlshell, root.current])

  // Writes them into the theme's data folders, if the user has it.
  function syncOlshell() {
    if (!root.hasOlshell) return
    syncer.running = false
    syncer.command = ["python3", "-I", Paths.sddmThemeScript, "sync-olshell", root.olshellWallpaper]
      .concat(Object.keys(root.olshellValues).map(key => key + "=" + root.olshellValues[key]))
    syncer.running = true
  }

  // Once they have stopped changing (a wallpaper carousel stepped through).
  onOlshellWantedChanged: syncTimer.restart()

  Timer {
    id: syncTimer
    interval: 1500
    onTriggered: root.syncOlshell()
  }

  Process {
    id: syncer
  }

  // What the check found of each theme, by id: { problem, errors, warnings }
  // (`problem` null when it would show at login, else no-main, no-greeter,
  // fallback or crashed; see scripts/sddm-theme.py). A theme not in it yet
  // is being checked.
  property var checks: ({})
  readonly property bool checking: checker.running

  // Whether theme `id` can be applied: checked, with no problem, and not
  // the one in use, unless it is a user theme whose installed copy is
  // missing or older (applying it again updates it).
  function canApply(id) {
    const theme = root.themeOf(id)
    return theme !== null && root.checks[id]?.problem === null
      && (id !== root.current || (theme.user && !theme.upToDate))
  }

  // The theme named `id`, or null.
  function themeOf(id) {
    return root.themes.find(theme => theme.id === id) ?? null
  }

  // Reads the themes and the one in use again (the settings panel does when
  // it opens, so a theme just installed is offered).
  function refresh() {
    if (!lister.running) lister.running = true
  }

  // The preview's window as `hyprctl clients -j` gives it (its place `at`
  // and `size` on the desktop, its `monitor` and `workspace`), null while
  // no preview is open or its window isn't mapped yet.
  property var previewWindow: null

  // Opens theme `id`'s preview, in place of one already open (the settings
  // panel goes away meanwhile).
  function preview(id) {
    if (root.themeOf(id) !== null) LoginScreenPreviewState.open(id)
  }

  // Closes the preview (bringing back the settings panel it was opened from).
  function closePreview() {
    LoginScreenPreviewState.close()
  }

  // Runs the greeter while the preview panel is open, on its theme.
  Connections {
    target: LoginScreenPreviewState

    function onVisibleChanged() {
      if (LoginScreenPreviewState.visible) root.startGreeter()
      else root.stopGreeter()
    }

    function onThemeChanged() {
      if (LoginScreenPreviewState.visible) root.startGreeter()
    }
  }

  // Makes the preview's window Hyprland's active one when it isn't (opened
  // from the settings, the window they gave the keyboard back to stays
  // active, the backdrop holding the keyboard): what acts on the active
  // window, a keybinding closing it say, then acts on the preview, not on a
  // window behind it.
  function keepActive(found) {
    if (found.focusHistoryID === 0) return
    Hyprland.dispatch("hl.dsp.focus({ window = " + JSON.stringify("address:" + found.address) + " })")
  }

  // Whether a greeter is being started (the end of the one it replaces then
  // closes nothing), and whether its window rule has been set.
  property bool switching: false
  property bool ruleSet: false

  // Starts the greeter on the preview's theme, replacing one running: the
  // window rule first, and the previous greeter gone, then the new one.
  function startGreeter() {
    if (root.themeOf(LoginScreenPreviewState.theme) === null) return
    root.switching = true
    root.ruleSet = false
    root.previewWindow = null
    previewer.running = false
    // Fullscreen, as at login: a theme may size itself to the screen rather
    // than to its window (SphinxOS does), and a smaller window would crop it.
    ruler.command = ["hyprctl", "eval", `hl.window_rule({ name = "olshell-sddm-preview", match = { class = "^sddm-greeter(-qt6)?$" }, fullscreen = true })\n${root.enterSubmap}`]
    ruler.running = true
  }

  // Runs the greeter once both are done (see startGreeter()).
  function launch() {
    if (!root.switching || !root.ruleSet || previewer.running || !LoginScreenPreviewState.visible) return
    previewer.command = ["python3", "-I", Paths.sddmThemeScript, "preview", LoginScreenPreviewState.theme]
    previewer.running = true
  }

  function stopGreeter() {
    root.switching = false
    previewer.running = false
    root.previewWindow = null
    submapLeaver.running = true
  }

  // The submap the preview runs in: Hyprland only uses the binds of the
  // current submap, and this one has two, so every other keybinding (those
  // dragging and resizing a window included) does nothing meanwhile. Super+Q
  // closes the preview's window (the active one, see keepActive()), and
  // Escape leaves the submap (handled by Hyprland itself, so the keybindings
  // come back even without the shell), which closes the preview (see the
  // submap event below). It is defined anew each time, a config reload
  // having dropped it.
  readonly property string submap: "olshell-preview"
  readonly property string enterSubmap: `hl.define_submap("${root.submap}", function()
      hl.bind("SUPER + Q", hl.dsp.window.close())
      hl.bind("ESCAPE", hl.dsp.submap("reset"))
    end)
    hl.dispatch(hl.dsp.submap("${root.submap}"))`
  // Leaves it, unless another submap has been entered since.
  readonly property string leaveSubmap: `if hl.get_current_submap() == "${root.submap}" then hl.dispatch(hl.dsp.submap("reset")) end`
  // Whether Hyprland is in it (from its submap events).
  property bool inSubmap: false

  Process {
    id: submapLeaver
    command: ["hyprctl", "eval", root.leaveSubmap]
  }

  // Leaving the submap (Escape, a config reload) closes the preview.
  Connections {
    target: Hyprland

    function onRawEvent(event) {
      if (event.name !== "submap") return
      const inside = event.data === root.submap
      if (root.inSubmap && !inside && LoginScreenPreviewState.visible) LoginScreenPreviewState.close()
      root.inSubmap = inside
    }
  }

  // Sets the preview's window rule (it only applies to windows opened after it).
  Process {
    id: ruler
    onExited: {
      root.ruleSet = true
      root.launch()
    }
  }

  // The greeter (the script runs it in its own place, so its process is the
  // window's). Its window closed otherwise (a keybinding) closes the panel.
  Process {
    id: previewer
    onRunningChanged: {
      if (running) {
        root.switching = false
        return
      }
      root.previewWindow = null
      if (root.switching) root.launch()
      else LoginScreenPreviewState.close()
    }
  }

  // Where the preview's window is, read while it's open, for the backdrop's
  // hole, and to keep it the active window.
  Timer {
    interval: 200
    repeat: true
    triggeredOnStart: true
    running: previewer.running
    onTriggered: if (!windowReader.running) windowReader.running = true
  }

  Process {
    id: windowReader
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (!previewer.running) return
        try {
          const found = JSON.parse(this.text).find(client => client.pid === previewer.processId) ?? null
          if (found !== null) {
            root.keepActive(found)
          }
          // (Only a change is set, so the backdrop isn't laid out again each time.)
          if (JSON.stringify(found && [found.at, found.size, found.monitor, found.workspace?.id]) !== JSON.stringify(root.previewWindow && [root.previewWindow.at, root.previewWindow.size, root.previewWindow.monitor, root.previewWindow.workspace?.id]))
            root.previewWindow = found
        } catch (error) {}
      }
    }
  }

  // Makes theme `id` the login screen's, once the password is given.
  // (A user theme is copied into SDDM's theme folder first.)
  function apply(id) {
    if (!root.canApply(id) || root.applying) return
    const theme = root.themeOf(id)
    applier.command = ["pkexec", "/usr/bin/python3", "-I", Paths.sddmThemeScript, "apply", id]
      .concat(theme.user ? [theme.dir, Quickshell.env("USER")] : [])
    applier.running = true
  }

  // Checks every theme, once listed (see `checks`).
  Process {
    id: checker
    command: ["python3", "-I", Paths.sddmThemeScript, "check"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.checks = JSON.parse(this.text)
        } catch (error) {
          console.warn("LoginScreen: cannot check the SDDM themes:", error)
        }
      }
    }
  }

  Process {
    id: lister
    command: ["python3", "-I", Paths.sddmThemeScript, "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const listing = JSON.parse(this.text)
          root.themes = listing.themes
          root.current = listing.current
          root.listed = true
          if (!checker.running) checker.running = true
        } catch (error) {
          console.warn("LoginScreen: cannot read the SDDM themes:", error)
        }
      }
    }
  }

  // (A cancelled password leaves the file as it was; reading it again shows
  // what is in effect either way.)
  Process {
    id: applier
    stderr: StdioCollector {
      onStreamFinished: if (this.text.trim() !== "") console.warn("LoginScreen:", this.text.trim())
    }
    onExited: root.refresh()
  }

  // (Leaving the preview's submap too, in case a shell stopped while it was
  // open: Hyprland would stay in it.)
  Component.onCompleted: {
    root.refresh()
    submapLeaver.running = true
  }

  IpcHandler {
    target: "loginScreen"

    // The installed themes, one "id<TAB>name<TAB>check" a line, the one in
    // use marked with "*"; the check is "ok" or its problem, with the count
    // of errors and warnings ("checking" until it is done).
    function list(): string {
      return root.themes.map(theme => {
        const check = root.checks[theme.id]
        const result = check === undefined ? "checking"
          : (check.problem ?? "ok") + " (" + check.errors.length + " errors, " + check.warnings.length + " warnings)"
        return (theme.id === root.current ? "* " : "  ") + theme.id + "\t" + theme.name + "\t" + result
      }).join("\n")
    }

    // The theme in use ("" for SDDM's built-in one).
    function current(): string {
      return root.current
    }

    // Opens theme `id` in the greeter's test mode, in a floating window.
    function preview(id: string): void {
      root.preview(id)
    }

    // Closes the preview.
    function closePreview(): void {
      root.closePreview()
    }

    // Makes theme `id` the login screen's (asks for the administrator password).
    function apply(id: string): void {
      root.apply(id)
    }

    // Removes user theme `id` (not the one in use): its installed copy
    // (asks for the administrator password), then its folder.
    function remove(id: string): void {
      root.remove(id)
    }
  }
}
