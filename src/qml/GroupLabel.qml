// GroupLabel: the small muted heading over a group of list cards, with a fainter count ("已映射 1").
//   GroupLabel { text: "运行中"; count: 2 }
// count < 0 hides the number. Not focusable.
import QtQuick

Item {
    id: root
    property string text: ""
    property int count: -1
    implicitHeight: 24
    implicitWidth: row.implicitWidth
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 7
        Text { text: root.text; color: Theme.textSecondary; opacity: 0.75; font.pixelSize: Theme.fontCaption }
        Text {
            visible: root.count >= 0
            text: root.count
            color: Theme.textFaint
            opacity: 0.6
            font.pixelSize: Theme.fontCaption
        }
    }
}
