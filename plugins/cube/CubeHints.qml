import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.config

// The texts under the workspace cube: the workspace in front, how many
// windows it has, and the keys, at the bottom of what it is placed in
// (unless the setting cube.hints hides them). The panel shows them, and the
// preview beside the settings, scaled down with its cube (`factor`).
Column {
  id: root

  // The CubeScene they speak about (whose background picks their color,
  // see CubeScene.hintColor).
  property var scene
  // How much smaller than on the screen they are drawn.
  property real factor: 1

  visible: Settings.pluginValue("cube.hints") !== false
  anchors.horizontalCenter: parent.horizontalCenter
  anchors.bottom: parent.bottom
  anchors.bottomMargin: 24 * root.factor
  spacing: 6
  scale: root.factor
  transformOrigin: Item.Bottom

  // The workspace in front.
  readonly property int workspaceId: root.scene ? (root.scene.ids[root.scene.selected] ?? 0) : 0

  ThemedText {
    anchors.horizontalCenter: parent.horizontalCenter
    sizeScale: 1.6
    font.bold: true
    color: root.scene?.hintColor ?? Theme.textColor
    text: I18n.tr("cube.workspace", root.workspaceId)
  }

  ThemedText {
    anchors.horizontalCenter: parent.horizontalCenter
    color: root.scene?.hintColor ?? Theme.textColor
    opacity: 0.8
    readonly property int count: Hyprland.toplevels.values.filter(t => t.workspace?.id === root.workspaceId).length
    text: count > 0 ? I18n.tr("cube.windows", count) : I18n.tr("cube.empty")
  }

  ThemedText {
    anchors.horizontalCenter: parent.horizontalCenter
    color: root.scene?.hintColor ?? Theme.textColor
    opacity: 0.6
    sizeScale: 0.9
    text: I18n.tr(Settings.pluginValue("cube.freeCamera") === true ? "cube.hintFree" : "cube.hint")
  }
}
