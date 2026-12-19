import QtQuick
import QtQuick.Layouts

// Scrolls a panel's list (any Flickable: a ListView, a GridView) with the
// mouse wheel, in place of Qt's own wheel scrolling, with an acceleration
// and a deceleration: turned fast, the wheel goes further a notch, and the
// list glides to where it is going, slowing down to a stop. Put one inside
// the Flickable and name it in `flickable`.
//
// Each notch moves the theme's lines a notch (Qt.styleHints.wheelScrollLines,
// from qt6ct) times a line's height, and a high-resolution wheel's fractions
// of a notch move as much less. Turned faster than `boostFrom` notches a
// second, a notch goes further, up to `maxBoost` times, as in a browser.
// Notches coming during a glide add to where it is going and pick up from
// where it is. A touchpad is left to the Flickable, as is a list that can't
// scroll. A list that only scrolls sideways (a horizontal ListView) is
// scrolled sideways by the wheel.
//
// It is an empty item laid over the list, beside it rather than inside: a
// Flickable takes the wheel events of everything inside it (its content and
// its own children) before they see them, so only an item above it gets them
// first. The item takes nothing but the wheel, so clicks and hovering reach
// the list's rows below. A Column, Row, Grid, Flow or Layout holding the list
// would lay the item out as one more of its children, so it goes on the first
// item above the list that doesn't place its children, and is put over the
// list from there.
Item {
  id: root

  // The list scrolled.
  property Flickable flickable

  // The item it's on: the list's parent, or the first one above it that
  // doesn't place its children.
  readonly property Item host: {
    let item = root.flickable?.parent ?? null
    while (item && item.parent && (item instanceof Column || item instanceof Row || item instanceof Grid || item instanceof Flow || item instanceof Layout))
      item = item.parent
    return item
  }
  // Where the list is in the host. Reading the x and y of the list and of
  // the items between it and the host makes it follow them when they move.
  readonly property point at: {
    const view = root.flickable
    if (!view || !root.host) return Qt.point(0, 0)
    for (let item = view; item && item !== root.host; item = item.parent) void (item.x + item.y)
    return view.mapToItem(root.host, 0, 0)
  }
  // The child of the host holding the list (the list, or the positioner it's
  // in), whose z it shares: being added after it puts it above, and below
  // what comes later (a popup over the list).
  readonly property Item holder: {
    let item = root.flickable
    while (item && item.parent && item.parent !== root.host) item = item.parent
    return item
  }

  parent: root.host
  x: root.at.x
  y: root.at.y
  width: root.flickable?.width ?? 0
  height: root.flickable?.height ?? 0
  z: root.holder?.z ?? 0
  visible: root.flickable?.visible ?? false

  // The height of one line, in pixels, for one notch of the theme's lines.
  readonly property real lineHeight: 24
  // How fast the wheel turns (notches a second, over the last `window`
  // milliseconds) before a notch goes further, and how much further at
  // most: twice as far at twice that speed, up to maxBoost.
  readonly property real boostFrom: 10
  readonly property real maxBoost: 4
  readonly property int window: 200

  // Where the glide is taking the list, while it runs.
  property real destination: 0
  // The recent wheel events, [time, notches], for the wheel's speed.
  property var recent: []

  // Takes the wheel only: no button, so clicks reach the rows below.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: event => root.scroll(event)
  }

  // Whether the list moves on its vertical axis (otherwise sideways).
  function vertical() {
    const view = root.flickable
    return view.contentHeight > view.height || view.contentWidth <= view.width
  }

  // Whether the event comes from a touchpad: its scrolling comes in phases
  // (begin, update, end), a wheel's in none. Both give pixels as well as
  // angles, so the pixels don't tell them apart.
  function touchpad(event) {
    return event.phase !== undefined && event.phase !== Qt.NoScrollPhase
  }

  // How much further than a plain notch this one goes, from how fast the
  // wheel has turned this way lately (a change of direction starts again).
  function boost(notches) {
    const now = Date.now()
    const sameWay = root.recent.length > 0 && Math.sign(root.recent[root.recent.length - 1][1]) === Math.sign(notches)
    root.recent = (sameWay ? root.recent.filter(entry => now - entry[0] < root.window) : []).concat([[now, notches]])
    const speed = root.recent.reduce((sum, entry) => sum + Math.abs(entry[1]), 0) * 1000 / root.window
    return Math.max(1, Math.min(root.maxBoost, speed / root.boostFrom))
  }

  // Moves the list for one wheel event, or lets it through.
  function scroll(event) {
    const view = root.flickable
    if (!view || root.touchpad(event)) {
      event.accepted = false
      return
    }
    const vertical = root.vertical()
    const notches = (event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x) / 120
    const size = vertical ? view.contentHeight : view.contentWidth
    const room = vertical ? view.height : view.width
    const origin = vertical ? view.originY - view.topMargin : view.originX - view.leftMargin
    const last = origin + Math.max(0, size + (vertical ? view.topMargin + view.bottomMargin : view.leftMargin + view.rightMargin) - room)
    if (notches === 0 || last <= origin) {
      event.accepted = false
      return
    }
    const property = vertical ? "contentY" : "contentX"
    const from = animation.running && animation.property === property ? root.destination : view[property]
    const step = Qt.styleHints.wheelScrollLines * root.lineHeight * root.boost(notches)
    root.destination = Math.max(origin, Math.min(last, from - notches * step))
    view.cancelFlick()
    animation.stop()
    animation.property = property
    animation.to = root.destination
    animation.start()
  }

  // The glide to the destination, slowing down to a stop.
  NumberAnimation {
    id: animation

    target: root.flickable
    duration: 320
    easing.type: Easing.OutCubic
  }
}
