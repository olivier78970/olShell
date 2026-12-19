import QtQuick
import QtQuick3D
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services

// The workspace cube: each workspace drawn on a face of a 3D cube (a prism
// with one face per workspace when there are more than four), its windows'
// pictures where they are on its monitor, over its wallpaper. Toggled from
// outside via:
//   quickshell -p . ipc call cube toggle
// It opens on the focused workspace. The wheel or the left and right
// arrows turn it a face at a time, and dragging turns it, settling on the
// face nearest the front; Enter, or a click on the face in front, goes to
// that workspace and closes it; a click on a side face turns
// it there; 1 to 9 go straight to that face; Escape closes.
ModalPanel {
  id: root

  // The workspaces on the faces, and how they are placed.
  readonly property var ids: scene.ids
  readonly property int faceCount: scene.faceCount
  readonly property real step: scene.step
  // The face in front (the one Enter goes to).
  readonly property int selected: scene.selected

  // How far the cube has turned, in degrees (see CubeScene).
  property real angle: 0
  // Whether the mouse moves the camera (the setting cube.freeCamera):
  // dragging up and down moves it over and under the cube too, letting go
  // leaves it there, and the wheel zooms.
  readonly property bool freeCamera: Settings.pluginValue("cube.freeCamera") === true
  // The free camera's height, in degrees, above when positive (NaN until
  // it is moved: the settings'), and how much farther it has zoomed out.
  property real pitch: NaN
  property real distanceScale: 1
  // How long the free camera keeps moving once let go, in seconds (the
  // setting cube.inertia: 100 % is 1.5 s to slow to a third), 0 for none.
  readonly property real inertia: (Settings.pluginValue("cube.inertia") ?? 50) / 100 * 1.5

  // How far the opening has gone, from 0 (the face in front fills the
  // screen) to 1 (the cube at its size, the setting cube.size); closing
  // plays it backwards.
  property real zoom: 1
  // Whether the opening waits for the scene's picture of the screen.
  property bool zoomWaiting: false
  // Whether it is zooming back in to close (see leave()).
  property bool leaving: false
  // Whether closing has zoomed back in, the face filling the screen.
  property bool covered: false

  framed: false
  fullScreen: true

  open: CubeState.visible
  // Escape, a click beside the cube, the bar button and the IPC toggle
  // all close it by zooming back into the workspace that is shown.
  onCloseRequested: root.leave(-1)
  Component.onCompleted: CubeState.built = true
  Component.onDestruction: CubeState.built = false

  Connections {
    target: CubeState

    function onLeaveRequested() {
      root.leave(-1)
    }
  }
  onOpened: {
    // Window positions come from Hyprland's last answer: ask again.
    Hyprland.refreshMonitors()
    Hyprland.refreshWorkspaces()
    Hyprland.refreshToplevels()
    const front = Math.max(0, scene.shownFace)
    // It starts on the focused workspace filling the screen, as it was
    // before the panel opened, and moves back to its size.
    turnAnimation.stop()
    root.angle = front * root.step
    root.leaving = false
    root.covered = false
    root.pitch = NaN
    root.distanceScale = 1
    zoomAnimation.stop()
    root.zoom = 0
    if (scene.shotReady) root.startOpening()
    else root.zoomWaiting = true
  }

  // Moves the cube back from filling the screen to its size.
  function startOpening() {
    root.zoomWaiting = false
    zoomAnimation.stop()
    zoomAnimation.to = 1
    zoomAnimation.start()
  }

  onKeyPressed: event => {
    if (root.leaving) {
      // Nothing more while it zooms back in, but Escape mustn't close it
      // halfway either.
      event.accepted = true
      return
    }
    if (event.key === Qt.Key_Left || event.key === Qt.Key_H) root.turnBy(-1)
    else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) root.turnBy(1)
    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.go(root.selected)
    else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9 && event.key - Qt.Key_1 < root.faceCount) root.go(event.key - Qt.Key_1)
    else return
    event.accepted = true
  }

  // Turns the cube to `target` degrees, easing, in `duration` ms (by
  // default the setting cube.speed).
  function turnTo(target, duration) {
    glide.stop()
    turnAnimation.stop()
    turnAnimation.duration = duration ?? (Settings.pluginValue("cube.speed") ?? 450)
    turnAnimation.to = target
    turnAnimation.start()
  }

  // Turns it `faces` faces on (negative: back), from the face it is going to.
  function turnBy(faces) {
    const from = turnAnimation.running ? turnAnimation.to : root.angle
    root.turnTo((Math.round(from / root.step) + faces) * root.step)
  }

  // Turns it the short way to face `index`, in `duration` ms (see turnTo).
  function turnToFace(index, duration) {
    let delta = (index * root.step - root.angle) % 360
    if (delta > 180) delta -= 360
    if (delta < -180) delta += 360
    root.turnTo(root.angle + delta, duration)
  }

  // Goes to face `index`'s workspace and closes.
  function go(index) {
    const id = root.ids[index]
    if (id === undefined || root.leaving) return
    Hyprland.dispatch("hl.dsp.focus({workspace=" + id + "})")
    root.leave(index)
  }

  // Closes with the opening played backwards: the cube turns to face
  // `index` (-1: the workspace the monitor shows, so it ends on the screen
  // as it is) and zooms into it until it fills the screen, the background
  // fading out, then the panel goes.
  function leave(index) {
    if (root.leaving) return
    root.leaving = true
    const target = index >= 0 ? index : scene.shownFace
    if (target >= 0) root.turnToFace(target, zoomAnimation.duration)
    zoomAnimation.stop()
    zoomAnimation.to = 0
    zoomAnimation.start()
  }

  NumberAnimation {
    id: zoomAnimation
    target: root
    property: "zoom"
    duration: 650
    easing.type: Easing.InOutCubic
    // Once it has zoomed back in, it closes.
    onFinished: {
      if (!root.leaving) return
      root.covered = true
      CubeState.visible = false
    }
  }

  NumberAnimation {
    id: turnAnimation
    target: root
    property: "angle"
    easing.type: Easing.OutCubic
  }

  // The cube, over black drawn with it (not the backdrop's dimming, which
  // would fade in and out): there from the first frame, the background goes at
  // once when closing has zoomed back into a face filling the screen, unseen
  // behind it, so the face fades out straight onto the screen. Its faces are
  // emptied once the panel has finished closing, while its window still
  // exists (Plugin.qml keeps the panel a little longer than the closing
  // animation for this).
  CubeScene {
    id: scene
    anchors.fill: parent
    screenName: root.targetScreen?.name ?? ""
    withPanels: true
    angle: root.angle
    zoom: root.zoom
    covered: root.covered
    active: root.shown
    tiltOverride: root.pitch
    distanceScale: root.distanceScale
    // Transparent until the picture of the screen for the bar has come (it
    // must not show the cube); the opening starts then.
    opacity: scene.shotReady ? 1 : 0
    onShotReadyChanged: {
      if (scene.shotReady && root.zoomWaiting) root.startOpening()
    }
  }

  // Drags turn the cube, which settles on the face nearest the front once
  // let go; a click without moving goes to the face clicked.
  MouseArea {
    id: mouse
    anchors.fill: parent
    // Nothing more while it zooms back in to close.
    enabled: !root.leaving

    property real pressX: 0
    property real pressY: 0
    property real pressAngle: 0
    property real pressPitch: 0
    property bool dragged: false
    // How fast the drag turns the cube and moves the free camera, in
    // degrees a millisecond, smoothed, and when the mouse last moved: what
    // the free camera keeps going with once let go (see glide).
    property real angleSpeed: 0
    property real pitchSpeed: 0
    property real lastAngle: 0
    property real lastPitch: 0
    property real lastTime: 0

    onPressed: event => {
      turnAnimation.stop()
      glide.stop()
      mouse.angleSpeed = 0
      mouse.pitchSpeed = 0
      mouse.lastTime = Date.now()
      mouse.lastAngle = root.angle
      mouse.pressX = event.x
      mouse.pressY = event.y
      mouse.pressAngle = root.angle
      mouse.pressPitch = isNaN(root.pitch) ? scene.tiltSign * scene.maxTilt : root.pitch
      mouse.lastPitch = mouse.pressPitch
      mouse.dragged = false
    }
    onPositionChanged: event => {
      if (Math.abs(event.x - mouse.pressX) > 6 || (root.freeCamera && Math.abs(event.y - mouse.pressY) > 6)) mouse.dragged = true
      if (!mouse.dragged) return
      // Across the whole panel is about a turn and a half of a face.
      root.angle = mouse.pressAngle - (event.x - mouse.pressX) / scene.width * root.step * 1.5
      // Down the whole panel raises the free camera by 120°, up to 80°
      // above or below.
      if (root.freeCamera) root.pitch = Math.max(-80, Math.min(80, mouse.pressPitch + (event.y - mouse.pressY) / scene.height * 120))
      // The speed it moves at, smoothed over the last few moves.
      const now = Date.now()
      const elapsed = Math.max(1, now - mouse.lastTime)
      const pitch = isNaN(root.pitch) ? mouse.pressPitch : root.pitch
      mouse.angleSpeed = 0.6 * mouse.angleSpeed + 0.4 * (root.angle - mouse.lastAngle) / elapsed
      mouse.pitchSpeed = 0.6 * mouse.pitchSpeed + 0.4 * (pitch - mouse.lastPitch) / elapsed
      mouse.lastAngle = root.angle
      mouse.lastPitch = pitch
      mouse.lastTime = now
    }
    onReleased: event => {
      // Let go after a drag: the free camera stays where it is; else the
      // cube settles on the face nearest the front (Enter, or a click on it,
      // then goes there).
      if (mouse.dragged) {
        if (!root.freeCamera) root.turnTo(Math.round(root.angle / root.step) * root.step)
        // Still moving as it was let go (held still for a moment: not):
        // it keeps going, slowing down (the setting cube.inertia).
        else if (root.inertia > 0 && Date.now() - mouse.lastTime < 60) {
          glide.angleSpeed = mouse.angleSpeed
          glide.pitchSpeed = mouse.pitchSpeed
          glide.start()
        }
        return
      }
      const hit = scene.faceAt(event.x, event.y)
      if (!hit) {
        root.closeRequested()
        return
      }
      if (hit.faceIndex === root.selected) root.go(hit.faceIndex)
      else root.turnToFace(hit.faceIndex)
    }
    onWheel: event => {
      const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : -event.angleDelta.x
      if (delta === 0) return
      // The free camera zooms, from 40 % to 3 times as far.
      if (root.freeCamera) root.distanceScale = Math.max(0.4, Math.min(3, root.distanceScale * (delta > 0 ? 0.9 : 1 / 0.9)))
      else root.turnBy(delta > 0 ? -1 : 1)
    }
  }

  // The free camera's inertia: once let go, the cube keeps turning and the
  // camera moving as fast as they did, slowing down until they stop.
  FrameAnimation {
    id: glide
    // Degrees a millisecond.
    property real angleSpeed: 0
    property real pitchSpeed: 0

    onTriggered: {
      const elapsed = glide.frameTime * 1000
      root.angle += glide.angleSpeed * elapsed
      if (!isNaN(root.pitch)) {
        root.pitch = Math.max(-80, Math.min(80, root.pitch + glide.pitchSpeed * elapsed))
      }
      // Slowing down: to a third of its speed every `inertia` seconds.
      const keep = Math.exp(-elapsed / (root.inertia * 1000))
      glide.angleSpeed *= keep
      glide.pitchSpeed *= keep
      if (Math.abs(glide.angleSpeed) < 0.001 && Math.abs(glide.pitchSpeed) < 0.001) glide.stop()
    }
  }

  // Under the cube: the workspace in front, how many windows it has, and the
  // keys.
  CubeHints {
    scene: scene
  }
}
