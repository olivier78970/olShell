import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// The login screen preview's panel side (config/LoginScreenPreviewState.qml):
// the greeter's window (services/LoginScreen.qml) is an application's, so
// the shell lays a transparent backdrop of its own over the screen it is on.
// The backdrop takes the keyboard, so Escape closes the preview (the greeter
// gets no keys: logging in does nothing there anyway), and a click on it,
// outside the window, closes it too (the window is fullscreen, so there is
// no outside but on a monitor of another size). The window's place is a hole
// in the backdrop's input region, so it still takes the pointer. Hyprland
// only applies an input region when the surface is mapped, so the backdrop
// is hidden and shown again when the window's place changes (see Bar.qml's
// clickCatcher).
Variants {
  model: Settings.screens

  PanelWindow {
    id: overlay

    required property var modelData
    // This screen's Hyprland monitor, for its place on the desktop and its
    // active workspace.
    readonly property var monitor: Hyprland.monitorFor(overlay.modelData)
    readonly property var target: LoginScreen.previewWindow
    readonly property bool shown: overlay.target !== null && overlay.monitor !== null
      && overlay.target.monitor === overlay.monitor.id
      && overlay.target.workspace?.id === overlay.monitor.activeWorkspace?.id
    // The window's place on this screen.
    readonly property rect windowRect: overlay.shown
      ? Qt.rect(overlay.target.at[0] - (overlay.monitor.x ?? 0), overlay.target.at[1] - (overlay.monitor.y ?? 0), overlay.target.size[0], overlay.target.size[1])
      : Qt.rect(0, 0, 0, 0)
    // Set for a moment while the surface is mapped again (see above).
    property bool remapping: false

    onWindowRectChanged: {
      if (!overlay.shown || overlay.remapping) return
      overlay.remapping = true
      remapTimer.restart()
    }

    Timer {
      id: remapTimer
      interval: 1
      onTriggered: overlay.remapping = false
    }

    // (The keys go to the backdrop each time it is mapped.)
    onVisibleChanged: if (overlay.visible) backdrop.forceActiveFocus()

    screen: overlay.modelData
    visible: overlay.shown && !overlay.remapping
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "olshell-login-preview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    // The whole screen but the window.
    mask: Region {
      item: backdrop

      Region {
        intersection: Intersection.Subtract
        item: hole
      }
    }

    // A click outside the window, and Escape, close the preview.
    MouseArea {
      id: backdrop
      anchors.fill: parent
      focus: true
      onPressed: LoginScreen.closePreview()
      Keys.onEscapePressed: LoginScreen.closePreview()
    }

    Item {
      id: hole
      x: overlay.windowRect.x
      y: overlay.windowRect.y
      width: overlay.windowRect.width
      height: overlay.windowRect.height
    }
  }
}
