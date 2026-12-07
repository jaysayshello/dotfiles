import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Mission Control for Hyprland: every workspace on the focused monitor as a
// miniature desktop with live window thumbnails. Click a workspace or a window
// to go there; arrows/hjkl and Return, or a number key, do the same. Drag a
// window onto another workspace, or onto "+" for a new one, to move it there.
Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property int selectedIndex: 0
  property var workspaceList: []
  property int revision: 0
  // The window thumbnail being dragged (a windowsOn entry) and the card under it.
  property var dragWindow: null
  property int dropIndex: -1

  readonly property var monitor: Hyprland.focusedMonitor
  readonly property real monScale: monitor && monitor.scale > 0 ? monitor.scale : 1
  readonly property real monX: monitor ? monitor.x : 0
  readonly property real monY: monitor ? monitor.y : 0
  readonly property real monW: monitor && monitor.width > 0 ? monitor.width / monScale : 1920
  readonly property real monH: monitor && monitor.height > 0 ? monitor.height / monScale : 1080
  readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1

  readonly property color background: Commons.Color.menu.background
  readonly property color foreground: Commons.Color.menu.text
  readonly property color border: Commons.Color.menu.border
  // Nearly opaque, so the desktop behind doesn't compete with the thumbnails.
  readonly property color scrim: Qt.alpha(Commons.Color.menu.background, 0.94)
  readonly property color deskColor: Qt.darker(Qt.alpha(Commons.Color.menu.background, 1), 1.25)
  readonly property color accent: Commons.Color.menu.selectedText
  readonly property string fontFamily: Style.font.menuFamily

  // Card geometry: at most four per row, shrunk until every row fits.
  readonly property int gap: Style.space(28)
  readonly property int labelHeight: Style.font.title + Style.space(14)
  readonly property int columns: Math.max(1, Math.min(workspaceList.length, 4))
  readonly property int rows: Math.max(1, Math.ceil(workspaceList.length / columns))
  readonly property real cardWidth: {
    var byWidth = (panel.width * 0.9 - gap * (columns - 1)) / columns
    var byHeight = ((panel.height * 0.85 - gap * (rows - 1)) / rows - labelHeight) * (monW / monH)
    return Math.max(Style.space(120), Math.min(byWidth, byHeight, panel.width * 0.3))
  }
  readonly property real cardHeight: cardWidth * monH / monW
  readonly property real cardScale: cardWidth / monW

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function rebuild() {
    var mon = Hyprland.focusedMonitor
    var list = []
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      var ws = values[i]
      if (ws.id < 1) continue
      if (mon && ws.monitor && ws.monitor.name !== mon.name) continue
      list.push({ id: ws.id, name: String(ws.name || ws.id), isNew: false })
    }
    list.sort(function(a, b) { return a.id - b.id })
    list.push({ id: -1, name: "", isNew: true })
    root.workspaceList = list
    var current = list.findIndex(function(entry) { return entry.id === root.activeId })
    if (current >= 0) root.selectedIndex = current
    else if (root.selectedIndex >= list.length) root.selectedIndex = list.length - 1
    root.revision++
  }

  // Windows on a workspace, tiled first and floating above, most recently
  // focused last so it paints on top. `revision` makes callers re-read.
  function windowsOn(workspaceId, revision) {
    var out = []
    var values = Hyprland.toplevels.values
    for (var i = 0; i < values.length; i++) {
      var toplevel = values[i]
      if (!toplevel.workspace || toplevel.workspace.id !== workspaceId) continue
      var ipc = toplevel.lastIpcObject
      if (!ipc || !ipc.at || !ipc.size) continue
      out.push({
        toplevel: toplevel,
        x: Number(ipc.at[0]) || 0,
        y: Number(ipc.at[1]) || 0,
        w: Math.max(1, Number(ipc.size[0]) || 1),
        h: Math.max(1, Number(ipc.size[1]) || 1),
        appClass: String(ipc.class || "").slice(0, 80),
        title: String(ipc.title || "").slice(0, 200),
        floating: !!ipc.floating,
        history: Number(ipc.focusHistoryID) || 0
      })
    }
    out.sort(function(a, b) {
      if (a.floating !== b.floating) return a.floating ? 1 : -1
      return b.history - a.history
    })
    return out
  }

  function open(payloadJson) {
    Hyprland.refreshMonitors()
    Hyprland.refreshWorkspaces()
    Hyprland.refreshToplevels()
    root.rebuild()
    root.opened = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "jay.overview")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function goTo(index) {
    var entry = root.workspaceList[index]
    if (!entry) return
    root.dismiss()
    if (entry.isNew) Hyprland.dispatch("hl.dsp.focus({ workspace = \"empty\" })")
    else Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + entry.id + "\" })")
  }

  // "0x…" for a toplevel, or "" when Hyprland gave no usable address.
  function addressOf(toplevel) {
    var address = String(toplevel.address || "").trim()
    if (address && address.indexOf("0x") !== 0) address = "0x" + address
    return /^0x[0-9a-f]+$/i.test(address) ? address : ""
  }

  function focusWindow(toplevel) {
    var address = root.addressOf(toplevel)
    root.dismiss()
    if (!address) {
      if (toplevel.wayland) toplevel.wayland.activate()
      return
    }
    var target = "window = \"address:" + address + "\""
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
    Hyprland.dispatch("hl.dsp.window.alter_zorder({ mode = \"top\", " + target + " })")
  }

  // Move a window to the workspace of a card without leaving the overview;
  // the new workspace card makes an empty workspace for it.
  function moveWindowTo(toplevel, index) {
    var entry = root.workspaceList[index]
    var address = root.addressOf(toplevel)
    if (!entry || !address) return
    if (!entry.isNew && toplevel.workspace && toplevel.workspace.id === entry.id) return
    var workspace = entry.isNew ? "empty" : String(entry.id)
    Hyprland.dispatch("hl.dsp.window.move({ workspace = \"" + workspace + "\", follow = false, window = \"address:" + address + "\" })")
    refreshTimer.restart()
  }

  // The card index under a point of `item`, or -1.
  function cardIndexAt(item, x, y) {
    var point = item.mapToItem(grid, x, y)
    var child = grid.childAt(point.x, point.y)
    return child && child.entry !== undefined ? child.index : -1
  }

  function moveSelection(delta) {
    var count = root.workspaceList.length
    if (count === 0) return
    root.selectedIndex = Math.max(0, Math.min(count - 1, root.selectedIndex + delta))
  }

  // Follow windows opening, closing and moving while the overview is up.
  Timer {
    id: refreshTimer
    interval: 120
    repeat: false
    onTriggered: {
      // A rebuild makes new thumbnails, which would drop the one being dragged.
      if (root.dragWindow) {
        refreshTimer.restart()
        return
      }
      Hyprland.refreshWorkspaces()
      Hyprland.refreshToplevels()
      root.rebuild()
    }
  }

  Connections {
    target: Hyprland
    enabled: root.opened
    function onRawEvent(event) { refreshTimer.restart() }
  }

  PointerMoveGate {
    id: pointerGate
    referenceItem: grid
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "jay-overview"

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    Item {
      id: keyCatcher
      anchors.fill: parent
      focus: true

      Keys.priority: Keys.BeforeItem
      Keys.onPressed: function(event) {
        var key = Util.readingKey(event, true)
        if (event.key === Qt.Key_Escape) {
          root.dismiss()
        } else if (key === Qt.Key_Left) {
          root.moveSelection(-1)
        } else if (key === Qt.Key_Right) {
          root.moveSelection(1)
        } else if (event.key === Qt.Key_Up || event.text === "k") {
          root.moveSelection(-root.columns)
        } else if (event.key === Qt.Key_Down || event.text === "j") {
          root.moveSelection(root.columns)
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
          root.goTo(root.selectedIndex)
        } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
          var id = event.key - Qt.Key_0
          var index = root.workspaceList.findIndex(function(entry) { return entry.id === id })
          if (index >= 0) root.goTo(index)
          else return
        } else {
          return
        }
        event.accepted = true
      }
    }

    Grid {
      id: grid
      anchors.centerIn: parent
      columns: root.columns
      spacing: root.gap

      Repeater {
        model: root.workspaceList

        delegate: Item {
          id: card
          required property var modelData
          required property int index

          readonly property var entry: modelData
          readonly property bool hasCursor: index === root.selectedIndex
          readonly property bool isCurrent: !entry.isNew && entry.id === root.activeId
          readonly property var windows: entry.isNew ? [] : root.windowsOn(entry.id, root.revision)

          width: root.cardWidth
          height: root.cardHeight + root.labelHeight

          Rectangle {
            id: desk
            width: root.cardWidth
            height: root.cardHeight
            radius: Style.cornerRadius
            color: card.entry.isNew ? "transparent" : root.deskColor
            border.width: card.hasCursor ? Math.max(2, Style.space(3)) : Math.max(1, Style.space(1))
            border.color: card.hasCursor ? root.accent : Qt.alpha(root.border, card.isCurrent ? 0.9 : 0.35)
            clip: true

            // Behind the windows: a click on empty desk goes to the workspace.
            MouseArea {
              id: deskArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onPositionChanged: function(mouse) {
                if (pointerGate.moved(deskArea, mouse)) root.selectedIndex = card.index
              }
              onClicked: root.goTo(card.index)
            }

            Text {
              visible: card.entry.isNew
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "+"
              color: root.foreground
              opacity: card.hasCursor ? 0.9 : 0.5
              font.family: root.fontFamily
              font.pixelSize: Style.font.displayLarge
            }

            Repeater {
              model: card.windows

              delegate: Item {
                id: thumb
                required property var modelData

                x: (modelData.x - root.monX) * root.cardScale
                y: (modelData.y - root.monY) * root.cardScale
                width: modelData.w * root.cardScale
                height: modelData.h * root.cardScale
                opacity: root.dragWindow && root.dragWindow.toplevel === modelData.toplevel ? 0.35 : 1

                Rectangle {
                  anchors.fill: parent
                  color: Qt.alpha(root.foreground, 0.08)
                  border.width: 1
                  border.color: Qt.alpha(root.border, 0.4)
                  visible: !shot.hasContent

                  Text {
                    anchors.centerIn: parent
                    width: parent.width - Style.space(8)
                    textFormat: Text.PlainText
                    text: thumb.modelData.appClass
                    color: root.foreground
                    opacity: 0.7
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.body
                  }
                }

                ScreencopyView {
                  id: shot
                  anchors.fill: parent
                  captureSource: root.opened ? thumb.modelData.toplevel.wayland : null
                  live: root.opened
                  paintCursor: false
                }

                Rectangle {
                  anchors.fill: parent
                  color: "transparent"
                  border.width: Math.max(2, Style.space(2))
                  border.color: root.accent
                  visible: windowArea.containsMouse
                }

                MouseArea {
                  id: windowArea
                  anchors.fill: parent
                  hoverEnabled: true
                  preventStealing: true
                  cursorShape: root.dragWindow ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                  property real pressX: 0
                  property real pressY: 0
                  property bool dragged: false

                  function endDrag() {
                    root.dragWindow = null
                    root.dropIndex = -1
                  }

                  onPressed: function(mouse) {
                    pressX = mouse.x
                    pressY = mouse.y
                    dragged = false
                  }
                  onPositionChanged: function(mouse) {
                    if (!pressed) {
                      if (pointerGate.moved(windowArea, mouse)) root.selectedIndex = card.index
                      return
                    }
                    if (!dragged) {
                      if (Math.hypot(mouse.x - pressX, mouse.y - pressY) < Style.space(6)) return
                      dragged = true
                      dragProxy.width = thumb.width
                      dragProxy.height = thumb.height
                      dragProxy.grabX = pressX
                      dragProxy.grabY = pressY
                      root.dragWindow = thumb.modelData
                    }
                    var point = windowArea.mapToItem(dragLayer, mouse.x, mouse.y)
                    dragProxy.x = point.x - dragProxy.grabX
                    dragProxy.y = point.y - dragProxy.grabY
                    root.dropIndex = root.cardIndexAt(windowArea, mouse.x, mouse.y)
                    if (root.dropIndex >= 0) root.selectedIndex = root.dropIndex
                  }
                  onReleased: function(mouse) {
                    if (!dragged) return
                    if (root.dropIndex >= 0) root.moveWindowTo(thumb.modelData.toplevel, root.dropIndex)
                    endDrag()
                  }
                  onCanceled: {
                    dragged = false
                    endDrag()
                  }
                  onClicked: {
                    if (!dragged) root.focusWindow(thumb.modelData.toplevel)
                  }
                }
              }
            }

            // Shows where a dragged window will go.
            Rectangle {
              anchors.fill: parent
              radius: parent.radius
              color: Qt.alpha(root.accent, 0.15)
              visible: root.dragWindow !== null && root.dropIndex === card.index
            }
          }

          Text {
            anchors.top: desk.bottom
            anchors.topMargin: Style.space(8)
            anchors.horizontalCenter: desk.horizontalCenter
            width: desk.width
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: card.entry.isNew ? strings.t("newWorkspace") : strings.t("workspace").arg(card.entry.name)
            color: card.hasCursor || card.isCurrent ? root.accent : root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            font.bold: card.isCurrent
          }
        }
      }
    }

    // The dragged window follows the pointer above every card, unclipped.
    Item {
      id: dragLayer
      anchors.fill: parent

      Item {
        id: dragProxy
        property real grabX: 0
        property real grabY: 0
        visible: root.dragWindow !== null
        z: 1

        Rectangle {
          anchors.fill: parent
          color: Qt.alpha(root.foreground, 0.08)
          visible: !proxyShot.hasContent
        }

        ScreencopyView {
          id: proxyShot
          anchors.fill: parent
          captureSource: root.dragWindow ? root.dragWindow.toplevel.wayland : null
          live: root.dragWindow !== null
          paintCursor: false
        }

        Rectangle {
          anchors.fill: parent
          color: "transparent"
          border.width: Math.max(2, Style.space(2))
          border.color: root.accent
        }
      }
    }

    // Window title of whatever the pointer is over, Mission Control style.
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.space(48)
      textFormat: Text.PlainText
      color: root.foreground
      opacity: 0.8
      font.family: root.fontFamily
      font.pixelSize: Style.font.heading
      text: {
        var entry = root.workspaceList[root.selectedIndex]
        if (!entry || entry.isNew) return ""
        return strings.tn("windows", root.windowsOn(entry.id, root.revision).length)
          .arg(Commons.I18n.formatNumber(root.windowsOn(entry.id, root.revision).length))
      }
    }
  }
}
