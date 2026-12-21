pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// Shared state for the power confirmation dialog. PowerPanel sets
// `pendingAction` when an action is picked; PowerConfirmDialog reads
// it to decide what to show and calls confirm()/cancel().
Singleton {
  id: root

  // "" | "logout" | "restart" | "firmware" | "shutdown"
  property string pendingAction: ""

  // Whether the confirmation dialog is up, so Panels can close it before it
  // opens another panel (setting it false cancels the request).
  property bool visible: false
  onPendingActionChanged: root.visible = root.pendingAction !== ""
  onVisibleChanged: if (!root.visible) root.cancel()

  // The action waiting for the power panel to finish animating away.
  property string requested: ""

  // Asks to confirm `action`, once the power panel (closed just before) has
  // animated away, so the two never show together. With
  // Settings.powerConfirm off, the action runs at once instead.
  function request(action) {
    if (!Settings.powerConfirm) {
      root.pendingAction = action
      root.confirm()
      return
    }
    root.requested = action
    requestTimer.restart()
  }

  function cancel() {
    requestTimer.stop()
    root.pendingAction = ""
  }

  function confirm() {
    const action = root.pendingAction
    root.pendingAction = ""
    if (action === "logout") {
      root.logout()
    } else if (action === "restart") {
      restartProcess.running = true
    } else if (action === "firmware") {
      firmwareProcess.running = true
    } else if (action === "shutdown") {
      shutdownProcess.running = true
    }
  }

  // Logs out, the monitors in HDR switched to plain sRGB first: Hyprland
  // leaves a monitor's HDR signaling set when it exits, and the login screen
  // that follows (SDDM's, on X11) then shows in HDR, its colors far too
  // bright. Only for the rest of the session: the saved setting is kept, and
  // the next session starts in HDR again. Hyprland exits a second after, the
  // monitors having changed mode by then, and in any case within 3 seconds.
  function logout() {
    if (logoutReader.running || exitTimer.running) return
    fallbackTimer.restart()
    logoutReader.running = true
  }

  // The monitors, to find those in HDR (or in its wide gamut, which also
  // signals BT.2020).
  Process {
    id: logoutReader
    command: ["hyprctl", "monitors", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        let names = []
        try {
          names = JSON.parse(this.text)
            .filter(monitor => ["hdr", "hdredid", "wide"].includes(monitor.colorManagementPreset))
            .map(monitor => monitor.name)
        } catch (error) {}
        if (names.length === 0) {
          root.exitNow()
          return
        }
        sdrSetter.command = ["hyprctl", "eval", names.map(name => `hl.monitor({ output = ${JSON.stringify(name)}, cm = "srgb" })`).join("; ")]
        sdrSetter.running = true
      }
    }
  }

  Process {
    id: sdrSetter
    onExited: exitTimer.restart()
  }

  // The monitors' mode change, before Hyprland exits.
  Timer {
    id: exitTimer
    interval: 1000
    onTriggered: root.exitNow()
  }

  // In case a step above fails or hangs: the logout still happens.
  Timer {
    id: fallbackTimer
    interval: 3000
    onTriggered: root.exitNow()
  }

  function exitNow() {
    exitTimer.stop()
    fallbackTimer.stop()
    Hyprland.dispatch("hl.dsp.exit()")
  }

  // Suspends at once (it needs no confirmation).
  function suspend() {
    suspendProcess.running = true
  }

  Timer {
    id: requestTimer
    interval: Theme.animationDuration
    onTriggered: root.pendingAction = root.requested
  }

  Process {
    id: restartProcess
    command: ["systemctl", "reboot"]
  }

  Process {
    id: shutdownProcess
    command: ["systemctl", "poweroff"]
  }

  // Restarts into the firmware's (UEFI's) setup screen.
  Process {
    id: firmwareProcess
    command: ["systemctl", "reboot", "--firmware-setup"]
  }

  Process {
    id: suspendProcess
    command: ["systemctl", "suspend"]
  }
}
