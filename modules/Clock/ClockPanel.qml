import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// The clock's popup: a tab bar over the page of the current tab (agenda,
// and the plugins' tabs: performance, media, weather, clocks...),
// toggled from the clock widget on
// whichever screen it's clicked from (ClockPanelState.anchorItem) - a
// single panel shared by every screen's bar, rather than one popup per bar.
// Placed like the other panels (Settings.clockPlacement, see ModalPanel's
// `placement`): against the bar by default, on the screen of the clock
// clicked. Tab / Shift+Tab switch tabs, Escape or a click outside closes.
//
// A feature can add a tab as a plugin (see docs/plugins.md, `clockTabs`);
// a built-in one is an entry in `builtInTabs` and its page below `pages`.
ModalPanel {
  id: root

  // The built-in tabs, by id, with the setting showing each.
  readonly property var builtInTabs: [
    { id: "agenda", label: I18n.tr("clock.tab.agenda"), icon: "󰃭", shown: Settings.clockShowAgenda }
  ]
  // Every tab, in order: the agenda, then the plugins' (that are on and give
  // their page), in the order Plugins.clockTabs puts them in (each after the
  // tab its `after` names).
  readonly property var tabs: root.builtInTabs.concat(Plugins.clockTabs
    .filter(tab => root.pluginPages.some(page => page.id === tab.id))
    .map(tab => ({
      id: tab.id,
      label: I18n.tr(tab.label),
      icon: tab.icon,
      shown: tab.shownKey === "" || Settings.pluginValue(tab.shownKey) === true
    })))
  // The plugins' pages: { id, component }, made only when a plugin is
  // turned on or off (not when a tab is shown or hidden), so a page isn't
  // built again for nothing.
  readonly property var pluginPages: Plugins.clockTabs
    .map(tab => ({ id: tab.id, component: Plugins.live[tab.plugin]?.clockTabs?.[tab.id] ?? null }))
    .filter(page => page.component !== null)
  // The tabs shown (the settings' Panels > Clock tab); the agenda with none,
  // so the clock always opens something.
  readonly property var shownTabs: {
    const shown = root.tabs.filter(tab => tab.shown)
    return shown.length > 0 ? shown : [root.tabs[0]]
  }
  // Back to the first tab when the one picked was turned off.
  onShownTabsChanged: if (tabBar.currentIndex >= root.shownTabs.length) tabBar.currentIndex = 0
  // The id of the tab picked.
  readonly property string page: root.shownTabs[Math.min(tabBar.currentIndex, root.shownTabs.length - 1)]?.id ?? ""
  // Its page.
  readonly property Item pageItem: {
    if (root.page === "agenda") return agendaPage
    const index = root.pluginPages.findIndex(page => page.id === root.page)
    return index >= 0 ? pluginRepeater.itemAt(index) : null
  }

  // The room around the tab bar and the pages.
  readonly property real inset: 8
  // As wide as the pages want to be, but never narrower than the tab bar
  // needs to show every tab, so adding tabs widens the popup instead of
  // cutting them off.
  readonly property real minWidth: 520

  // Sized to the tab bar and the page shown (the screen still caps it).
  maxPanelWidth: Math.ceil(Math.max(root.minWidth, tabBar.implicitWidth) + root.inset * 2)
  maxPanelHeight: Math.ceil((tabBar.visible ? tabBar.implicitHeight + 12 : 0) + pages.height + root.inset * 2)
  placement: Settings.clockPlacement
  anchorItem: ClockPanelState.anchorItem

  open: ClockPanelState.visible
  onCloseRequested: ClockPanelState.visible = false

  IpcHandler {
    target: "clock"

    // Opens or closes the panel (on the focused screen, with no clock to
    // open from).
    function toggle(): void {
      ClockPanelState.toggle(null)
    }
  }

  onKeyPressed: event => {
    if (root.shownTabs.length < 2) return
    const count = root.shownTabs.length
    if (event.key === Qt.Key_Tab) {
      tabBar.currentIndex = (tabBar.currentIndex + 1) % count
      event.accepted = true
    } else if (event.key === Qt.Key_Backtab) {
      tabBar.currentIndex = (tabBar.currentIndex + count - 1) % count
      event.accepted = true
    }
  }

  // Only with more than one tab to choose from.
  TabBar {
    id: tabBar
    visible: root.shownTabs.length > 1
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: root.inset
    model: root.shownTabs
  }

  // Every page, only the picked tab's shown, each as wide as the popup.
  Item {
    id: pages
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: tabBar.visible ? tabBar.bottom : parent.top
    anchors.leftMargin: root.inset
    anchors.rightMargin: root.inset
    anchors.topMargin: tabBar.visible ? 12 : root.inset
    // As tall as the page being shown, not as the tallest one, so the
    // popup adapts to the tab's content.
    height: root.pageItem ? root.pageItem.implicitHeight : 0

    AgendaTab {
      id: agendaPage
      width: pages.width
      height: implicitHeight
      visible: root.page === "agenda"
    }

    // The plugins' pages.
    Repeater {
      id: pluginRepeater
      model: root.pluginPages

      Loader {
        required property var modelData
        width: pages.width
        height: item ? item.implicitHeight : 0
        visible: root.page === modelData.id
        sourceComponent: modelData.component
        // A page fills the popup's width (and says its height).
        onLoaded: item.width = Qt.binding(() => pages.width)
      }
    }
  }
}
