pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.modules.Bar.Widgets

// The widgets the bar can hold, by id (the ids are Settings.widgetIds; where
// each one goes is Settings.layout). WidgetSlot loads a widget from here.
// The plugins that are on add their own (Plugins.widgetComponents).
Singleton {
  id: root

  readonly property var components: Object.assign({}, root.builtIn, Plugins.widgetComponents)
  readonly property var builtIn: ({
    launcher: launcher,
    settings: settings,
    workspaces: workspaces,
    activeWindow: activeWindow,
    clock: clock,
    wallpaper: wallpaper,
    theme: theme,
    shortcuts: shortcuts,
    tray: tray,
    cpu: cpu,
    ram: ram,
    disk: disk,
    network: network,
    connection: connection,
    bluetooth: bluetooth,
    volume: volume,
    notifications: notifications,
    lock: lock,
    power: power,
    chatAi: chatAi,
    webApps: webApps,
    agent: agent,
  })

  Component { id: launcher; LauncherTrigger {} }
  Component { id: settings; SettingsTrigger {} }
  Component { id: workspaces; Workspaces {} }
  Component { id: activeWindow; ActiveWindow {} }
  Component { id: clock; Clock {} }
  Component { id: wallpaper; WallpaperTrigger {} }
  Component { id: theme; ThemeTrigger {} }
  Component { id: shortcuts; ShortcutsTrigger {} }
  Component { id: tray; Tray {} }
  Component { id: cpu; CpuUsage {} }
  Component { id: ram; RamUsage {} }
  Component { id: disk; DiskUsage {} }
  Component { id: network; NetworkSpeed {} }
  Component { id: connection; ConnectionButton {} }
  Component { id: bluetooth; BluetoothButton {} }
  Component { id: volume; Volume {} }
  Component { id: notifications; NotificationBell {} }
  Component { id: lock; LockButton {} }
  Component { id: power; PowerTrigger {} }
  Component { id: chatAi; ChatAiTrigger {} }
  Component { id: webApps; WebAppsButton {} }
  Component { id: agent; AgentButton {} }
}
