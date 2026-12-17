import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config

// A live preview of the workspace cube beside the settings panel while the
// cube's settings page shows (SettingsPanelState.shownPage), so each
// setting shows as it changes: the cube as the panel draws it pulled back,
// with its hints, turning slowly, or as dragged. On the side of the screen
// away from the settings panel, in the room beside it, with the screen's
// proportions. It takes no keyboard, and a click on it doesn't close the
// settings (see Panels.pickersOpen).
//
// Its window is built while the page shows, its faces emptied before it
// goes (see CubeScene: a window destroyed with them crashes Quickshell).
Scope {
  id: root

  // Whether the preview is wanted: the cube's page is on screen.
  readonly property bool wanted: SettingsPanelState.shownPage === "cubePanel"
  // Whether it shows: a moment after it is wanted, so its window comes after
  // the settings panel's (its full-screen backdrop catching the clicks
  // outside the panel is shown first): Hyprland stacks the windows of a
  // layer in the order they appear, and under the backdrop the preview
  // couldn't be dragged.
  property bool shown: false
  onWantedChanged: {
    if (root.wanted) settle.restart()
    else root.shown = false
  }

  Timer {
    id: settle
    interval: 300
    onTriggered: root.shown = root.wanted
  }

  // Keeps the window a moment after it no longer shows, its faces emptied
  // meanwhile.
  Linger {
    id: linger
    when: root.shown
  }

  LazyLoader {
    active: linger.active

    PanelWindow {
      id: window

      // The screen the settings panel is on.
      readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === SettingsPanelState.screenName) ?? null
      readonly property real screenWidth: window.targetScreen?.width ?? 1920
      readonly property real screenHeight: window.targetScreen?.height ?? 1080
      // Where the settings panel sits, and so the side the preview takes:
      // the right one, unless the panel is against the right.
      readonly property string placement: Settings.settingsPlacement ?? "center"
      readonly property bool onLeft: window.placement.endsWith("right")
      readonly property bool panelCentered: window.placement === "center" || window.placement.endsWith("-center")
      // The gap kept from the panel and the screen's edge: the shell's gap
      // between elements (Settings.panelGap).
      readonly property real gap: Math.max(0, Theme.panelGap)
      // Whether it touches the panel (no gap): its corners on that side are
      // square, its border overlaps the panel's (as a panel attached to the
      // bar overlaps the bar's, Theme.panelOffset), and with curved joins
      // fillets above and below the join grow it out of the panel's side.
      readonly property bool joined: Theme.panelGap <= 0
      // (Sized from the room rather than the preview, whose size depends on it.)
      readonly property real joinSize: Theme.curvedJoins && window.joined ? Theme.joinRadiusFor(window.room) : 0
      // The gap kept from the screen's edges, as windows keep it: the gap
      // around the windows (Settings.windowGapsOut).
      readonly property real edgeGap: Math.max(0, Settings.windowGapsOut)
      // The height windows have, between the bar's room (on a top or bottom
      // bar shown on this screen) and the gaps around them, which the
      // preview is centered in and kept within.
      readonly property bool barHere: !Theme.barVertical && Settings.barShownOn(SettingsPanelState.screenName)
      readonly property real areaTop: window.barHere && Theme.barPosition === "top" ? Theme.barZone() : 0
      readonly property real areaHeight: window.screenHeight - (window.barHere ? Theme.barZone() : 0)
      // What the frame adds around the cube: its title, margins and the
      // join's fillets.
      readonly property real chrome: title.height + 24 + 2 * window.joinSize
      // The settings panel's left and right edges on the screen: centered,
      // or against a side as far from it as ModalPanel places it (the bar's
      // margin, or past a side bar on that side).
      readonly property real panelLeft: window.panelCentered
        ? (window.screenWidth - SettingsPanelState.panelWidth) / 2
        : window.onLeft
          ? window.screenWidth - SettingsPanelState.panelWidth - (Theme.barPosition === "right" ? Theme.barZone() : Theme.barMarginRight)
          : (Theme.barPosition === "left" ? Theme.barZone() : Theme.barMarginLeft)
      readonly property real panelRight: window.panelLeft + SettingsPanelState.panelWidth
      // The room between the panel and the screen's edge on the preview's
      // side, and the preview's size in it.
      readonly property real room: window.onLeft ? window.panelLeft : window.screenWidth - window.panelRight
      // As wide as the room from the panel to the screen's edge allows, as
      // high as the windows' height does, with the screen's proportions.
      readonly property real previewWidth: Math.max(200, Math.min(window.room - window.gap - window.edgeGap,
        (window.areaHeight - 2 * window.edgeGap - window.chrome) * window.screenWidth / window.screenHeight))

      // Counted among the windows beside a panel (Panels.pickersOpen) while
      // it exists, so a click or drag on it doesn't close the settings panel
      // when that one is attached to the bar (its focus grab would).
      // And registered as one (BarSlots.besidePanel), so the bar's click
      // catcher, which closes the panel on a click outside it, leaves a hole
      // over it: its place on the screen (`gap` from the panel, centered in
      // the windows' height).
      readonly property real holeX: window.onLeft
        ? window.panelLeft - Theme.panelOffset() - window.implicitWidth
        : window.panelRight + Theme.panelOffset()
      readonly property real holeY: window.areaTop + (window.areaHeight - window.implicitHeight) / 2
      readonly property real holeWidth: window.implicitWidth
      readonly property real holeHeight: window.implicitHeight
      Component.onCompleted: {
        Panels.pickersOpen += 1
        BarSlots.registerBesidePanel(window)
      }
      Component.onDestruction: {
        Panels.pickersOpen = Math.max(0, Panels.pickersOpen - 1)
        BarSlots.unregisterBesidePanel(window)
      }

      screen: window.targetScreen
      color: "transparent"
      implicitWidth: window.previewWidth
      // (With room above and below for the join's fillets.)
      implicitHeight: window.previewWidth * window.screenHeight / window.screenWidth + window.chrome

      WlrLayershell.layer: WlrLayer.Overlay
      // The shell's default namespace, the panels' own: blurred like them.
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      // `gap` from the panel, centered in the windows' height (both placed
      // from the screen's top left corner).
      anchors.left: true
      anchors.top: true
      margins.left: window.holeX
      margins.top: window.holeY

      // How far the preview has turned, slowly on its own (not while dragged).
      property real angle: 0
      // With the free camera (the setting cube.freeCamera), as in the
      // panel: its height chosen by dragging up and down, in degrees, above
      // when positive (NaN until moved: the settings'), and its zoom; both
      // back to the settings' when the free camera is turned off.
      readonly property bool freeCamera: Settings.pluginValue("cube.freeCamera") === true
      property real pitch: NaN
      property real distanceScale: 1
      onFreeCameraChanged: {
        window.pitch = NaN
        window.distanceScale = 1
      }
      // How long it keeps moving once let go, in seconds (the setting
      // cube.inertia, as in the panel).
      readonly property real inertia: (Settings.pluginValue("cube.inertia") ?? 50) / 100 * 1.5

      // A turn every 30 seconds, but while dragged or gliding.
      FrameAnimation {
        running: root.shown && !drag.pressed && !glide.running
        onTriggered: window.angle += 12 * frameTime
      }

      // The free camera's inertia (see CubePanel's).
      FrameAnimation {
        id: glide
        property real angleSpeed: 0
        property real pitchSpeed: 0

        onTriggered: {
          const elapsed = glide.frameTime * 1000
          window.angle += glide.angleSpeed * elapsed
          if (!isNaN(window.pitch)) window.pitch = Math.max(-80, Math.min(80, window.pitch + glide.pitchSpeed * elapsed))
          const keep = Math.exp(-elapsed / (window.inertia * 1000))
          glide.angleSpeed *= keep
          glide.pitchSpeed *= keep
          if (Math.abs(glide.angleSpeed) < 0.001 && Math.abs(glide.pitchSpeed) < 0.001) glide.stop()
        }
      }

      // Framed like a panel (see ModalPanel's body).
      Rectangle {
        id: body
        x: 0
        y: window.joinSize
        width: parent.width
        height: parent.height - 2 * window.joinSize
        radius: Theme.radiusFor(Math.min(width, height))
        // Square on the side touching the panel.
        topLeftRadius: window.joined && !window.onLeft ? 0 : radius
        bottomLeftRadius: window.joined && !window.onLeft ? 0 : radius
        topRightRadius: window.joined && window.onLeft ? 0 : radius
        bottomRightRadius: window.joined && window.onLeft ? 0 : radius
        color: Theme.fade(Theme.pillColor, Theme.widgetOpacity)
        border.color: Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity)
        border.width: Theme.borderWidth

        // Curving out of the settings panel's side, above and below.
        BarFillets {
          color: body.color
          borderColor: body.border.color
          size: window.joinSize
          vertical: true
          barAtLeft: !window.onLeft
          active: window.joinSize > 0
        }

        ThemedText {
          id: title
          anchors.horizontalCenter: parent.horizontalCenter
          y: 8
          color: Theme.textColor
          text: I18n.tr("cube.preview")
        }

        Item {
          id: picture
          anchors.fill: parent
          anchors.topMargin: title.height + 16
          anchors.margins: 8
          // Its corners, all four, inside the frame's: as round as the
          // frame's less the margin between them (so they curve alike).
          readonly property real cornerRadius: Math.max(0, body.radius - 8)

          // Its rounded shape, which the cube is drawn through (a 3D view
          // can't be clipped round otherwise).
          Item {
            id: pictureMask
            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
              anchors.fill: parent
              radius: picture.cornerRadius
            }
          }

          CubeScene {
            id: scene
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect {
              maskEnabled: true
              maskSource: pictureMask
              // Smooth edges along the curves.
              maskThresholdMin: 0.5
              maskSpreadAtMin: 1
            }
            screenName: SettingsPanelState.screenName
            active: root.shown
            angle: window.angle
            zoom: 1
            tiltOverride: window.pitch
            distanceScale: window.distanceScale
          }

          // The texts under it, as small as the cube is.
          CubeHints {
            scene: scene
            factor: scene.width / window.screenWidth
          }

          // Dragging turns it; with the free camera, dragging up and down
          // moves the camera over and under it too, it keeps going once let
          // go, and the wheel zooms (as in the panel).
          MouseArea {
            id: drag
            anchors.fill: parent
            property real pressX: 0
            property real pressY: 0
            property real pressAngle: 0
            property real pressPitch: 0
            // The speed it moves at, smoothed, and when it last moved.
            property real angleSpeed: 0
            property real pitchSpeed: 0
            property real lastAngle: 0
            property real lastPitch: 0
            property real lastTime: 0

            onPressed: event => {
              glide.stop()
              drag.pressX = event.x
              drag.pressY = event.y
              drag.pressAngle = window.angle
              drag.pressPitch = isNaN(window.pitch) ? scene.tiltSign * scene.maxTilt : window.pitch
              drag.angleSpeed = 0
              drag.pitchSpeed = 0
              drag.lastAngle = window.angle
              drag.lastPitch = drag.pressPitch
              drag.lastTime = Date.now()
            }
            onPositionChanged: event => {
              window.angle = drag.pressAngle - (event.x - drag.pressX) / width * 180
              if (window.freeCamera) window.pitch = Math.max(-80, Math.min(80, drag.pressPitch + (event.y - drag.pressY) / height * 120))
              const now = Date.now()
              const elapsed = Math.max(1, now - drag.lastTime)
              const pitch = isNaN(window.pitch) ? drag.pressPitch : window.pitch
              drag.angleSpeed = 0.6 * drag.angleSpeed + 0.4 * (window.angle - drag.lastAngle) / elapsed
              drag.pitchSpeed = 0.6 * drag.pitchSpeed + 0.4 * (pitch - drag.lastPitch) / elapsed
              drag.lastAngle = window.angle
              drag.lastPitch = pitch
              drag.lastTime = now
            }
            onReleased: {
              if (window.freeCamera && window.inertia > 0 && Date.now() - drag.lastTime < 60) {
                glide.angleSpeed = drag.angleSpeed
                glide.pitchSpeed = drag.pitchSpeed
                glide.start()
              }
            }
            onWheel: event => {
              const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : -event.angleDelta.x
              if (window.freeCamera && delta !== 0)
                window.distanceScale = Math.max(0.4, Math.min(3, window.distanceScale * (delta > 0 ? 0.9 : 1 / 0.9)))
            }
          }
        }
      }
    }
  }
}
