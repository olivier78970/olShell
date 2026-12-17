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
    return Quickshell.screens.includes(screen) && Settings.barShownOn(screen.name)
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
}
