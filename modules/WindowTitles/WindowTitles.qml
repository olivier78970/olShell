import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services

// The title tabs (Settings.windowTitleTabs): every window of a monitor's
// active workspace shows its title in a small tab against one of its sides
// (Settings.windowTitleTabPosition), turned along the left and right ones.
// The tabs are drawn on a click-through surface of the Bottom layer, behind
// every window, so they never hide anything: a tiled window's tab sits in the
// room services/HyprlandWindows.qml adds to the gaps on that side, and a floating
// window's shows wherever nothing else is behind that window.
//
// Hyprland sends no event while a window is dragged or resized, so a small
// timer of its own (the Lua below, set up with `hyprctl eval`) compares the
// windows' places every 100 ms and sends a custom event when they start and
// stop changing: the tabs hide in between, and are read again at the end.
Scope {
  id: root

  // The windows as `hyprctl clients -j` gives them (mapped and not hidden in
  // a group), read again after each Hyprland event.
  property var windows: []
  // Whether windows are moving or being resized: the tabs hide meanwhile.
  property bool moving: false

  // Hyprland's side: a timer comparing the windows' places and sizes every
  // 100 ms, sending `custom>>olshelltabs,moving` when they start changing and
  // `custom>>olshelltabs,still` once they have stopped for 200 ms. It is a
  // global, so setting it up again (after a config reload, or by a new shell)
  // replaces the previous one; `token` says which shell set it up.
  readonly property string token: String(Date.now()) + String(Math.floor(Math.random() * 1e6))
  readonly property string watcher: `
    if olshell_tabs_timer then olshell_tabs_timer:set_enabled(false) end
    olshell_tabs_token = "${root.token}"
    local last, moving, still = nil, false, 0
    local function pair(v)
      if type(v) == "table" then return tostring(v.x or v[1]) .. "," .. tostring(v.y or v[2]) end
      return tostring(v)
    end
    olshell_tabs_timer = hl.timer(function()
      local parts = {}
      for _, w in ipairs(hl.get_windows()) do
        parts[#parts + 1] = w.address .. "@" .. pair(w.at) .. ":" .. pair(w.size)
      end
      table.sort(parts)
      local now = table.concat(parts, ";")
      if last and now ~= last then
        still = 0
        if not moving then
          moving = true
          hl.dispatch(hl.dsp.event("olshelltabs,moving"))
        end
      elseif moving then
        still = still + 1
        if still >= 2 then
          moving = false
          hl.dispatch(hl.dsp.event("olshelltabs,still"))
        end
      end
      last = now
    end, { timeout = 100, type = "repeat" })`

  // Stops Hyprland's timer once the tabs are turned off, unless another
  // shell (or this one after a live reload) has set up its own since.
  readonly property string stopWatcher: `if olshell_tabs_timer and olshell_tabs_token == "${root.token}" then olshell_tabs_timer:set_enabled(false) end`

  Process {
    id: watcherProcess
    command: ["hyprctl", "eval", root.watcher]
  }

  // Reads the windows, unless a read is already running.
  function refresh() {
    if (Settings.windowTitleTabs && !reader.running) reader.running = true
  }

  Process {
    id: reader
    command: ["hyprctl", "clients", "-j"]

    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.windows = JSON.parse(this.text).filter(window => window.mapped && !window.hidden)
        } catch (e) {
          root.windows = []
        }
      }
    }
  }

  // The windows' border colors, which the tabs are edged with: the shell's
  // when it sets them (Settings.windowBorderColors, as
  // services/HyprlandWindows.qml does), else Hyprland's own (the first color
  // of each gradient: the config's, or matugen's that services/Matugen.qml
  // sends live), read at the start, after each config reload and once the
  // theme's colors have changed.
  property color configActiveBorder: Theme.textColor
  property color configInactiveBorder: Theme.outlineColor
  readonly property color activeBorder: Settings.windowBorderColors ? Theme.textColor : root.configActiveBorder
  readonly property color inactiveBorder: Settings.windowBorderColors ? Theme.outlineColor : root.configInactiveBorder

  // Hyprland's border colors are read again a moment after the theme's
  // colors change (they fade in, and matugen sends Hyprland its own after).
  Timer {
    id: borderTimer
    interval: 1500
    onTriggered: borderReader.running = true
  }

  Connections {
    target: Theme
    enabled: Settings.windowTitleTabs && !Settings.windowBorderColors

    function onTextColorChanged() {
      borderTimer.restart()
    }
  }

  Process {
    id: borderReader
    command: ["sh", "-c", "hyprctl getoption general:col.active_border -j; echo; hyprctl getoption general:col.inactive_border -j"]

    stdout: StdioCollector {
      onStreamFinished: {
        // "aarrggbb ... 0deg" → "#aarrggbb".
        const first = line => "#" + JSON.parse(line).gradient.split(" ")[0]
        try {
          const lines = this.text.split("\n").filter(line => line.trim() !== "")
          root.configActiveBorder = first(lines[0])
          root.configInactiveBorder = first(lines[1])
        } catch (e) {
          // The colors stay as they were.
        }
      }
    }
  }

  // Several events often come at once (a window opening also takes the
  // focus): they lead to one read.
  Timer {
    id: refreshTimer
    interval: 50
    onTriggered: root.refresh()
  }

  Connections {
    target: Hyprland

    function onRawEvent(event) {
      if (!Settings.windowTitleTabs) return
      if (event.name === "custom" && event.data.startsWith("olshelltabs,")) {
        root.moving = event.data === "olshelltabs,moving"
        if (root.moving) return
      }
      // A config reload drops Hyprland's timer.
      if (event.name === "configreloaded") {
        watcherProcess.running = true
        borderReader.running = true
      }
      refreshTimer.restart()
    }
  }

  Connections {
    target: Settings

    function onWindowTitleTabsChanged() {
      if (Settings.windowTitleTabs) root.refresh()
      else root.windows = []
    }
  }

  Component.onCompleted: {
    watcherProcess.running = true
    borderReader.running = true
    root.refresh()
  }
  Component.onDestruction: Quickshell.execDetached(["hyprctl", "eval", root.stopWatcher])

  Variants {
    model: Settings.windowTitleTabs ? Settings.screens : []

    PanelWindow {
      id: overlay

      property var modelData
      // This screen's Hyprland monitor, for its place on the desktop and its
      // active workspace.
      readonly property var monitor: Hyprland.monitorFor(overlay.modelData)

      screen: modelData

      WlrLayershell.layer: WlrLayer.Bottom
      // The namespace of the shell's other surfaces, so the tabs are blurred
      // behind like them (services/Blur.qml).
      WlrLayershell.namespace: "quickshell"
      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      // Click-through: no input region at all.
      mask: Region {}

      // The tabs, hidden at once while windows move and shown again with a
      // fade once they are still (and read again).
      Item {
        anchors.fill: parent
        opacity: root.moving ? 0 : 1

        Behavior on opacity {
          enabled: !root.moving
          NumberAnimation { duration: Theme.animationDuration }
        }

        Repeater {
          // The windows of this monitor's active workspace (not of a special
          // workspace, whose windows are drawn above the others and would hide
          // their tabs anyway).
          model: root.windows.filter(window => overlay.monitor
            && window.monitor === overlay.monitor.id
            && window.workspace?.id === overlay.monitor.activeWorkspace?.id)

          // One window's tab, on the side and end of the window that
          // Settings.windowTitleTabPosition gives. This item is the box the
          // tab takes on screen, against the window's outer edge; `body`
          // inside it is the tab drawn lying along a top or bottom edge,
          // turned a quarter for the left and right sides.
          Item {
            id: tab

            required property var modelData
            readonly property bool focused: tab.modelData.focusHistoryID === 0
            // The window's border color, which the tab is edged with.
            readonly property color edge: tab.focused ? root.activeBorder : root.inactiveBorder
            readonly property string position: Settings.windowTitleTabPosition
            readonly property string side: Settings.windowTitleTabSide
            // Whether the tab runs along a left or right side (turned).
            readonly property bool turned: tab.side === "left" || tab.side === "right"
            // Whether it starts from the far end of its side (the right of a
            // top or bottom edge, the bottom of a left or right one), or is
            // centered on it.
            readonly property bool fromEnd: ["topRight", "bottomRight", "rightBottom", "leftBottom"].includes(tab.position)
            readonly property bool centered: tab.position.endsWith("Center")
            // The length of its side, border included.
            readonly property real sideLength: tab.turned ? tab.outerHeight : tab.outerWidth
            readonly property int border: HyprlandWindows.borderSize
            // The window's outer corner radius: its rounding and border, or
            // none for square corners (Hyprland then draws square borders).
            readonly property int outerRadius: HyprlandWindows.rounding > 0 ? HyprlandWindows.rounding + tab.border : 0
            readonly property int thickness: Settings.windowTitleTabHeight
            readonly property int corner: Math.min(tab.outerRadius, tab.thickness / 2)
            // The curved joins on either side of the tab's base, curving from
            // the window's edge into the tab as a panel's do from the bar
            // (components/BarFillets.qml): with curved joins on, and only
            // without a window border, which would have to run along them.
            readonly property real join: Settings.curvedJoins && tab.border === 0 ? Math.min(Theme.joinRadius, tab.thickness) : 0
            // The window's outer box (border included) on this screen.
            readonly property real outerX: tab.modelData.at[0] - tab.border - (overlay.monitor?.x ?? 0)
            readonly property real outerY: tab.modelData.at[1] - tab.border - (overlay.monitor?.y ?? 0)
            readonly property real outerWidth: tab.modelData.size[0] + 2 * tab.border
            readonly property real outerHeight: tab.modelData.size[1] + 2 * tab.border
            // How far from the end of the side the tab starts: past the
            // window's rounded corner and its curved join, so both stand on
            // the straight part of the border.
            readonly property real offset: tab.outerRadius + tab.join
            // The tab's length along its side: the title and its padding, at
            // most what is left of the side past the offset (at both ends
            // when centered).
            readonly property real length: Math.min(title.implicitWidth, tab.sideLength - (tab.centered ? 2 : 1) * tab.offset)
            // Where the tab starts along its side, from the window's corner.
            readonly property real along: tab.centered ? (tab.sideLength - tab.length) / 2
              : tab.fromEnd ? tab.sideLength - tab.offset - tab.length
              : tab.offset

            x: tab.side === "left" ? tab.outerX - tab.thickness
              : tab.side === "right" ? tab.outerX + tab.outerWidth
              : tab.outerX + tab.along
            y: tab.side === "top" ? tab.outerY - tab.thickness
              : tab.side === "bottom" ? tab.outerY + tab.outerHeight
              : tab.outerY + tab.along
            width: tab.turned ? tab.thickness : tab.length
            height: tab.turned ? tab.length : tab.thickness
            // The window's opacity (when focused or not, or its app's own),
            // which the tab fades by.
            readonly property real windowOpacity: HyprlandWindows.opacityOf(tab.modelData.class, tab.focused)

            // The tab lying along an edge, the window below it (above it on
            // the bottom side); turned a quarter clockwise on the right side
            // (the window then on its left, the title read downwards) and
            // counter-clockwise on the left (the title read upwards).
            Item {
              id: body

              // Whether the window is above the tab instead of below.
              readonly property bool windowAbove: tab.side === "bottom"

              x: (tab.width - body.width) / 2
              y: (tab.height - body.height) / 2
              width: tab.length
              height: tab.thickness
              rotation: tab.side === "right" ? 90 : tab.side === "left" ? -90 : 0

              // Filled like the window: the pill color, the background the
              // theme gives the apps' windows (matugen's GTK and Qt
              // templates) as to the shell's panels, and blurred behind like the
              // shell's surfaces; edged with the window's border. The fill
              // and the curved joins fade together, as one layer, by the
              // window's opacity: faded apart, the antialiased edges where
              // they meet would let a thin line of what is behind show.
              Item {
                x: -tab.join
                width: body.width + 2 * tab.join
                height: body.height
                opacity: tab.windowOpacity
                layer.enabled: tab.windowOpacity < 1

                Item {
                  x: tab.join
                  width: body.width
                  height: parent.height
                  clip: true

                  Rectangle {
                    width: parent.width
                    // Longer than the tab by the radius and the border on the
                    // window's side, where they reach past the box the tab
                    // takes and are clipped away: the window's own border is
                    // the tab's edge there.
                    height: parent.height + tab.corner + tab.border
                    y: body.windowAbove ? -(tab.corner + tab.border) : 0
                    radius: tab.corner
                    color: Theme.pillColor
                    border.width: tab.border
                    border.color: tab.edge
                  }
                }

                // The curved joins, beside the tab against the window's edge:
                // each hugs the window's edge and the tab's side.
                Fillet {
                  visible: tab.join > 0
                  x: 0
                  y: body.windowAbove ? 0 : body.height - tab.join
                  size: tab.join
                  color: Theme.pillColor
                  mirrorY: !body.windowAbove
                }

                Fillet {
                  visible: tab.join > 0
                  x: tab.join + body.width
                  y: body.windowAbove ? 0 : body.height - tab.join
                  size: tab.join
                  color: Theme.pillColor
                  mirrorX: true
                  mirrorY: !body.windowAbove
                }

                // Under each seam between the tab and a curved join, a strip
                // covering both edges, so no antialiased pixel is left half
                // filled there.
                Repeater {
                  model: tab.join > 0 ? [tab.join, tab.join + body.width] : []

                  Rectangle {
                    required property real modelData

                    x: modelData - 1
                    y: body.windowAbove ? 0 : body.height - tab.join
                    width: 2
                    height: tab.join
                    color: Theme.pillColor
                  }
                }
              }

              Text {
                id: title

                readonly property real padding: Math.max(tab.corner, 8)

                anchors.fill: parent
                leftPadding: title.padding
                rightPadding: title.padding
                // Clear of the border on the outer side.
                topPadding: body.windowAbove ? 0 : tab.border
                bottomPadding: body.windowAbove ? tab.border : 0
                verticalAlignment: Text.AlignVCenter
                text: tab.modelData.title || tab.modelData.class
                elide: Text.ElideRight
                color: Theme.textColor
                opacity: tab.windowOpacity * (tab.focused ? 1 : 0.75)
                font.family: Theme.fontFamily
                font.weight: Theme.fontWeight
                font.pixelSize: Math.round(tab.thickness * 0.6)
              }
            }
          }
        }
      }
    }
  }
}
