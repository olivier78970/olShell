pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import qs.config

// The shell as the session's polkit authentication agent: when an
// application asks for administrator rights (pkexec, a settings or package
// manager window...), polkit sends the request here and
// modules/Polkit/PolkitDialog.qml asks for the password. Only one agent can
// be registered per session, so another one (polkit-gnome, say) must not be
// running; `registered` tells whether this one got in. The dialog takes the
// keyboard, which closed the panel it opened over (the settings, applying a
// login screen theme, say) for good: the open panel steps aside while it is
// up, and comes back as it was once the request is over (as for
// services/KeyringPrompt.qml's prompts).
Singleton {
  id: root

  // Whether polkit accepted the shell as the session's agent.
  readonly property bool registered: agent.isRegistered
  // The request being answered, or null: its message, icon, the identities
  // that can authenticate, the prompt and the result.
  readonly property var flow: agent.isActive ? agent.flow : null
  // Whether a password was sent and polkit has not answered yet.
  property bool checking: false
  // Why the last try failed, until the next one.
  property string error: ""

  // Sends what was typed in answer to the current prompt.
  function submit(response) {
    if (!root.flow || !root.flow.isResponseRequired) return
    root.checking = true
    root.error = ""
    root.flow.submit(response)
  }

  function cancel() {
    if (root.flow) root.flow.cancelAuthenticationRequest()
  }

  // Picks who authenticates, when several users (the administrators) can.
  function selectIdentity(identity) {
    if (root.flow) root.flow.selectedIdentity = identity
  }

  // The panel put aside for the dialog, to bring back after it (null for none).
  property var hidden: null

  onFlowChanged: {
    if (root.flow !== null) {
      if (root.hidden !== null) return
      root.hidden = Panels.all.find(state => state.visible) ?? null
      // Kept built while hidden, and back where it was (as for the color picker).
      if (root.hidden === SettingsPanelState) SettingsPanelState.resuming = true
      if (root.hidden !== null) root.hidden.visible = false
    } else if (root.hidden !== null) {
      const state = root.hidden
      root.hidden = null
      state.visible = true
    }
  }

  PolkitAgent {
    id: agent

    onAuthenticationRequestStarted: {
      root.checking = false
      root.error = ""
    }
  }

  Connections {
    target: root.flow

    // polkit asks again after a wrong password (or right away, for the
    // first prompt).
    function onIsResponseRequiredChanged() {
      if (root.flow.isResponseRequired) root.checking = false
    }

    function onAuthenticationFailed() {
      root.checking = false
      root.error = I18n.tr("polkit.wrong")
    }
  }
}
