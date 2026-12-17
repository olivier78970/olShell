import QtQuick
import QtQuick3D
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// The workspace cube itself, for the panel (CubePanel) and the switching
// animation (CubeSwitch): each workspace of a monitor on a face of a 3D
// cube (a prism with one face per workspace when there are more than four)
// over black, turned by `angle` and seen from as far as `zoom` says. The
// faces are only built while `active`: emptied while the window holding
// them still exists, they don't crash Quickshell (see the Repeater3D).
//
// Every face shows the monitor's bar, from a picture of the screen taken
// once as it becomes active: the scene is transparent until that picture
// has come (`shotReady`), so it holds the screen as it is, bar included,
// and the owner waits for it before showing anything.
Item {
  id: root

  // The monitor whose workspaces it shows.
  property string screenName: ""
  // How far the cube has turned, in degrees: face i is in front at i * step.
  // It grows past 360 rather than wrapping, so turning is always the short way.
  property real angle: 0
  // How far the camera has moved back, from 0 (the face in front fills the
  // screen) to 1 (the cube at its size, the setting cube.size).
  property real zoom: 1
  // Whether the faces are built.
  property bool active: false
  // Whether the faces show their number and the front one its border (not
  // in the switching animation).
  property bool decorated: true
  // Whether the background behind the cube is gone (once a face fills the screen,
  // so the face can fade out straight onto the screen).
  property bool covered: false

  // The workspace ids on the faces, in order (see CubeState.idsFor).
  readonly property var ids: CubeState.idsFor(root.screenName)
  readonly property int faceCount: root.ids.length
  // The angle between two faces, in degrees.
  readonly property real step: 360 / root.faceCount
  // The face in front.
  readonly property int selected: ((Math.round(root.angle / root.step) % root.faceCount) + root.faceCount) % root.faceCount

  // The Hyprland monitor, standing in for an empty workspace's (which has
  // none).
  readonly property var monitor: Hyprland.monitors.values.find(m => m.name === root.screenName) ?? Hyprland.focusedMonitor
  // The face of the workspace the monitor shows, or -1.
  readonly property int shownFace: root.ids.indexOf(root.monitor?.activeWorkspace?.id ?? -1)
  // Its size in the layout's logical pixels, which windows' positions are in.
  readonly property real logicalWidth: root.logicalSize(root.monitor).width
  readonly property real logicalHeight: root.logicalSize(root.monitor).height

  // The faces' size in the 3D scene, as the monitor's proportions.
  readonly property real faceWidth: 200
  readonly property real faceHeight: root.faceWidth * root.logicalHeight / Math.max(1, root.logicalWidth)
  // How far each face is from the cube's axis.
  readonly property real apothem: root.faceWidth / (2 * Math.tan(Math.PI / root.faceCount))
  // How far each face is pushed out from there, so their edges part: a
  // share of a face's width (the setting cube.gap).
  readonly property real gap: root.faceWidth * (Settings.pluginValue("cube.gap") ?? 0) / 100
  // Whether the cube has a top and bottom (the setting cube.caps), out to
  // the faces (over the gaps between spaced faces too; the gaps themselves
  // are always open).
  readonly property bool capped: Settings.pluginValue("cube.caps") !== false
  // How opaque the faces are (the setting cube.opacity), as
  // the camera moves back: whole while a face fills the screen, so it still
  // matches the screen.
  readonly property real faceOpacity: 1 - (1 - (Settings.pluginValue("cube.opacity") ?? 100) / 100) * root.zoom
  // Whether the faces are opaque: the setting at 100 % (not the opacity of
  // the moment, whole while a face fills the screen, or the drawing would
  // change mode as the cube opens).
  readonly property bool facesOpaque: (Settings.pluginValue("cube.opacity") ?? 100) >= 100
  // The same for the top and bottom (the setting cube.capOpacity).
  readonly property real capOpacity: 1 - (1 - (Settings.pluginValue("cube.capOpacity") ?? 100) / 100) * root.zoom
  // The color of the top and bottom: the theme's (its pills'), or the
  // one chosen (the settings cube.capThemeColor and cube.capColor).
  readonly property color capColor: Settings.pluginValue("cube.capThemeColor") === false
    ? (Settings.pluginValue("cube.capColor") ?? "#313244") : Theme.pillColor
  // The picture on the top and bottom (the setting cube.capImage), "" for
  // none: they show `capColor` then.
  readonly property string capImage: Settings.pluginValue("cube.capImage") ?? ""

  // The background behind the cube: a picture (the setting cube.bgImage),
  // "" for none, and the color shown without one (cube.bgColor).
  // With the setting cube.bgWallpaper, the monitor's wallpaper instead.
  readonly property string backgroundImage: Settings.pluginValue("cube.bgWallpaper") === true
    ? BingWallpaper.resolve(ThemeState.wallpaperOf(root.monitor?.name ?? ""))
    : (Settings.pluginValue("cube.bgImage") ?? "")
  readonly property color backgroundColor: Settings.pluginValue("cube.bgColor") ?? "#000000"
  // What the far side fades into: the background color, or black behind a
  // picture.
  readonly property color fadeColor: root.backgroundImage !== "" ? "black" : root.backgroundColor

  // How strongly the far side fades into the background (the setting
  // cube.depthFade), 0 to 1, as the camera moves back (none while a face
  // fills the screen). Drawn on the faces and the top and bottom themselves
  // (see fadeAt), Qt Quick 3D's fog leaving unlit surfaces alone.
  readonly property real depthFade: (Settings.pluginValue("cube.depthFade") ?? 0) / 100 * root.zoom

  // How far the camera is from the cube's axis.
  readonly property real cameraDistance: camera.distance

  // How much the point (x, z) of the cube's floor, as the cube has it before
  // it turns, fades into the background: none as near the camera as the face in
  // front, `depthFade` as far as the face behind.
  function fadeAt(x, z) {
    if (root.depthFade <= 0) return 0
    const turn = -root.angle * Math.PI / 180
    const worldX = x * Math.cos(turn) + z * Math.sin(turn)
    const worldZ = -x * Math.sin(turn) + z * Math.cos(turn)
    const distance = Math.hypot(worldX, root.cameraDistance - worldZ)
    const near = root.cameraDistance - root.faceDistance
    const depth = (distance - near) / (2 * root.faceDistance)
    // Eased in and out (smoothstep), so it starts gently from the front and
    // settles at the back rather than growing in a straight line.
    const t = Math.max(0, Math.min(1, depth))
    return root.depthFade * t * t * (3 - 2 * t)
  }

  // Whether nothing shows through it: capped, opaque, with no space between
  // the faces. Otherwise the faces across it show through, seen from behind.
  readonly property bool closed: root.capped && root.gap === 0 && (Settings.pluginValue("cube.opacity") ?? 100) >= 100
    && (Settings.pluginValue("cube.capOpacity") ?? 100) >= 100
  // How far each face is from the axis.
  readonly property real faceDistance: root.apothem + root.gap
  // The resolution each face is drawn at, before it goes on the cube: the
  // monitor's own, so the face in front is sharp while it fills the screen.
  readonly property int textureWidth: Math.min(3840, root.monitor?.width ?? 1920)
  // How far the camera looks down on the cube, in degrees: seen level, it
  // looks flat, so the camera rises as it moves back, up to `maxTilt` (the
  // setting cube.tilt); level while a face fills the screen.
  readonly property real maxTilt: Settings.pluginValue("cube.tilt") ?? 22
  // 1 when the camera looks from above (the setting cube.tiltSide), -1
  // from below.
  readonly property int tiltSign: Settings.pluginValue("cube.tiltSide") === "below" ? -1 : 1
  // The camera's height chosen with the mouse (the free camera, see
  // CubePanel), in degrees, above when positive; NaN: the settings'.
  property real tiltOverride: NaN
  // How much farther (more than 1) or nearer the free camera has moved.
  property real distanceScale: 1
  // The camera's height, in degrees, above when positive: as the settings
  // or the free camera ask, and level while a face fills the screen.
  readonly property real signedTilt: (isNaN(root.tiltOverride) ? root.tiltSign * root.maxTilt : root.tiltOverride) * root.zoom

  // Whether the monitor has a bar, which the faces show.
  readonly property bool withBar: Settings.barShownOn(root.screenName)
  // Where the bar is on the screen, in logical pixels: the strip along its
  // edge as thick as the room it takes.
  readonly property rect barRect: {
    const zone = Theme.barZone()
    const width = root.logicalWidth
    const height = root.logicalHeight
    if (Theme.barPosition === "bottom") return Qt.rect(0, height - zone, width, zone)
    if (Theme.barPosition === "left") return Qt.rect(0, 0, zone, height)
    if (Theme.barPosition === "right") return Qt.rect(width - zone, 0, zone, height)
    return Qt.rect(0, 0, width, zone)
  }
  // The part of that picture the faces show: in the "full" bar style, the
  // bar's own shape (inside its margins, as Bar.qml draws it, rounded by
  // `barRadius`), so each face's own wallpaper and windows show around its
  // corners; else (separate pills) the whole strip.
  readonly property bool barFull: Theme.barStyle === "full"
  readonly property rect barShape: {
    if (!root.barFull) return root.barRect
    const width = root.logicalWidth
    const height = root.logicalHeight
    const thickness = Theme.barHeight
    if (Theme.barPosition === "bottom")
      return Qt.rect(Theme.barMarginLeft, height - Theme.barMarginBottom - thickness, width - Theme.barMarginLeft - Theme.barMarginRight, thickness)
    if (Theme.barPosition === "left")
      return Qt.rect(Theme.barMarginLeft, Theme.barMarginTop, thickness, height - Theme.barMarginTop - Theme.barMarginBottom)
    if (Theme.barPosition === "right")
      return Qt.rect(width - Theme.barMarginRight - thickness, Theme.barMarginTop, thickness, height - Theme.barMarginTop - Theme.barMarginBottom)
    return Qt.rect(Theme.barMarginLeft, Theme.barMarginTop, width - Theme.barMarginLeft - Theme.barMarginRight, thickness)
  }
  readonly property real barRadius: root.barFull ? Theme.radiusFor(Math.min(root.barShape.width, root.barShape.height)) : 0
  // The picture of the screen the bar's strip comes from.
  readonly property Item barShot: shot
  // Whether that picture has come (or there's no bar to show, or it hasn't
  // come in 300 ms: the cube then shows without it).
  readonly property bool shotReady: !root.withBar || shot.hasContent || shotTimeout.timedOut

  // Gives up waiting for the picture after a while.
  Timer {
    id: shotTimeout
    property bool timedOut: false
    interval: 300
    running: root.active && root.withBar
    onRunningChanged: shotTimeout.timedOut = false
    onTriggered: shotTimeout.timedOut = true
  }

  // A monitor's size in logical pixels, as { width, height } (rotated a
  // quarter turn, it is the other way round).
  function logicalSize(monitor) {
    if (!monitor) return { width: 1920, height: 1080 }
    const scale = monitor.scale > 0 ? monitor.scale : 1
    const turned = (monitor.lastIpcObject?.transform ?? 0) % 2 === 1
    const width = monitor.width / scale
    const height = monitor.height / scale
    return turned ? { width: height, height: width } : { width: width, height: height }
  }

  // The face at a point of the scene (a CubeFace, with its faceIndex), or null.
  function faceAt(x, y) {
    return view.pick(x, y - view.y).objectHit
  }

  // How far the cube is moved down the screen, in pixels (up when
  // negative): the setting cube.verticalPosition, a share of the height, up
  // when positive, as far as the camera has moved back (none while a face
  // fills the screen).
  readonly property real verticalShift: -(Settings.pluginValue("cube.verticalPosition") ?? 0) / 100 * root.height * root.zoom
  // How much taller the 3D view is than the screen, above and below, so the
  // cube moved up or down is still drawn whole: as far as it can move.
  readonly property real viewMargin: Math.abs(Settings.pluginValue("cube.verticalPosition") ?? 0) / 100 * root.height

  // Whether face `index` shows all it has to: its wallpaper and every
  // window's picture.
  function faceReady(index) {
    return root.shotReady && (faces.objectAt(index)?.isReady() ?? false)
  }

  // The screen as it was when the scene became active, taken once; only
  // drawn on the faces (each face's ShaderEffectSource hides it here).
  ScreencopyView {
    id: shot
    width: root.logicalWidth
    height: root.logicalHeight
    captureSource: root.active && root.withBar ? (Quickshell.screens.find(screen => screen.name === root.screenName) ?? null) : null
    live: false
  }

  // How bright the background is where the hints go (its bottom), as a
  // relative luminance from 0 (black) to 1 (white): the color's, or the
  // picture's, measured by `sampler`.
  property real pictureLuminance: 0
  readonly property real backgroundLuminance: root.backgroundImage !== "" ? root.pictureLuminance : root.luminance(root.backgroundColor)
  // The color the hints are written in: of the theme's text and background
  // colors, the one that contrasts most with the background.
  readonly property color hintColor: root.contrast(root.luminance(Theme.textColor), root.backgroundLuminance)
    >= root.contrast(root.luminance(Theme.backgroundColor), root.backgroundLuminance) ? Theme.textColor : Theme.backgroundColor

  // A color's relative luminance (WCAG): 0 for black, 1 for white.
  function luminance(color) {
    const linear = channel => channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
    return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
  }

  // The contrast ratio of two luminances (WCAG), from 1 to 21.
  function contrast(first, second) {
    return (Math.max(first, second) + 0.05) / (Math.min(first, second) + 0.05)
  }

  // Measures the background picture's luminance at its bottom, where the
  // hints go: the picture drawn small, its bottom rows averaged. Under the
  // background, out of sight (a Canvas only paints while shown).
  Canvas {
    id: sampler
    width: 32
    height: 32
    readonly property string url: root.backgroundImage !== "" ? "file://" + root.backgroundImage : ""
    onUrlChanged: {
      if (sampler.url === "") return
      if (sampler.isImageLoaded(sampler.url)) sampler.requestPaint()
      else sampler.loadImage(sampler.url)
    }
    onImageLoaded: sampler.requestPaint()
    onPaint: {
      if (sampler.url === "" || !sampler.isImageLoaded(sampler.url)) return
      const context = sampler.getContext("2d")
      context.drawImage(sampler.url, 0, 0, sampler.width, sampler.height)
      const pixels = context.getImageData(0, 24, sampler.width, 8).data
      let total = 0
      for (let i = 0; i < pixels.length; i += 4)
        total += root.luminance(Qt.rgba(pixels[i] / 255, pixels[i + 1] / 255, pixels[i + 2] / 255, 1))
      root.pictureLuminance = total / (pixels.length / 4)
    }
  }

  // Behind the cube: the background color, or the picture over it.
  Rectangle {
    anchors.fill: parent
    visible: !root.covered
    color: root.backgroundColor

    Image {
      anchors.fill: parent
      visible: root.backgroundImage !== ""
      source: root.backgroundImage !== "" ? "file://" + root.backgroundImage : ""
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      sourceSize.width: root.width
      sourceSize.height: root.height
    }
  }

  View3D {
    id: view
    // The screen, taller by `viewMargin` above and below, moved up or down
    // by `verticalShift` (the camera sees as much more, so the cube keeps
    // its size).
    x: 0
    y: root.verticalShift - root.viewMargin
    width: root.width
    height: root.height + 2 * root.viewMargin
    // Nothing behind the cube but the background under it.
    environment: SceneEnvironment {
      backgroundMode: SceneEnvironment.Transparent
      antialiasingMode: SceneEnvironment.MSAA
      antialiasingQuality: SceneEnvironment.High
      // See-through faces, top and bottom blended whatever order they are
      // drawn in: sorted back to front by their centers, two of them could
      // swap places as the cube turned, and one suddenly showed differently
      // through the other. Not with opaque faces (`facesOpaque`): Qt then
      // turns it off for the whole scene (and it would blend them too).
      oitMethod: root.facesOpaque ? SceneEnvironment.OITNone : SceneEnvironment.OITWeightedBlended
    }

    PerspectiveCamera {
      id: camera
      // 40° on the screen's height, widened to the view's (see viewMargin).
      fieldOfView: 2 * Math.atan(camera.halfTan * view.height / Math.max(1, root.height)) * 180 / Math.PI
      // Far enough for the front face to fill the share of the screen's
      // height the setting cube.size asks (of its width on a narrow screen),
      // from all of it at zoom 0.
      readonly property real fill: 1 + ((Settings.pluginValue("cube.size") ?? 85) / 100 - 1) * root.zoom
      // Half the screen's height seen at a distance of 1, and its proportions.
      readonly property real halfTan: Math.tan(20 * Math.PI / 180)
      readonly property real aspect: root.width / Math.max(1, root.height)
      // How far it is from the cube's axis.
      // (Moved by the free camera's zoom, see distanceScale, only as far as
      // the camera has moved back.)
      readonly property real distance: root.faceDistance + Math.max(root.faceHeight, root.faceWidth / camera.aspect) / (2 * camera.fill * camera.halfTan)
        * (1 + (root.distanceScale - 1) * root.zoom)
      // Raised (or lowered, see tiltSign) by `tilt` around the cube's
      // centre, looking at it.
      readonly property real tiltRadians: root.signedTilt * Math.PI / 180
      position: Qt.vector3d(0, camera.distance * Math.sin(camera.tiltRadians), camera.distance * Math.cos(camera.tiltRadians))
      eulerRotation.x: -root.signedTilt
    }

    // The faces, around the vertical axis; turning this turns them all.
    Node {
      eulerRotation.y: -root.angle

      // The cube's top and bottom, while it is `capped`: each one flat
      // square over the cube's outline (each face's two edges in turn,
      // straight across the gaps when spaced), showing that outline in
      // `capColor` and nothing around it, so every point of it is
      // drawn once and it is evenly see-through with the faces. In a
      // Repeater3D emptied with the faces, for the same reason (its picture
      // is a 2D item in a 3D texture too).
      Repeater3D {
        model: root.active && root.capped ? [1, -1] : []

        Model {
          // 1 for the top, -1 for the bottom.
          required property int modelData
          // From the axis to the outline's corners (the faces' edges).
          readonly property real radius: Math.sqrt(root.faceDistance * root.faceDistance + root.faceWidth * root.faceWidth / 4)
          // Faded by depth (see fadeAt) from its edge nearest the camera to
          // the farthest: toward the camera is the direction `angle` on the
          // floor as the cube has it before it turns.
          readonly property real towardX: Math.sin(root.angle * Math.PI / 180)
          readonly property real towardZ: Math.cos(root.angle * Math.PI / 180)
          // Faded by depth at five points from that near edge to the far one.
          readonly property var fades: [0, 0.25, 0.5, 0.75, 1].map(along =>
            root.fadeAt((1 - 2 * along) * radius * towardX, (1 - 2 * along) * radius * towardZ))
          readonly property real farFade: fades[4]
          // Those two edges in the pictures (whose rows follow the depth by
          // `modelData`, see capTexture).
          readonly property point nearPoint: Qt.point(512 + 512 * towardX, 512 + modelData * 512 * towardZ)
          readonly property point farPoint: Qt.point(512 - 512 * towardX, 512 - modelData * 512 * towardZ)

          source: "#Rectangle"
          // On the faces' top (or bottom) edge, or as far again as the faces
          // are spaced (the setting cube.capGap).
          position: Qt.vector3d(0, modelData * (root.faceHeight / 2 + (Settings.pluginValue("cube.capGap") === true ? root.gap : 0)), 0)
          // Facing out: up for the top, down for the bottom.
          eulerRotation.x: -90 * modelData
          scale: Qt.vector3d(2 * radius / 100, 2 * radius / 100, 1)
          materials: DefaultMaterial {
            lighting: DefaultMaterial.NoLighting
            opacity: root.capOpacity
            // Seen from either side: the bottom from above (and the top from
            // below) through the gaps and see-through faces.
            cullMode: Material.NoCulling
            // Its cut-out (opacityMap) makes it a see-through object, which
            // hides nothing behind it: while it is opaque, its opaque part
            // (the outline, not the corners around it) hides what is behind,
            // so see-through faces don't show through it.
            depthDrawMode: root.capOpacity >= 1 ? Material.OpaquePrePassDepthDraw : Material.OpaqueOnlyDepthDraw
            // The picture, or the outline's own color.
            diffuseMap: root.capImage !== "" ? pictureTexture : capTexture
            // Nothing drawn around the polygon.
            opacityMap: capTexture
            opacityChannel: Material.A
          }

          // The picture, cropped to the square (so not stretched) the
          // outline's picture covers too.
          Texture {
            id: pictureTexture
            sourceItem: Item {
              width: 1024
              height: 1024

              Image {
                anchors.fill: parent
                source: root.capImage !== "" ? "file://" + root.capImage : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 1024
                sourceSize.height: 1024
              }

              // Faded by depth, darker toward the far edge.
              Shape {
                anchors.fill: parent
                visible: farFade > 0

                ShapePath {
                  strokeWidth: -1
                  strokeColor: "transparent"
                  fillGradient: LinearGradient {
                    x1: nearPoint.x
                    y1: nearPoint.y
                    x2: farPoint.x
                    y2: farPoint.y
                    GradientStop { position: 0; color: Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[0]) }
                    GradientStop { position: 0.25; color: Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[1]) }
                    GradientStop { position: 0.5; color: Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[2]) }
                    GradientStop { position: 0.75; color: Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[3]) }
                    GradientStop { position: 1; color: Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[4]) }
                  }

                  PathRectangle {
                    width: 1024
                    height: 1024
                  }
                }
              }
            }
          }

          Texture {
            id: capTexture
            // The outline, through each face's two edges, a corner being
            // `radius` from the axis at the picture's edge. The picture's top
            // is the cube's back for the top, its front for the bottom (turned
            // the other way to face down: measured, the bottom's picture top
            // points to the front), so its rows follow the depth by
            // `modelData`.
            sourceItem: Item {
              width: 1024
              height: 1024

              Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                  // Faded by depth, darker toward the far edge.
                  fillGradient: LinearGradient {
                    x1: nearPoint.x
                    y1: nearPoint.y
                    x2: farPoint.x
                    y2: farPoint.y
                    GradientStop { position: 0; color: Qt.tint(root.capColor, Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[0])) }
                    GradientStop { position: 0.25; color: Qt.tint(root.capColor, Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[1])) }
                    GradientStop { position: 0.5; color: Qt.tint(root.capColor, Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[2])) }
                    GradientStop { position: 0.75; color: Qt.tint(root.capColor, Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[3])) }
                    GradientStop { position: 1; color: Qt.tint(root.capColor, Qt.rgba(root.fadeColor.r, root.fadeColor.g, root.fadeColor.b, fades[4])) }
                  }
                  strokeWidth: -1
                  strokeColor: "transparent"
                  // Filled whichever way round its points go (the bottom's
                  // run the other way, mirrored).
                  fillRule: ShapePath.WindingFill

                  PathPolyline {
                    // Each corner once: with no space between the faces, two
                    // neighbours share an edge, and a corner listed twice in
                    // a row (or the start listed again at the end: a filled
                    // shape closes itself) left a triangle of it unfilled.
                    path: {
                      const points = []
                      const scale = 512 / radius
                      const half = root.faceWidth / 2
                      const same = (a, b) => Math.abs(a.x - b.x) < 0.5 && Math.abs(a.y - b.y) < 0.5
                      for (let k = 0; k < root.faceCount; k++) {
                        const angle = k * root.step * Math.PI / 180
                        const x = root.faceDistance * Math.sin(angle)
                        const z = root.faceDistance * Math.cos(angle)
                        // Its edge on the side of the face before, then the
                        // one on the side of the face after.
                        for (const edge of [-1, 1]) {
                          const ex = x + edge * half * Math.cos(angle)
                          const ez = z - edge * half * Math.sin(angle)
                          const point = Qt.point(512 + scale * ex, 512 + modelData * scale * ez)
                          if (points.length === 0 || !same(points[points.length - 1], point)) points.push(point)
                        }
                      }
                      if (points.length > 1 && same(points[0], points[points.length - 1])) points.pop()
                      return points
                    }
                  }
                }
              }
            }
          }
        }
      }

      // The face in front's accent frame, just outside its edges so it hides
      // none of its picture: four thin strips in its plane, around it. Not
      // while a face fills the screen (it comes in as the camera moves back),
      // nor in the switching animation, nor with the setting cube.highlight
      // off.
      Node {
        id: highlight
        // As thick as 10 pixels of the face's picture.
        readonly property real thickness: root.faceWidth * 10 / root.textureWidth
        readonly property real around: root.selected * root.step * Math.PI / 180
        visible: root.active && root.decorated && Settings.pluginValue("cube.highlight") !== false && root.zoom > 0
        position: Qt.vector3d(root.faceDistance * Math.sin(highlight.around), 0, root.faceDistance * Math.cos(highlight.around))
        eulerRotation.y: root.selected * root.step

        Repeater3D {
          // Left, right, top and bottom: { x, y, width, height } in the
          // face's plane, its centre at 0.
          model: [
            { x: -(root.faceWidth + highlight.thickness) / 2, y: 0, width: highlight.thickness, height: root.faceHeight + 2 * highlight.thickness },
            { x: (root.faceWidth + highlight.thickness) / 2, y: 0, width: highlight.thickness, height: root.faceHeight + 2 * highlight.thickness },
            { x: 0, y: (root.faceHeight + highlight.thickness) / 2, width: root.faceWidth, height: highlight.thickness },
            { x: 0, y: -(root.faceHeight + highlight.thickness) / 2, width: root.faceWidth, height: highlight.thickness }
          ]

          Model {
            required property var modelData
            source: "#Rectangle"
            position: Qt.vector3d(modelData.x, modelData.y, 0)
            scale: Qt.vector3d(modelData.width / 100, modelData.height / 100, 1)
            materials: DefaultMaterial {
              lighting: DefaultMaterial.NoLighting
              diffuseColor: Theme.accentColor
              opacity: root.zoom
              cullMode: Material.NoCulling
            }
          }
        }
      }

      Repeater3D {
        id: faces
        // Emptied while the window still exists: destroyed with the whole
        // window, after it, each face's picture (a 2D item inside a 3D
        // texture) still points at that window and crashes Quickshell.
        model: root.active ? root.ids : []

        CubeFace {
          required property int index
          required property int modelData

          faceIndex: index
          workspaceId: modelData
          // Where it stands around the axis.
          readonly property real around: index * root.step
          // How far it is turned from the camera, 0 (in front) to 180.
          readonly property real offFront: Math.abs(((around - root.angle) % 360 + 540) % 360 - 180)
          eulerRotation.y: around
          position: Qt.vector3d(root.faceDistance * Math.sin(around * Math.PI / 180), 0, root.faceDistance * Math.cos(around * Math.PI / 180))
          scale: Qt.vector3d(root.faceWidth / 100, root.faceHeight / 100, 1)
          // Darker as it turns side on; seen from behind (through the gaps
          // or see-through faces), lighter again as it turns to the back, down
          // to a dimmed 0.6 straight behind, so the far side reads as such:
          // continuous all the way round, nothing changing at once as a face
          // passes side on.
          shade: offFront <= 90 ? 1 - Math.cos(offFront * Math.PI / 180)
            : 0.6 + 0.4 * Math.cos((offFront - 90) * Math.PI / 180)
          // Faded by depth at five points from its left edge to its right
          // (see fadeAt), so the fading follows its curve across.
          readonly property real aroundRadians: around * Math.PI / 180
          fades: [0, 0.25, 0.5, 0.75, 1].map(along => {
            const offset = (along - 0.5) * root.faceWidth
            return root.fadeAt(root.faceDistance * Math.sin(aroundRadians) + offset * Math.cos(aroundRadians),
              root.faceDistance * Math.cos(aroundRadians) - offset * Math.sin(aroundRadians))
          })
          scene: root
        }
      }
    }
  }
}
