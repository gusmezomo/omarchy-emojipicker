import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "EmojiSearch.js" as EmojiSearch
import "Recents.js" as Recents

Item {
  id: root

  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null

  property bool opened: false
  property string filterText: ""
  property int selectedIndex: 0
  property bool cursorActive: false
  property var emojis: []
  property bool emojisLoaded: false
  property var filteredEmojis: []

  // Recently used emojis sit above the full grid until a search starts.
  // selectedIndex runs through the recents first, then filteredEmojis.
  property int recentRows: 2
  readonly property int maxHistory: 60
  property var history: []
  property var recentEmojis: []
  readonly property var gate: pointerGate
  readonly property int recentCount: recentEmojis.length
  readonly property int totalCount: recentCount + filteredEmojis.length
  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy-emojipicker"

  // Shares the [menu] surface tokens — themes that style the menu also
  // style emojis. Selected-cell colors composed in the
  // singleton so consumers drop them straight into Rectangle bindings.
  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding
  property int headerHeight: Math.max(Style.space(34), Style.font.title + Style.spacing.controlPaddingY * 2)
  property int contentSpacing: Style.spacing.md
  property int cardWidth: Math.min(Style.space(400), panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(Style.space(500), panel.height - Style.gapsOut * 2)

  property int cellWidth: Math.max(Style.space(44), Style.font.display + Style.spacing.md)
  property int cellHeight: Math.max(Style.space(44), Style.font.display + Style.spacing.md)
  property int columns: Math.max(1, Math.floor((cardWidth - contentMargin * 2) / cellWidth))

  function open(payloadJson) {
    root.opened = true
    root.filterText = ""
    root.selectedIndex = 0
    root.cursorActive = true
    root.rebuildDisplay()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "omarchy.emojis")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function loadEmojis(raw) {
    root.emojis = EmojiSearch.parseEmojis(raw)
    root.emojisLoaded = true
    if (root.opened) root.rebuildDisplay()
  }

  // The window has no size until it is mapped, so the first open counts one
  // column; fill the recent rows once the real width is known.
  onColumnsChanged: if (root.opened) root.rebuildDisplay()

  function loadHistory(raw) {
    root.history = Recents.parse(raw, root.maxHistory)
    if (root.opened) root.rebuildDisplay()
  }

  function rebuildDisplay() {
    pointerGate.reset()
    root.recentEmojis = EmojiSearch.normalizedQuery(root.filterText)
      ? [] : Recents.resolve(root.history, root.emojis, root.recentRows * root.columns)
    root.filteredEmojis = EmojiSearch.filterEmojis(root.emojis, root.filterText, 1000)
    selectedIndex = Math.max(0, Math.min(selectedIndex, totalCount - 1))
    cursorActive = totalCount > 0
    Qt.callLater(root.showSelected)
  }

  function showSelected() {
    if (root.totalCount === 0) return
    if (root.selectedIndex < root.recentCount || root.selectedIndex === 0) resultGrid.positionViewAtBeginning()
    else resultGrid.positionViewAtIndex(root.selectedIndex - root.recentCount, GridView.Contain)
  }

  // Moves the cursor with step(index), or brings it back if it was hidden.
  function moveCursor(delta, step) {
    if (totalCount === 0) return
    pointerGate.reset()
    if (!cursorActive) {
      cursorActive = true
      selectedIndex = delta < 0 ? totalCount - 1 : 0
    } else {
      selectedIndex = step(selectedIndex)
    }
    root.showSelected()
  }

  function select(delta) {
    moveCursor(delta, function(index) { return (index + delta + totalCount) % totalCount })
  }

  function selectRow(delta) {
    moveCursor(delta, function(index) { return Recents.moveRow(index, delta, columns, recentCount, totalCount) })
  }

  function selectPage(delta) {
    moveCursor(delta, function(index) {
      var rows = Math.max(1, Math.floor(resultGrid.height / cellHeight))
      for (var i = 0; i < rows; i++) index = Recents.moveRow(index, delta, columns, recentCount, totalCount)
      return index
    })
  }

  function setFilter(nextFilter) {
    root.filterText = nextFilter
    root.selectedIndex = 0
    root.cursorActive = true
    root.rebuildDisplay()
  }

  function pointAt(index) {
    root.cursorActive = true
    root.selectedIndex = index
  }

  function activateIndex(index) {
    if (index < 0 || index >= root.totalCount) return
    root.applySelected((index < root.recentCount ? root.recentEmojis[index] : root.filteredEmojis[index - root.recentCount]).e)
  }

  function applySelected(emoji) {
    if (!emoji) return
    root.history = Recents.record(root.history, emoji, root.maxHistory)
    historyFile.setText(JSON.stringify(root.history) + "\n")
    root.dismiss()
    Quickshell.execDetached([root.omarchyPath + "/bin/omarchy-menu-emoji-insert", emoji])
  }

  PointerMoveGate {
    id: pointerGate
    referenceItem: card
  }

  FileView {
    path: Qt.resolvedUrl("emojis.json").toString().replace(/^file:\/\//, "")
    onLoaded: root.loadEmojis(text())
  }

  FileView {
    id: historyFile
    path: root.stateDir + "/recent.json"
    atomicWrites: true
    printErrors: false
    onLoaded: root.loadHistory(text())
  }

  // Private to the user, like the clipboard history.
  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", "-m", "700", root.stateDir])

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "omarchy-emojis"

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      radius: root.cornerRadius
      anchors.centerIn: parent
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            if (root.filterText) root.setFilter("")
            else root.dismiss()
            event.accepted = true
          } else if (Util.editsFilter(event, root.filterText)) {
            root.setFilter(Util.editedFilter(event, root.filterText))
            event.accepted = true
          } else if (Util.readingKey(event) === Qt.Key_Left) {
            root.select(-1)
            event.accepted = true
          } else if (Util.readingKey(event) === Qt.Key_Right) {
            root.select(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            root.selectRow(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            root.selectRow(1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageUp) {
            root.selectPage(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown) {
            root.selectPage(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.cursorActive) root.activateIndex(root.selectedIndex)
            else if (root.totalCount > 0) root.cursorActive = true
            event.accepted = true
          } else if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
            root.setFilter(root.filterText + event.text)
            event.accepted = true
          }
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: root.contentSpacing

        Rectangle {
          width: parent.width
          height: root.headerHeight
          radius: root.cornerRadius
          color: "transparent"

          Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.filterText || Commons.I18n.t("emojis.search")
            color: root.foreground
            opacity: root.filterText ? 1 : 0.58
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            elide: Text.ElideRight
          }
        }

        Item {
          width: parent.width
          height: parent.height - root.headerHeight - root.contentSpacing

          GridView {
            id: resultGrid
            objectName: "emojiGrid"
            anchors.fill: parent
            model: root.filteredEmojis
            clip: true
            cellWidth: root.cellWidth
            cellHeight: root.cellHeight
            boundsBehavior: Flickable.StopAtBounds

            WheelHandler {
              acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
              target: null
              onWheel: function(event) {
                var delta = event.pixelDelta.y * Style.touchpadScrollFactor || event.angleDelta.y / 120 * root.cellHeight * 3
                if (delta === 0) return
                pointerGate.reset()
                var bottom = resultGrid.originY + Math.max(0, resultGrid.contentHeight - resultGrid.height)
                resultGrid.contentY = Math.max(resultGrid.originY, Math.min(bottom, resultGrid.contentY - delta))
                event.accepted = true
              }
            }

            header: Column {
              width: resultGrid.width
              height: visible ? implicitHeight : 0
              visible: root.recentCount > 0

              SectionLabel {
                text: strings.t("recent")
                color: root.foreground
                font.family: root.fontFamily
              }

              Grid {
                columns: root.columns

                Repeater {
                  model: root.recentEmojis

                  EmojiCell {
                    required property int index
                    required property var modelData

                    width: root.cellWidth
                    height: root.cellHeight
                    radius: root.cornerRadius
                    emoji: modelData.e
                    fontFamily: root.fontFamily
                    cursorColor: root.selectedBackground
                    hasCursor: root.cursorActive && index === root.selectedIndex
                    pointerGate: root.gate
                    onHovered: root.pointAt(index)
                    onActivated: root.activateIndex(index)
                  }
                }
              }

              SectionLabel {
                text: strings.t("all")
                color: root.foreground
                font.family: root.fontFamily
              }
            }

            delegate: EmojiCell {
              required property int index
              required property var modelData
              readonly property int position: root.recentCount + index

              width: root.cellWidth
              height: root.cellHeight
              radius: root.cornerRadius
              emoji: modelData.e
              fontFamily: root.fontFamily
              cursorColor: root.selectedBackground
              hasCursor: root.cursorActive && position === root.selectedIndex
              pointerGate: root.gate
              onHovered: root.pointAt(position)
              onActivated: root.activateIndex(position)
            }
          }

          Column {
            anchors.centerIn: parent
            width: parent.width - 2 * root.contentMargin
            spacing: Style.space(8)
            visible: root.emojisLoaded && root.filteredEmojis.length === 0

            Text {
              text: "󰈉"
              color: root.selectedText
              opacity: 0.8
              font.family: root.fontFamily
              font.pixelSize: Style.font.displayLarge
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }

            Text {
              textFormat: Text.PlainText
              text: Commons.I18n.t("emojis.noMatches").arg(root.filterText)
              color: root.foreground
              opacity: 0.7
              font.family: root.fontFamily
              font.pixelSize: Style.font.title
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
              elide: Text.ElideRight
            }
          }
        }
      }
    }
  }
}
