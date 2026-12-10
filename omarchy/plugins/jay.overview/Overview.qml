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
//
// A dropped window moves at once and glides into its new card; Hyprland's
// answer only corrects its size afterwards. Thumbnails live for as long as the
// overview is open, one per window, so a move never recreates (and blanks)
// them. "+" makes the workspace after the last one, so it opens on the right,
// and a workspace a drag empties keeps its card until the overview closes.
// hypr/workspaces.lua closes the gaps between workspace numbers; it holds off
// while the overview is open (holdNumbers) so cards don't jump under a drag.
Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  // Off while the overview opens and its first data settles, so nothing glides into place.
  property bool animate: false
  property int selectedIndex: 0
  property var workspaceList: []
  property string listSignature: ""
  // Workspace ids that keep a card while the overview is open, even with no
  // windows: the ones a drag emptied and the ones "+" made.
  property var keptIds: []
  // [window address] = { ws, rect, time }: where a dropped window goes, until Hyprland reports it there.
  property var pending: ({})
  // The window being dragged (a HyprlandToplevel) and the card under it.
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

  readonly property int moveDuration: Style.duration(220)

  // Card geometry: at most four per row, shrunk until every row fits. The
  // width eases to its new size when a card comes or goes.
  readonly property int gap: Style.space(28)
  readonly property int labelHeight: Style.font.title + Style.space(14)
  readonly property int columns: Math.max(1, Math.min(workspaceList.length, 4))
  readonly property int rows: Math.max(1, Math.ceil(workspaceList.length / columns))
  readonly property real fittedCardWidth: {
    var byWidth = (panel.width * 0.9 - gap * (columns - 1)) / columns
    var byHeight = ((panel.height * 0.85 - gap * (rows - 1)) / rows - labelHeight) * (monW / monH)
    return Math.max(Style.space(120), Math.min(byWidth, byHeight, panel.width * 0.3))
  }
  property real cardWidth: fittedCardWidth
  Behavior on cardWidth {
    enabled: root.animate
    NumberAnimation { duration: root.moveDuration; easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }
  readonly property real cardHeight: cardWidth * monH / monW
  readonly property real cardScale: cardWidth / monW
  readonly property real cellWidth: cardWidth + gap
  readonly property real cellHeight: cardHeight + labelHeight + gap

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // A card's top-left corner in `board`.
  function cardX(index) { return (index % root.columns) * root.cellWidth }
  function cardY(index) { return Math.floor(index / root.columns) * root.cellHeight }

  // The card index under a point of `board`, or -1.
  function cardIndexAt(x, y) {
    if (x < 0 || y < 0) return -1
    var column = Math.floor(x / root.cellWidth)
    var row = Math.floor(y / root.cellHeight)
    if (column >= root.columns || x - column * root.cellWidth > root.cardWidth) return -1
    if (y - row * root.cellHeight > root.cardHeight + root.labelHeight) return -1
    var index = row * root.columns + column
    return index < root.workspaceList.length ? index : -1
  }

  function indexOfWorkspace(id, list) {
    for (var i = 0; i < list.length; i++) {
      if (!list[i].isNew && list[i].id === id) return i
    }
    return -1
  }

  // The workspace a window shows on: where it was dropped, until Hyprland agrees.
  function workspaceOf(toplevel, pending) {
    var move = pending[root.addressOf(toplevel)]
    if (move) return move.ws
    return toplevel.workspace ? toplevel.workspace.id : -1
  }

  function rectOf(ipc) {
    if (!ipc || !ipc.at || !ipc.size) return null
    return {
      x: Number(ipc.at[0]) || 0,
      y: Number(ipc.at[1]) || 0,
      w: Math.max(1, Number(ipc.size[0]) || 1),
      h: Math.max(1, Number(ipc.size[1]) || 1)
    }
  }

  function windowCount(id, pending) {
    var count = 0
    var values = Hyprland.toplevels.values
    for (var i = 0; i < values.length; i++) {
      if (root.workspaceOf(values[i], pending) === id && root.rectOf(values[i].lastIpcObject)) count++
    }
    return count
  }

  function rebuild(selectActive) {
    var previous = root.workspaceList[root.selectedIndex]
    var mon = Hyprland.focusedMonitor
    var ids = {}
    var elsewhere = {}
    var list = []
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      var ws = values[i]
      if (ws.id < 1) continue
      if (mon && ws.monitor && ws.monitor.name !== mon.name) {
        elsewhere[ws.id] = true
        continue
      }
      ids[ws.id] = true
      list.push({ id: ws.id, name: String(ws.name || ws.id), isNew: false })
    }
    for (var k = 0; k < root.keptIds.length; k++) {
      var kept = root.keptIds[k]
      if (ids[kept] || elsewhere[kept]) continue
      ids[kept] = true
      list.push({ id: kept, name: String(kept), isNew: false })
    }
    list.sort(function(a, b) { return a.id - b.id })
    list.push({ id: -1, name: "", isNew: true })

    // A new list remakes every card, so only swap it in when a card changed.
    var signature = list.map(function(entry) { return entry.id + ":" + entry.name }).join(",")
    if (signature !== root.listSignature) {
      root.listSignature = signature
      root.workspaceList = list
    }

    var index = -1
    if (selectActive) index = root.indexOfWorkspace(root.activeId, list)
    else if (previous && previous.isNew) index = list.length - 1
    else if (previous) index = root.indexOfWorkspace(previous.id, list)
    if (index >= 0) root.selectedIndex = index
    else if (root.selectedIndex >= list.length) root.selectedIndex = list.length - 1
  }

  // The id after the last workspace on this monitor that no monitor uses, so a
  // new workspace opens on the right rather than in the first free gap.
  function newWorkspaceId() {
    var used = {}
    var last = 0
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) used[values[i].id] = true
    for (var j = 0; j < root.workspaceList.length; j++) {
      var entry = root.workspaceList[j]
      if (!entry.isNew) {
        used[entry.id] = true
        last = Math.max(last, entry.id)
      }
    }
    var id = last + 1
    while (used[id]) id++
    return id
  }

  function keep(id) {
    if (id < 1 || root.keptIds.indexOf(id) >= 0) return
    root.keptIds = root.keptIds.concat([id])
  }

  function open(payloadJson) {
    root.animate = false
    root.keptIds = []
    root.pending = ({})
    Hyprland.refreshMonitors()
    Hyprland.refreshWorkspaces()
    Hyprland.refreshToplevels()
    root.rebuild(true)
    root.opened = true
    root.holdNumbers(true)
    settleTimer.restart()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
    root.animate = false
    root.holdNumbers(false)
  }

  // Tell hypr/workspaces.lua to hold the workspace numbers, or to close the gaps.
  property bool numbersHeld: false
  function holdNumbers(on) {
    if (root.numbersHeld === on) return
    root.numbersHeld = on
    Hyprland.dispatch("jay_workspaces.hold(" + on + ")")
  }
  Component.onDestruction: root.holdNumbers(false)

  function dismiss() {
    root.close()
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
    var id = entry.isNew ? root.newWorkspaceId() : entry.id
    // Before the gaps close, while the number still names this workspace.
    Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })")
    root.dismiss()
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

  // Where a tiled window will sit alone on a new workspace: the area the
  // tiled windows of its old workspace fill together.
  function tiledArea(workspaceId) {
    var area = null
    var values = Hyprland.toplevels.values
    for (var i = 0; i < values.length; i++) {
      var toplevel = values[i]
      if (!toplevel.workspace || toplevel.workspace.id !== workspaceId) continue
      var ipc = toplevel.lastIpcObject
      var rect = root.rectOf(ipc)
      if (!rect || ipc.floating) continue
      if (!area) {
        area = { x: rect.x, y: rect.y, right: rect.x + rect.w, bottom: rect.y + rect.h }
        continue
      }
      area.x = Math.min(area.x, rect.x)
      area.y = Math.min(area.y, rect.y)
      area.right = Math.max(area.right, rect.x + rect.w)
      area.bottom = Math.max(area.bottom, rect.y + rect.h)
    }
    return area ? { x: area.x, y: area.y, w: area.right - area.x, h: area.bottom - area.y } : null
  }

  // Move a window to the workspace of a card without leaving the overview; the
  // "+" card makes a workspace after the last one. Returns whether it moved.
  function moveWindowTo(toplevel, index) {
    var entry = root.workspaceList[index]
    var address = root.addressOf(toplevel)
    if (!entry || !address) return false
    var from = root.workspaceOf(toplevel, root.pending)
    if (!entry.isNew && entry.id === from) return false

    var ipc = toplevel.lastIpcObject
    var rect = root.rectOf(ipc)
    var ws = entry.id
    if (entry.isNew) {
      ws = root.newWorkspaceId()
      if (rect && !ipc.floating) rect = root.tiledArea(from) || rect
    }

    // The new card first, then the window, so the window glides straight into it.
    root.keep(from)
    root.keep(ws)
    root.rebuild(false)
    var moves = Object.assign({}, root.pending)
    moves[address] = { ws: ws, rect: rect, time: Date.now() }
    root.pending = moves
    var target = root.indexOfWorkspace(ws, root.workspaceList)
    if (target >= 0) root.selectedIndex = target

    Hyprland.dispatch("hl.dsp.window.move({ workspace = \"" + ws + "\", follow = false, window = \"address:" + address + "\" })")
    refreshTimer.restart()
    return true
  }

  // Drop a pending move once Hyprland reports the window on its new
  // workspace, with a size from there; give up on one Hyprland never confirms.
  function settle(toplevel) {
    var address = root.addressOf(toplevel)
    var move = root.pending[address]
    if (!move) return
    var ipc = toplevel.lastIpcObject
    var arrived = toplevel.workspace && toplevel.workspace.id === move.ws
      && ipc && ipc.workspace && Number(ipc.workspace.id) === move.ws
    if (!arrived && Date.now() - move.time < 2000) return
    var moves = Object.assign({}, root.pending)
    delete moves[address]
    root.pending = moves
  }

  function moveSelection(delta) {
    var count = root.workspaceList.length
    if (count === 0) return
    root.selectedIndex = Math.max(0, Math.min(count - 1, root.selectedIndex + delta))
  }

  Timer {
    id: settleTimer
    interval: 250
    repeat: false
    onTriggered: root.animate = root.opened
  }

  // Follow windows opening, closing and moving while the overview is up.
  Timer {
    id: refreshTimer
    interval: 60
    repeat: false
    onTriggered: {
      Hyprland.refreshWorkspaces()
      Hyprland.refreshToplevels()
      var values = Hyprland.toplevels.values
      for (var i = 0; i < values.length; i++) root.settle(values[i])
      root.rebuild(false)
    }
  }

  Connections {
    target: Hyprland
    enabled: root.opened
    function onRawEvent(event) { refreshTimer.restart() }
  }

  PointerMoveGate {
    id: pointerGate
    referenceItem: board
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
          var index = root.indexOfWorkspace(id, root.workspaceList)
          if (index >= 0) root.goTo(index)
          else return
        } else {
          return
        }
        event.accepted = true
      }
    }

    // The cards, laid out by cardX/cardY, with every window thumbnail above them.
    Item {
      id: board
      anchors.centerIn: parent
      width: root.columns * root.cellWidth - root.gap
      height: root.rows * root.cellHeight - root.gap

      Repeater {
        model: root.workspaceList

        delegate: Item {
          id: card
          required property var modelData
          required property int index

          readonly property var entry: modelData
          readonly property bool hasCursor: index === root.selectedIndex
          readonly property bool isCurrent: !entry.isNew && entry.id === root.activeId

          x: root.cardX(index)
          y: root.cardY(index)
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

      // One thumbnail per window for as long as the overview is open. Each
      // sits on its workspace's card and glides to its new place whenever its
      // card or size changes; a dragged one follows the pointer.
      Item {
        id: thumbLayer
        anchors.fill: parent

        Repeater {
          model: root.opened ? Hyprland.toplevels : null

          delegate: Item {
            id: thumb
            required property var modelData

            readonly property var toplevel: modelData
            readonly property var ipc: toplevel.lastIpcObject
            readonly property var pendingMove: root.pending[root.addressOf(toplevel)]
            readonly property int workspaceId: root.workspaceOf(toplevel, root.pending)
            readonly property int cardIndex: root.indexOfWorkspace(workspaceId, root.workspaceList)
            readonly property var rect: pendingMove && pendingMove.rect ? pendingMove.rect : root.rectOf(ipc)
            readonly property bool floating: !!(ipc && ipc.floating)
            readonly property int history: ipc ? Number(ipc.focusHistoryID) || 0 : 0
            readonly property string appClass: ipc ? String(ipc.class || "").slice(0, 80) : ""
            // Changes when the window lands on another card or gets another size.
            readonly property string place: cardIndex + ":" + (rect ? [rect.x, rect.y, rect.w, rect.h].join(",") : "")

            // Where it belongs, in board coordinates.
            readonly property real targetX: rect ? root.cardX(cardIndex) + (rect.x - root.monX) * root.cardScale : 0
            readonly property real targetY: rect ? root.cardY(cardIndex) + (rect.y - root.monY) * root.cardScale : 0
            readonly property real targetW: rect ? rect.w * root.cardScale : 0
            readonly property real targetH: rect ? rect.h * root.cardScale : 0

            // A glide runs t from 0 to 1, from the from* geometry to the
            // target, which follows the cards as they resize.
            property real t: 1
            property real fromX: 0
            property real fromY: 0
            property real fromW: 0
            property real fromH: 0
            property bool dragging: false
            property real dragX: 0
            property real dragY: 0
            property real dragW: 0
            property real dragH: 0
            // The last frame, shown while a capture Hyprland ended starts again.
            property url frozenUrl: ""
            property bool recapturing: false
            property int captureRetries: 0

            visible: cardIndex >= 0 && rect !== null
            x: dragging ? dragX : fromX + (targetX - fromX) * t
            y: dragging ? dragY : fromY + (targetY - fromY) * t
            width: dragging ? dragW : fromW + (targetW - fromW) * t
            height: dragging ? dragH : fromH + (targetH - fromH) * t
            // Floating above tiled, most recently focused on top, a dragged window above all.
            z: dragging ? 100000 : (floating ? 10000 : 0) + 1000 - history

            function glide() {
              if (!root.animate || !thumb.visible) {
                glideAnimation.stop()
                thumb.t = 1
                return
              }
              thumb.fromX = thumb.x
              thumb.fromY = thumb.y
              thumb.fromW = thumb.width
              thumb.fromH = thumb.height
              thumb.t = 0
              glideAnimation.restart()
            }

            onPlaceChanged: glide()
            onIpcChanged: root.settle(toplevel)
            // Keep the picture before the move ends the capture.
            onPendingMoveChanged: {
              if (pendingMove && shot.hasContent)
                shot.grabToImage(function(result) { thumb.frozenUrl = result.url })
            }

            Connections {
              target: thumb.toplevel
              function onWorkspaceChanged() { root.settle(thumb.toplevel) }
            }

            NumberAnimation {
              id: glideAnimation
              target: thumb
              property: "t"
              from: 0
              to: 1
              duration: root.moveDuration
              easing.type: Easing.Bezier
              easing.bezierCurve: Style.easeOut
            }

            Rectangle {
              anchors.fill: parent
              color: Qt.alpha(root.foreground, 0.08)
              border.width: 1
              border.color: Qt.alpha(root.border, 0.4)
              visible: !shot.hasContent && frozen.status !== Image.Ready

              Text {
                anchors.centerIn: parent
                width: parent.width - Style.space(8)
                textFormat: Text.PlainText
                text: thumb.appClass
                color: root.foreground
                opacity: 0.7
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                font.family: root.fontFamily
                font.pixelSize: Style.font.body
              }
            }

            // Hyprland ends a window's capture when the window changes workspace.
            // The last frame stays up while a new capture starts.
            Image {
              id: frozen
              anchors.fill: parent
              source: thumb.frozenUrl
              visible: !shot.hasContent && status === Image.Ready
              cache: false
            }

            ScreencopyView {
              id: shot
              anchors.fill: parent
              captureSource: thumb.visible && !thumb.recapturing ? thumb.toplevel.wayland : null
              live: thumb.visible
              paintCursor: false
              onHasContentChanged: {
                if (hasContent) {
                  thumb.captureRetries = 0
                  thumb.frozenUrl = ""
                } else if (thumb.visible && !thumb.recapturing && thumb.captureRetries < 5) {
                  thumb.captureRetries++
                  recaptureTimer.restart()
                }
              }
            }

            Timer {
              id: recaptureTimer
              interval: 100
              repeat: false
              onTriggered: {
                thumb.recapturing = true
                thumb.recapturing = false
              }
            }

            Rectangle {
              anchors.fill: parent
              color: "transparent"
              border.width: Math.max(2, Style.space(2))
              border.color: root.accent
              visible: windowArea.containsMouse || thumb.dragging
            }

            MouseArea {
              id: windowArea
              anchors.fill: parent
              hoverEnabled: true
              preventStealing: true
              cursorShape: thumb.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

              property real pressX: 0
              property real pressY: 0
              // Set by a drag, so the click that ends it doesn't focus the window.
              property bool dragged: false

              function endDrag() {
                // Glide from where the pointer let go: to the new card, or back.
                thumb.glide()
                thumb.dragging = false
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
                  if (pointerGate.moved(windowArea, mouse)) root.selectedIndex = thumb.cardIndex
                  return
                }
                var point = windowArea.mapToItem(board, mouse.x, mouse.y)
                if (!thumb.dragging) {
                  if (Math.hypot(mouse.x - pressX, mouse.y - pressY) < Style.space(6)) return
                  glideAnimation.stop()
                  thumb.dragW = thumb.width
                  thumb.dragH = thumb.height
                  thumb.dragging = true
                  dragged = true
                  root.dragWindow = thumb.toplevel
                }
                thumb.dragX = point.x - pressX
                thumb.dragY = point.y - pressY
                root.dropIndex = root.cardIndexAt(point.x, point.y)
                if (root.dropIndex >= 0) root.selectedIndex = root.dropIndex
              }
              onReleased: function(mouse) {
                if (!thumb.dragging) return
                if (root.dropIndex >= 0) root.moveWindowTo(thumb.toplevel, root.dropIndex)
                endDrag()
              }
              onCanceled: {
                if (thumb.dragging) endDrag()
              }
              onClicked: {
                if (!dragged) root.focusWindow(thumb.toplevel)
              }
            }
          }
        }
      }
    }

    // Window count of the workspace under the cursor, Mission Control style.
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
        var count = root.windowCount(entry.id, root.pending)
        return strings.tn("windows", count).arg(Commons.I18n.formatNumber(count))
      }
    }
  }
}
