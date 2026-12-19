import QtQuick
import QtQuick.Effects
import QtQuick3D
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.Frame
import qs.services

// One face of the workspace cube: a flat square (scaled to the monitor's
// proportions by CubeScene) showing a workspace as it looks, its wallpaper
// with its windows' pictures where they are on its monitor, the last
// focused on top. A face turned away from the camera is darkened by `shade`,
// so the cube reads as a solid (the face in front's accent frame is
// CubeScene's, around it).
Model {
  id: root

  // Its place around the cube, which CubePanel's clicks read back from a pick
  // (CubeScene.faceAt).
  property int faceIndex: 0
  // The workspace it shows.
  property int workspaceId: 1
  // How dark it is, from 0 (facing the camera) to 1 (side on).
  property real shade: 0
  // How far it fades into the background with depth, 0 to 1, at five points
  // from its left edge to its right.
  property var fades: [0, 0, 0, 0, 0]
  // The CubeScene, for its sizes, monitor and zoom.
  property var scene

  // The workspace, while Hyprland has it (an empty one it doesn't).
  readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === root.workspaceId) ?? null
  // The monitor its windows' positions are relative to.
  readonly property var monitor: root.workspace?.monitor ?? root.scene.monitor
  readonly property var size: root.scene.logicalSize(root.monitor)
  // Its windows, the last focused at the end (drawn on top); a window hidden
  // in a group isn't drawn.
  readonly property var windows: Hyprland.toplevels.values
    .filter(t => t.workspace?.id === root.workspaceId && t.lastIpcObject?.at && !t.lastIpcObject.hidden)
    .sort((a, b) => (b.lastIpcObject.focusHistoryID ?? 0) - (a.lastIpcObject.focusHistoryID ?? 0))

  // Whether it shows all it has to: its wallpaper loaded and every window's
  // picture come (read when needed, not bound: a Repeater's items aren't).
  function isReady() {
    if (wallpaper.status === Image.Loading) return false
    if (windowItems.count !== root.windows.length) return false
    for (let i = 0; i < windowItems.count; i++) {
      if (!windowItems.itemAt(i)?.hasContent) return false
    }
    return true
  }

  source: "#Rectangle"
  pickable: true

  materials: PrincipledMaterial {
    lighting: PrincipledMaterial.NoLighting
    opacity: root.scene.faceOpacity
    // Opaque at full opacity (the setting at 100 %), whatever its picture's
    // alpha: a picture of 2D items has an alpha channel, which made the face
    // a see-through object, blended with what is behind it (see CubeScene's
    // oitMethod) even at 100 %.
    alphaMode: root.scene.facesOpaque ? PrincipledMaterial.Opaque : PrincipledMaterial.Blend
    // Drawn from behind too while the cube is open (spaced faces, or no top
    // and bottom), so the far ones show through (their pictures mirrored,
    // as through glass).
    cullMode: root.scene.closed ? Material.BackFaceCulling : Material.NoCulling
    baseColorMap: Texture {
      // The workspace's picture, drawn at the scene's texture resolution.
      sourceItem: Item {
        id: picture
        width: root.scene.textureWidth
        height: Math.round(root.scene.textureWidth * root.size.height / Math.max(1, root.size.width))
        // From the monitor's logical pixels to this picture's.
        readonly property real ratio: picture.width / Math.max(1, root.size.width)

        Rectangle {
          anchors.fill: parent
          color: Theme.backgroundColor
        }

        Image {
          id: wallpaper
          anchors.fill: parent
          readonly property string path: BingWallpaper.resolve(ThemeState.wallpaperOf(root.monitor?.name ?? ""))
          source: path !== "" ? "file://" + path : ""
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          sourceSize.width: picture.width
        }

        Repeater {
          id: windowItems
          model: root.windows

          // A window, as large as Hyprland has it, its picture filling it,
          // its corners rounded as Hyprland rounds them (not when it fills
          // the screen), which its own picture isn't.
          RoundedClip {
            required property var modelData
            radius: (modelData.lastIpcObject?.fullscreen ?? 0) > 0 ? 0 : HyprlandWindows.rounding * picture.ratio
            readonly property var ipc: modelData.lastIpcObject
            readonly property bool hasContent: capture.hasContent
            x: (ipc.at[0] - (root.monitor?.x ?? 0)) * picture.ratio
            y: (ipc.at[1] - (root.monitor?.y ?? 0)) * picture.ratio
            width: ipc.size[0] * picture.ratio
            height: ipc.size[1] * picture.ratio

            // Until its picture comes, a plain card.
            Rectangle {
              anchors.fill: parent
              visible: !capture.hasContent
              radius: 8
              color: Theme.pillColor
              border.color: Theme.outlineColor
              border.width: 2
            }

            ScreencopyView {
              id: capture
              anchors.fill: parent
              captureSource: modelData.wayland
              live: Settings.pluginValue("cube.live") === true
            }
          }
        }

        // The screen frame, while it's on (see modules/Frame/FrameShape.qml):
        // the cube covers the screen, frame and all, and the face in front
        // stands for it while it fills the screen. Drawn at the monitor's
        // logical size, scaled to the picture.
        FrameShape {
          visible: Theme.frameSize > 0
          hasBar: root.scene.withBar
          width: root.size.width
          height: root.size.height
          transformOrigin: Item.TopLeft
          scale: picture.ratio
        }

        // The monitor's bar, as it was when the cube showed, cut to its
        // rounded shape (see CubeScene.barShape): squared, as Bar.qml draws
        // it, on its side against the screen frame where that touches it,
        // so the frame's curves (drawn just before it) flow into it.
        RoundedClip {
          id: barClip
          visible: root.scene.withBar
          x: root.scene.barShape.x * picture.ratio
          y: root.scene.barShape.y * picture.ratio
          width: root.scene.barShape.width * picture.ratio
          height: root.scene.barShape.height * picture.ratio
          radius: root.scene.barRadius * picture.ratio

          // The radius of its `corner`, 0 where it's squared off.
          function cornerRadius(corner) {
            return root.scene.barFull && Theme.flatBarCorner(corner, Theme.frameTouchesBar, Theme.frameTouchesBar) ? 0 : barClip.radius
          }
          topLeftRadius: barClip.cornerRadius("topLeft")
          topRightRadius: barClip.cornerRadius("topRight")
          bottomLeftRadius: barClip.cornerRadius("bottomLeft")
          bottomRightRadius: barClip.cornerRadius("bottomRight")

          ShaderEffectSource {
            anchors.fill: parent
            sourceItem: root.scene.barShot
            sourceRect: root.scene.barShape
            hideSource: true
          }
        }

        // The panels, menus and pop-ups open on the monitor as the cube
        // showed (CubeScene.panelAreas), each cut to its own shape from the
        // same picture as the bar: they stay open under the cube, on
        // whichever workspace it goes to.
        Repeater {
          model: root.scene.panelAreas

          RoundedClip {
            required property var modelData
            x: modelData.x * picture.ratio
            y: modelData.y * picture.ratio
            width: modelData.width * picture.ratio
            height: modelData.height * picture.ratio
            topLeftRadius: modelData.radii[0] * picture.ratio
            topRightRadius: modelData.radii[1] * picture.ratio
            bottomLeftRadius: modelData.radii[2] * picture.ratio
            bottomRightRadius: modelData.radii[3] * picture.ratio

            ShaderEffectSource {
              anchors.fill: parent
              sourceItem: root.scene.barShot
              sourceRect: Qt.rect(modelData.x, modelData.y, modelData.width, modelData.height)
              hideSource: true
            }
          }
        }

        // The face's number, in a corner, out of the bar's way.
        Rectangle {
          // Not while the face fills the screen, nor in the switching
          // animation (it would come and go).
          opacity: root.scene.decorated ? root.scene.zoom : 0
          x: 24 + (root.scene.withBar && Theme.barPosition === "left" ? root.scene.barRect.width * picture.ratio : 0)
          y: 24 + (root.scene.withBar && Theme.barPosition === "top" ? root.scene.barRect.height * picture.ratio : 0)
          width: label.implicitWidth + 36
          height: label.implicitHeight + 16
          radius: height / 2
          color: Theme.fade(Theme.pillColor, 0.85)

          ThemedText {
            id: label
            anchors.centerIn: parent
            sizeScale: 3
            font.bold: true
            color: Theme.textColor
            text: root.workspaceId
          }
        }

        // Darkens a face turned away from the camera.
        Rectangle {
          anchors.fill: parent
          color: "black"
          opacity: 0.75 * root.shade
        }

        // Faded by depth, from one edge to the other.
        Rectangle {
          anchors.fill: parent
          visible: root.fades.some(fade => fade > 0)
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(root.scene.fadeColor.r, root.scene.fadeColor.g, root.scene.fadeColor.b, root.fades[0]) }
            GradientStop { position: 0.25; color: Qt.rgba(root.scene.fadeColor.r, root.scene.fadeColor.g, root.scene.fadeColor.b, root.fades[1]) }
            GradientStop { position: 0.5; color: Qt.rgba(root.scene.fadeColor.r, root.scene.fadeColor.g, root.scene.fadeColor.b, root.fades[2]) }
            GradientStop { position: 0.75; color: Qt.rgba(root.scene.fadeColor.r, root.scene.fadeColor.g, root.scene.fadeColor.b, root.fades[3]) }
            GradientStop { position: 1; color: Qt.rgba(root.scene.fadeColor.r, root.scene.fadeColor.g, root.scene.fadeColor.b, root.fades[4]) }
          }
        }
      }
    }
  }
}
