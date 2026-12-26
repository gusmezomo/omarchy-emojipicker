import QtQuick
import qs.Commons

Rectangle {
  id: cell

  property string emoji: ""
  property bool hasCursor: false
  property color cursorColor: "transparent"
  property string fontFamily: ""
  property var pointerGate: null

  signal hovered()
  signal activated()

  color: hasCursor ? cursorColor : "transparent"

  Text {
    textFormat: Text.PlainText
    text: cell.emoji
    font.family: cell.fontFamily
    font.pixelSize: Style.font.display
    anchors.centerIn: parent
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onPositionChanged: function(mouse) {
      if (cell.pointerGate.moved(mouseArea, mouse)) cell.hovered()
    }
    onClicked: cell.activated()
  }
}
