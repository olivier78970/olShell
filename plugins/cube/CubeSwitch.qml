import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config

// The workspace cube played on a workspace switch made through the shell
// (the workspace shortcuts' IPC calls, the bar's workspaces widget, see
// config/WorkspaceSwitch.qml): the screen as it is, on the cube's face,
// turns to the face of the workspace switched to, pulling back to the
// cube's size halfway, then lands on it filling the screen and goes. The
// switch itself happens underneath, unseen, once the face it starts from
// shows all its windows.
//
// Its window is built for each switch and destroyed after it, its faces
// emptied first: a Qt Quick 3D scene whose window is hidden and shown again,
// or destroyed with its faces, crashes Quickshell.
Scope {
  id: root

  // Whether a switch is playing, its window built.
  readonly property bool busy: root.stage !== ""
  // "" (nothing playing), "waiting" (for the window and the face it starts
  // from), "turning", or "ending" (the faces emptied, the window about to go).
  property string stage: ""
  // The workspace to switch to once the face it starts from is ready.
  property int pending: 0
  // The monitor it plays on, and its cube's workspaces.
  property string screenName: ""
  readonly property var ids: CubeState.idsFor(root.screenName)
  readonly property real step: 360 / root.ids.length
  // How far the animation has gone, 0 to 1.
  property real progress: 0
  // The angles it turns from and to.
  property real fromAngle: 0
  property real toAngle: 0
  // How long a whole animation takes, in ms.
  readonly property int duration: (Settings.pluginValue("cube.speed") ?? 450) + 200

  // The angle the cube is at now.
  readonly property real angle: root.fromAngle + (root.toAngle - root.fromAngle) * root.ease(root.progress)

  // Tells the plugin while one plays (see CubeState.switching).
  onBusyChanged: CubeState.switching = root.busy

  // Takes the shell's workspace switches over while it exists.
  Component.onCompleted: WorkspaceSwitch.handler = root.play
  Component.onDestruction: {
    if (WorkspaceSwitch.handler === root.play) WorkspaceSwitch.handler = null
  }

  // The turn eased in and out.
  function ease(t) {
    return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
  }

  // `angle` moved the short way to face `index`.
  function angleTo(angle, index) {
    let delta = (index * root.step - angle) % 360
    if (delta > 180) delta -= 360
    if (delta < -180) delta += 360
    return angle + delta
  }

  // Plays the switch to workspace `id`; false (the switch left to a plain
  // one) when the cube panel is open, `id` isn't on the focused monitor's
  // cube or is the one it shows, or the last switch is still being put away.
  function play(id) {
    if (CubeState.visible) return false
    if (root.stage === "turning") {
      // Asked again while it turns: on to the new one from where it is.
      const index = root.ids.indexOf(id)
      if (index < 0) return false
      Hyprland.dispatch("hl.dsp.focus({workspace=" + id + "})")
      root.retarget(index)
      return true
    }
    if (root.stage === "waiting") {
      // Asked again before it turns: it turns to the new one instead.
      if (root.ids.indexOf(id) < 0) return false
      root.pending = id
      return true
    }
    if (root.stage !== "") return false
    const monitor = Hyprland.focusedMonitor
    root.screenName = monitor?.name ?? ""
    const from = root.ids.indexOf(monitor?.activeWorkspace?.id ?? -1)
    const to = root.ids.indexOf(id)
    if (from < 0 || to < 0 || from === to) return false
    Hyprland.refreshToplevels()
    root.progress = 0
    root.fromAngle = from * root.step
    root.toAngle = root.fromAngle
    root.pending = id
    root.stage = "waiting"
    readiness.waited = 0
    readiness.start()
    return true
  }

  // Turns on to face `index` from where the cube is, without a jump: from
  // the point of the first half of the animation where the camera is as far
  // back as now, the angles chosen so the cube is where it is.
  function retarget(index) {
    const now = root.angle
    const start = Math.min(root.progress, 1 - root.progress)
    const eased = root.ease(start)
    root.toAngle = root.angleTo(now, index)
    root.fromAngle = (now - root.toAngle * eased) / (1 - eased)
    turn.stop()
    turn.from = start
    turn.duration = root.duration * (1 - start)
    turn.start()
  }

  // Waits for the window to show and the face it starts from to show all
  // its windows (at most a third of a second), then switches and turns.
  Timer {
    id: readiness
    property int waited: 0
    interval: 16
    repeat: true
    onTriggered: {
      readiness.waited += interval
      const scene = loader.item?.scene ?? null
      if (readiness.waited < 64 || !scene) return
      if (!scene.faceReady(scene.selected) && readiness.waited < 330) return
      readiness.stop()
      const id = root.pending
      root.pending = 0
      root.stage = "turning"
      Hyprland.dispatch("hl.dsp.focus({workspace=" + id + "})")
      root.toAngle = root.angleTo(root.fromAngle, root.ids.indexOf(id))
      turn.stop()
      turn.from = 0
      turn.duration = root.duration
      turn.start()
    }
  }

  NumberAnimation {
    id: turn
    target: root
    property: "progress"
    to: 1
    // Landed on the new workspace, filling the screen as it now is: the
    // faces go first, the window a moment later.
    onFinished: {
      root.stage = "ending"
      ending.start()
    }
  }

  Timer {
    id: ending
    interval: 120
    onTriggered: root.stage = ""
  }

  LazyLoader {
    id: loader
    active: root.busy

    PanelWindow {
      readonly property alias scene: scene

      screen: Quickshell.screens.find(screen => screen.name === root.screenName) ?? null
      color: "transparent"

      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "quickshell:cube"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }

      CubeScene {
        id: scene
        anchors.fill: parent
        screenName: root.screenName
        decorated: false
        active: root.stage === "waiting" || root.stage === "turning"
        // Transparent until the picture of the screen for the bar has come
        // (it must not show the cube), hidden once landed, the face filling
        // the screen: nothing changes to the eye as the window goes.
        opacity: scene.shotReady ? 1 : 0
        visible: root.stage !== "ending"
        angle: root.angle
        zoom: Math.sin(Math.PI * root.progress)
      }

      // Clicks wait for the animation to end.
      MouseArea {
        anchors.fill: parent
      }
    }
  }
}
