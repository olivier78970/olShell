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
      // Whether the screen frame is on (see modules/Frame/ScreenFrame.qml):
      // the preview then keeps to the area inside it, as the panels do (see
      // Theme.frameInset).
      readonly property bool onFrame: Theme.frameSize > 0
      readonly property bool hasBar: Settings.barShownOn(SettingsPanelState.screenName)
      // The gap kept from the screen's edge on the preview's side: as far
      // from the screen frame as a panel stands, or without it as windows
      // keep from the edges (Settings.windowGapsOut).
      readonly property real edgeGap: window.onFrame ? Theme.frameInset(window.onLeft ? "left" : "right", window.hasBar)
        : Math.max(0, Settings.windowGapsOut)
      // The height it's centered in and kept within: inside the screen
      // frame, or the windows' height, between the bar's room (on a top or
      // bottom bar shown on this screen) and the gaps around them.
      readonly property bool barHere: !Theme.barVertical && window.hasBar
      readonly property real areaTop: window.onFrame ? Theme.frameInset("top", window.hasBar)
        : window.barHere && Theme.barPosition === "top" ? Theme.barZone() : 0
      readonly property real areaHeight: window.onFrame ? window.screenHeight - window.areaTop - Theme.frameInset("bottom", window.hasBar)
        : window.screenHeight - (window.barHere ? Theme.barZone() : 0)
      // The gap kept above and below it, within that height: none inside the
      // frame, which already stands off the edges.
      readonly property real heightGap: window.onFrame ? 0 : window.edgeGap
      // The screen's side the preview is on, away from the panel.
      readonly property string farSide: window.onLeft ? "left" : "right"
      // The widest the room beside the panel allows it, and whether, the
      // height inside the screen frame being what holds it back, it takes all
      // of it, touching the frame above and below (with no gap, see
      // `joined`). Its fillets out of the panel's side then have nowhere to
      // go: no room is kept for them above and below.
      readonly property real fitWidth: window.room - window.gap - window.edgeGap
      readonly property bool fullHeight: window.onFrame && window.joined
        && (window.areaHeight - title.height - 24) * window.screenWidth / window.screenHeight <= window.fitWidth
      // Whether it touches the frame on its far side, its width being what
      // the room allows.
      readonly property bool touchesFarSide: window.onFrame && window.joined && window.previewWidth >= window.fitWidth - 0.5
      // The screen frame's edges it touches: it joins them as a panel does
      // (see ModalPanel's touchedEdges), squared on that side, and curving
      // out of the frame with curved joins, but toward the panel or another
      // edge it touches.
      readonly property var touchedEdges: (window.fullHeight ? ["top", "bottom"] : []).concat(window.touchesFarSide ? [window.farSide] : [])
      // The frame's inner corners it stands in, which the frame squares off
      // too (read by the bar's window, which draws the frame, through
      // BarSlots.besidePanel).
      readonly property var cornersInFrame: window.touchesFarSide && window.fullHeight
        ? ["top" + (window.onLeft ? "Left" : "Right"), "bottom" + (window.onLeft ? "Left" : "Right")] : []
      // The room kept around the body for the fillets: above and below it
      // (out of the panel's side, or out of the frame's far side), and on
      // its far side (out of the frame above and below) when it touches the
      // frame there but not on its far side.
      readonly property real padY: window.fullHeight ? 0 : window.joinSize
      readonly property real padFar: window.fullHeight && !window.touchesFarSide ? window.joinSize : 0
      // What the frame adds around the cube: its title, margins and the
      // room for the fillets.
      readonly property real chrome: title.height + 24 + 2 * window.padY
      // The settings panel's left and right edges on the screen, where it
      // says it stands (see ModalPanel's panelX).
      readonly property real panelLeft: SettingsPanelState.panelX
      readonly property real panelRight: window.panelLeft + SettingsPanelState.panelWidth
      // The room between the panel and the screen's edge on the preview's
      // side, and the preview's size in it.
      readonly property real room: window.onLeft ? window.panelLeft : window.screenWidth - window.panelRight
      // As wide as the room from the panel to the screen's edge (or the
      // frame) allows, as high as the height above does, with the screen's
      // proportions.
      readonly property real previewWidth: Math.max(200, Math.min(window.fitWidth,
        (window.areaHeight - 2 * window.heightGap - window.chrome) * window.screenWidth / window.screenHeight))

      // While the settings panel is drawn in the bar's window, the slot there
      // its content is drawn in too (see Bar.qml's besideSlot), so the
      // panel, the preview and the screen frame are blurred together, once:
      // as a window of its own, its blur took in the panel's and the frame's
      // color along their seams, and showed them as lines. This window then
      // doesn't show.
      readonly property Item hostSlot: SettingsPanelState.inBar ? BarSlots.besideSlotFor(window.targetScreen) : null
      visible: window.hostSlot === null

      // Counted among the windows beside a panel (Panels.pickersOpen) while
      // it shows as a window of its own, so a click or drag on it doesn't
      // close the settings panel when that one is attached to the bar (its
      // focus grab would; in the bar's window, it's in the grab).
      // And registered as one (BarSlots.besidePanel), so the bar's click
      // catcher, which closes the panel on a click outside it, leaves a hole
      // over it: its place on the screen (`gap` from the panel, centered in
      // the windows' height).
      // (The window reaches past the body by padFar, on its far side.)
      readonly property real holeX: window.onLeft
        ? window.panelLeft - Theme.panelOffset() - window.implicitWidth
        : window.panelRight + Theme.panelOffset()
      readonly property real holeY: window.areaTop + (window.areaHeight - window.implicitHeight) / 2
      readonly property real holeWidth: window.implicitWidth
      readonly property real holeHeight: window.implicitHeight
      readonly property bool countsAsPicker: window.hostSlot === null
      property bool counted: false

      // Adds it to Panels.pickersOpen, or takes it out, as countsAsPicker says.
      function updatePickerCount() {
        const wanted = window.countsAsPicker && !window.destroying
        if (wanted === window.counted) return
        Panels.pickersOpen = Math.max(0, Panels.pickersOpen + (wanted ? 1 : -1))
        window.counted = wanted
      }

      property bool destroying: false
      onCountsAsPickerChanged: window.updatePickerCount()
      Component.onCompleted: {
        window.updatePickerCount()
        BarSlots.registerBesidePanel(window)
      }
      Component.onDestruction: {
        window.destroying = true
        window.updatePickerCount()
        BarSlots.unregisterBesidePanel(window)
      }

      screen: window.targetScreen
      color: "transparent"
      implicitWidth: window.previewWidth + window.padFar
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
        // In the bar's slot, where it stands on the screen (the slot is at
        // the screen's top left corner); in this window otherwise. On whole
        // pixels: at a fraction its sides and the curved joins beside them
        // are drawn half transparent along their seam, which shows as a line.
        parent: window.hostSlot ?? window.contentItem
        x: Math.round((window.hostSlot ? window.holeX : 0) + (window.onLeft ? window.padFar : 0))
        y: Math.round((window.hostSlot ? window.holeY : 0) + window.padY)
        width: window.previewWidth
        height: window.implicitHeight - 2 * window.padY
        radius: Theme.radiusFor(Math.min(width, height))
        // Square on the side touching the panel, and on those touching the
        // screen frame.
        function squared(corner) {
          return (window.joined && Theme.cornerOn(corner, window.onLeft ? "right" : "left"))
            || window.touchedEdges.some(edge => Theme.cornerOn(corner, edge))
        }
        topLeftRadius: body.squared("topLeft") ? 0 : radius
        bottomLeftRadius: body.squared("bottomLeft") ? 0 : radius
        topRightRadius: body.squared("topRight") ? 0 : radius
        bottomRightRadius: body.squared("bottomRight") ? 0 : radius
        color: Theme.fade(Theme.pillColor, Theme.widgetOpacity)
        border.color: Theme.fade(Theme.outlineColor, Theme.borderOpaque ? 1 : Theme.widgetOpacity)
        border.width: Theme.borderWidth

        // Curving out of the settings panel's side, above and below (not
        // toward the frame it touches there).
        BarFillets {
          color: body.color
          borderColor: body.border.color
          size: window.joinSize
          vertical: true
          barAtLeft: !window.onLeft
          showStart: !window.touchedEdges.includes("top")
          showEnd: !window.touchedEdges.includes("bottom")
          active: window.joinSize > 0
        }

        // Curving out of the screen frame where it touches it: its far side
        // (above and below), and the frame's top and bottom (on the far side
        // only, the panel being on the other, and only if it doesn't touch
        // the frame there too).
        Repeater {
          model: window.touchedEdges

          BarFillets {
            required property string modelData
            color: body.color
            borderColor: body.border.color
            size: window.joinSize
            vertical: modelData === "left" || modelData === "right"
            barAtTop: modelData === "top"
            barAtLeft: modelData === "left"
            showStart: vertical ? !window.touchedEdges.includes("top") : window.onLeft && !window.touchesFarSide
            showEnd: vertical ? !window.touchedEdges.includes("bottom") : !window.onLeft && !window.touchesFarSide
            active: window.joinSize > 0
          }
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
