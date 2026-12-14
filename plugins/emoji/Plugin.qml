import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// The emoji plugin: a bar button opening a panel of every emoji, searchable
// in every language, copying the one picked. The panel (EmojiPanel.qml) is
// built only while it is open and freed once it closes, so a panel that
// isn't showing takes no memory. Its `emoji` IPC target lives here, so it
// answers while the panel isn't built.
PluginBase {
  widgets: ({ emoji: button })
  panels: [EmojiState]
  widgetPanels: ({ emoji: EmojiState })

  Component {
    id: button

    EmojiButton {}
  }

  IpcHandler {
    target: "emoji"
    enabled: Settings.widgetEnabled("emoji")

    // Opens or closes the panel.
    function toggle(): void {
      EmojiState.toggle()
    }

    // Copies `emoji` to the clipboard, as picking it in the panel does
    // (it goes first in the recent ones).
    function copy(emoji: string): void {
      EmojiState.copy(emoji)
    }

    // The emoji copied lately, the newest first, as a JSON list.
    function recent(): string {
      return JSON.stringify(EmojiState.recent)
    }
  }

  // Keeps the panel a moment after it closes, so it can animate away.
  Linger {
    id: linger
    when: EmojiState.visible
  }

  LazyLoader {
    active: linger.active && Settings.widgetEnabled("emoji")

    EmojiPanel {}
  }
}
