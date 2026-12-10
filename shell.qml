// Apps' icons are looked up in the Adwaita icon theme (and the themes it
// inherits, AdwaitaLegacy then hicolor): an icon only a theme provides, such
// as nm-connection-editor's, isn't found in hicolor alone.
//@ pragma IconTheme Adwaita
import Quickshell
import qs.components
import qs.config
import qs.modules.AppSwitcher
import qs.modules.Bar
import qs.modules.ChatAi
import qs.modules.Clock
import qs.modules.Dock
import qs.modules.Emoji
import qs.modules.Launcher
import qs.modules.Lock
import qs.modules.Notifications
import qs.modules.Osd
import qs.modules.Polkit
import qs.modules.Power
import qs.modules.Settings
import qs.modules.Shortcuts
import qs.modules.Theme
import qs.modules.Wallpapers
import qs.modules.WindowTitles
import qs.services

// A widget that is disabled (see Settings.widgetEnabled) has its feature left
// out here (or its IPC handler turned off in its module or service), so none
// of it is loaded.
ShellRoot {
  // Singletons are created on first use; this one has to exist from the
  // start to answer its IPC calls and track the focused monitor.
  // Same for the lock-key watcher: it has to run before the first toggle.
  readonly property var lockKeys: LockKeys.ready
  // And the screenshot service, which answers the `screenshot` IPC calls.
  readonly property var screenshotMode: Screenshot.mode
  // And the notification server, which has to own its D-Bus name from the start.
  readonly property var notificationsDnd: Notifications.dnd
  // And the blur service, which has to apply Settings.blur's saved value
  // from the start (Hyprland forgets dynamic layer rules on its own restart).
  readonly property var blurActive: Blur.active
  // And the Bing wallpaper service, which downloads the picture of the day
  // once at startup when its setting is on.
  readonly property var bingWallpapers: BingWallpaper.enabled
  // And the Gmail service, which watches the inbox from the start (for its
  // notifications) and answers the `gmail` IPC calls.
  readonly property var gmailUnread: Gmail.unread
  // And the printers service, which watches the print queue and answers the
  // `printers` IPC calls.
  readonly property var printJobs: Printers.jobs
  // And the hyprwhspr service, which watches the dictation daemon and answers
  // the `hyprwhspr` IPC calls.
  readonly property var hyprwhsprState: Hyprwhspr.state
  // And the agents service, which answers the `agent` IPC calls.
  readonly property var agents: Agents.all
  // And the zoom service, which answers the `zoom` IPC calls.
  readonly property var zoomFactor: Zoom.factor
  // And the workspace rules, which answer the `workspaces` IPC calls.
  readonly property var workspaceRules: WorkspaceRules.configured
  // Puts the monitors where the settings say at startup.
  readonly property var monitorList: MonitorLayout.monitors
  // And the polkit agent, which has to register with polkit from the start.
  readonly property var polkitRegistered: Polkit.registered
  // And the service pointing Hyprland's QS_CONFIG_PATH at this shell.
  readonly property var configPath: ConfigPath.path
  // And the one syncing Hyprland's window look, which has to apply the
  // saved settings from the start.
  readonly property var hyprlandWindows: HyprlandWindows.active
  readonly property var hyprlandAnimations: HyprlandAnimations.active
  // And the one making way for the keyring's password prompt, which has to
  // be listening before the prompt opens.
  readonly property var keyringPrompt: KeyringPrompt.active
  // And the one giving GTK and Qt apps the shell's font, which has to apply
  // it from the start.
  readonly property var appFonts: AppFonts.wanted
  // And the profiles service, which answers the `profiles` IPC calls.
  readonly property var profileNames: Profiles.names
  // And the web apps service, which answers the `webApps` IPC calls.
  readonly property var webApps: WebApps.shown
  // And the default applications service, which applies them to the system
  // from the start and answers the `defaultApps` IPC calls.
  readonly property var defaultApps: DefaultApps.wanted
  // And the notification rules, which have to be read before the first
  // notification arrives (created by that notification, they were still empty
  // when it was matched, so its command didn't run).
  readonly property var notificationRules: NotificationActions.rules

  Bar {}
  // The dock, only built while it is on: one per monitor, or a single one
  // on the main or the focused monitor (Settings.dockMonitors).
  Variants {
    model: Quickshell.screens.filter(screen => Settings.dockScreenNames.includes(screen.name))

    Dock {}
  }
  LazyLoader {
    active: Settings.widgetEnabled("clock")

    ClockPanel {}
  }
  LazyLoader {
    active: Settings.widgetEnabled("volume")

    VolumeOsd {}
  }
  LazyLoader {
    active: Settings.widgetEnabled("zoom")

    ZoomOsd {}
  }
  LazyLoader {
    active: Settings.widgetEnabled("zoom")

    ZoomShield {}
  }
  LockKeysOsd {}
  // The windows' title tabs, only built while they are on.
  LazyLoader {
    active: Settings.windowTitleTabs

    WindowTitles {}
  }
  LazyLoader {
    active: MonitorLayout.identifying

    MonitorIdentify {}
  }
  LazyLoader {
    active: Settings.widgetEnabled("wallpaper")

    WallpaperPanel {}
  }
  ThemeModule {}
  LauncherModule {}
  SettingsModule {}
  ShortcutsModule {}
  ChatAiModule {}
  EmojiModule {}
  AppSwitcherModule {}
  LazyLoader {
    active: Settings.widgetEnabled("notifications")

    Variants {
      model: Quickshell.screens

      NotificationPopups {}
    }
  }
  LazyLoader {
    active: Settings.widgetEnabled("notifications")

    NotificationCenter {}
  }
  NotificationActionsModule {}
  PowerModule {}
  PolkitDialog {}
  LazyLoader {
    active: Settings.widgetEnabled("lock")

    LockScreen {}
  }
}
