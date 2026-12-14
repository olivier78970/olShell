import QtQuick
import Quickshell
import qs.components
import qs.config

// The Gmail plugin: a bar widget with the unread count of a Gmail inbox,
// watched over IMAP (Gmail.qml, gmail.py), each new mail notified. The
// watching starts with the plugin, so the mails are notified whether the
// widget is on the bar or not; Gmail.qml also answers the `gmail` IPC calls.
PluginBase {
  // Creates the watcher as soon as the plugin is on.
  readonly property var unread: Gmail.unread

  widgets: ({ gmail: button })

  // The Gmail widget page's row typing in the app password, which goes to
  // the keyring (see Gmail.setPassword), never to the settings; it says
  // whether one is saved, or what went wrong with it. An empty field keeps
  // the saved password (the `gmail forgetPassword` call takes it out).
  settingsRows: [{
    key: "gmail.password",
    // Right under the address.
    after: "gmail.address",
    category: "gmailWidget",
    kind: "path",
    secret: true,
    label: I18n.tr("settings.gmailPassword"),
    placeholder: Gmail.passwordError !== "" ? I18n.tr("settings.gmailPassword.failed", Gmail.passwordError)
      : Gmail.error === "login" || Gmail.error === "appPassword" ? I18n.tr("gmail.error." + Gmail.error)
      : Gmail.hasPassword ? I18n.tr("settings.gmailPassword.saved")
      : I18n.tr("settings.gmailPassword.hint"),
    submit: text => {
      if (text.trim() !== "") Gmail.setPassword(text)
    },
    enabled: () => Gmail.address !== "",
    disabledReason: I18n.tr("settings.gmailPassword.disabled")
  }]

  Component {
    id: button

    GmailButton {}
  }
}
