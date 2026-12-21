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
import qs.modules.Frame
import qs.modules.Launcher
import qs.modules.Lock
import qs.modules.Notifications
import qs.modules.Osd
import qs.modules.Plugins
import qs.modules.Polkit
import qs.modules.LoginScreen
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
  // And the notification server, which has to own its D-Bus name from the start.
  readonly property var notificationsDnd: Notifications.dnd
  // And the blur service, which has to apply Settings.blur's saved value
  // from the start (Hyprland forgets dynamic layer rules on its own restart).
  readonly property var blurActive: Blur.active
  // And matugen's service, which sends Hyprland's border colors at startup
  // and again after each Hyprland config reload.
  readonly property var matugenWanted: Matugen.wanted
  // And the Bing wallpaper service, which downloads the picture of the day
  // once at startup when its setting is on.
  readonly property var bingWallpapers: BingWallpaper.enabled
  // And the agents service, which answers the `agent` IPC calls.
  readonly property var agents: Agents.all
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
  // And the login screen service, which answers the `loginScreen` IPC calls.
  readonly property var loginScreen: LoginScreen.current
  // And the notification rules, which have to be read before the first
  // notification arrives (created by that notification, they were still empty
  // when it was matched, so its command didn't run).
  readonly property var notificationRules: NotificationActions.rules

  // The plugins that are on (see config/Plugins.qml and docs/plugins.md).
  PluginHost {}
  Bar {}
  // The frame along the screens' edges, while Settings.frameSize is above 0.
  ScreenFrame {}
  // The dock, only built while it is on: one per monitor, or a single one
  // on the main or the focused monitor (Settings.dockMonitors).
  Variants {
    model: Settings.screens.filter(screen => Settings.dockScreenNames.includes(screen.name))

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
  // The login screen preview's backdrop and close button, only built while
  // its window is open.
  LazyLoader {
    active: LoginScreenPreviewState.visible && LoginScreen.previewWindow !== null

    LoginScreenPreviewPanel {}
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
  AppSwitcherModule {}
  LazyLoader {
    active: Settings.widgetEnabled("notifications")

    Variants {
      model: Settings.screens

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
