pragma Singleton

import QtQuick
import Quickshell

// Every screen's bar keeps an empty slot (see Bar.qml's panelSlot) that a
// panel attached to it - the clock and notification panels, the theme and
// wallpaper pickers - moves its frame into while it's open. Drawn inside the
// bar's own surface, bar and panel are blurred together, once: as a
// separate surface on top, the panel's blur also picked up the bar's own
// fill right under it, which left the panel visibly darker along the seam.
// The widgets' popups and menus (PopupMenu) are drawn in the bar the same
// way, in its popup layer.
//
// A slot or layer is only given out while its bar is to stay: as soon as its
// screen is gone (or no longer gets a bar), what is drawn in it moves back to
// its own window, before the bar's window is destroyed (later, as Variants
// deletes it). Left in it, an item would point at that destroyed window and
// crash Quickshell when it goes in turn (a monitor turned off again right
// after a Hyprland reload turns it on did so).
Singleton {
  id: root

  // The slots of the bars currently up, one per screen.
  property var slots: []

  function register(slot) {
    root.slots = root.slots.concat([slot])
  }

  function unregister(slot) {
    root.slots = root.slots.filter(s => s !== slot)
  }

  // Whether `screen` is still there and gets a bar (as Bar.qml's Variants
  // decides), so its bar's slot and layer may be used.
  function barStays(screen) {
    return Settings.screens.includes(screen) && Settings.barShownOn(screen.name)
  }

  // The slot of `screen`'s bar, or null.
  function slotFor(screen) {
    if (!screen || !root.barStays(screen)) return null
    return root.slots.find(slot => slot.screen === screen) ?? null
  }

  // The popup layers of the bars currently up, one per screen.
  property var popupLayers: []

  function registerPopupLayer(layer) {
    root.popupLayers = root.popupLayers.concat([layer])
  }

  function unregisterPopupLayer(layer) {
    root.popupLayers = root.popupLayers.filter(l => l !== layer)
  }

  // Whether a menu is open on one of the bars (one closing on a click
  // outside, not a tooltip): the auto-hiding dock stays hidden meanwhile.
  readonly property bool menuOpen: root.popupLayers.some(layer => layer.grabbing)

  // The popup layer of `screen`'s bar, or null.
  function popupLayerFor(screen) {
    if (!screen || !root.barStays(screen)) return null
    return root.popupLayers.find(layer => layer.screen === screen) ?? null
  }

  // The slots the notification pop-ups are drawn in while the screen frame
  // is on (see Bar.qml's noteSlot), one per bar: in the bar's own window,
  // which draws the frame, so the two are blurred together.
  property var noteSlots: []

  function registerNoteSlot(slot) {
    root.noteSlots = root.noteSlots.concat([slot])
  }

  function unregisterNoteSlot(slot) {
    root.noteSlots = root.noteSlots.filter(s => s !== slot)
  }

  // The notification slot of `screen`'s bar, or null.
  function noteSlotFor(screen) {
    if (!screen || !root.barStays(screen)) return null
    return root.noteSlots.find(slot => slot.screen === screen) ?? null
  }

  // The slots a window shown beside a panel draws its content in (see
  // Bar.qml's besideSlot), one per bar: in the bar's own window, along with
  // the panel and the screen frame, so they're all blurred together. Only
  // given out while that window spans the screen (see Bar.qml's
  // spansScreen), so all of it is inside it.
  property var besideSlots: []

  function registerBesideSlot(slot) {
    root.besideSlots = root.besideSlots.concat([slot])
  }

  function unregisterBesideSlot(slot) {
    root.besideSlots = root.besideSlots.filter(s => s !== slot)
  }

  // The beside slot of `screen`'s bar, or null.
  function besideSlotFor(screen) {
    if (!screen || !root.barStays(screen)) return null
    return root.besideSlots.find(slot => slot.screen === screen && slot.usable) ?? null
  }

  // The slots the dock draws itself in while the screen frame is on (see
  // Bar.qml's dockSlot and modules/Dock/Dock.qml's hostSlot), one per bar:
  // in the bar's own window, which draws the frame, so the two are blurred
  // together. Only given out while that window spans the screen (see
  // Bar.qml's spansScreen), so all of the dock is inside it.
  property var dockSlots: []

  function registerDockSlot(slot) {
    root.dockSlots = root.dockSlots.concat([slot])
  }

  function unregisterDockSlot(slot) {
    root.dockSlots = root.dockSlots.filter(s => s !== slot)
  }

  // The dock slot of `screen`'s bar, or null.
  function dockSlotFor(screen) {
    if (!screen || !root.barStays(screen)) return null
    return root.dockSlots.find(slot => slot.screen === screen && slot.usable) ?? null
  }

  // Surfaces of their own standing in the screen frame's inner corners (the
  // dock, see modules/Dock/Dock.qml), for the frame to square those corners
  // off as it does where a panel stands (see modules/Frame/FrameShape.qml's
  // squaredCorners). Each is an object with `screen`, `cornersInFrame` (the
  // corners it stands in) and `frameWeight` (how far it has come in, from 0
  // to 1); it is added as it's built and removed as it goes.
  property var inFrameCorners: []

  function registerInFrameCorners(item) {
    root.inFrameCorners = root.inFrameCorners.concat([item])
  }

  function unregisterInFrameCorners(item) {
    root.inFrameCorners = root.inFrameCorners.filter(other => other !== item)
  }

  // Those of them on `screen`, as FrameShape's squaredCorners entries.
  function inFrameCornersOn(screen) {
    const all = []
    for (const item of root.inFrameCorners) {
      if (item.screen !== screen) continue
      for (const corner of item.cornersInFrame ?? []) all.push({ corner: corner, weight: item.frameWeight ?? 1 })
    }
    return all
  }

  // Windows shown beside a panel attached to the bar, to be clicked without
  // closing it (a plugin's, like the workspace cube's preview beside the
  // settings): the bar's click catcher leaves a hole over each. Each is an
  // object with `screen` and its place on it, `holeX`, `holeY`, `holeWidth`
  // and `holeHeight`; it is added while shown and removed as it goes. (It
  // counts in Panels.pickersOpen too, for the bar's focus grab.)
  property var besidePanel: []

  function registerBesidePanel(window) {
    root.besidePanel = root.besidePanel.concat([window])
  }

  function unregisterBesidePanel(window) {
    root.besidePanel = root.besidePanel.filter(other => other !== window)
  }

  // The rectangle holding those of them on `screen`, as { x, y, width,
  // height } (all 0 for none).
  function besidePanelOn(screen) {
    const windows = root.besidePanel.filter(window => window.screen === screen)
    if (windows.length === 0) return { x: 0, y: 0, width: 0, height: 0 }
    const left = Math.min(...windows.map(window => window.holeX))
    const top = Math.min(...windows.map(window => window.holeY))
    const right = Math.max(...windows.map(window => window.holeX + window.holeWidth))
    const bottom = Math.max(...windows.map(window => window.holeY + window.holeHeight))
    return { x: left, y: top, width: right - left, height: bottom - top }
  }
}
