// StatusDots: a short status line of coloured dots with counts ("● 53 运行中 · ● 1 已映射").
//   StatusDots { items: [ { color: Theme.success, text: "53 运行中" }, { color: Theme.brand, text: "1 已映射" } ] }
// Not focusable; give the surrounding panel an Accessible.description if the counts matter.
import QtQuick

Row {
    id: root
    property var items: []
    property int textSize: 11
    spacing: Theme.space3
    Repeater {
        model: root.items
        delegate: Row {
            required property var modelData
            spacing: 6
            Rectangle {
                width: 5; height: 5; radius: 2.5
                anchors.verticalCenter: parent.verticalCenter
                color: modelData.color
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.text
                color: Theme.textSecondary
                font.pixelSize: root.textSize
            }
        }
    }
}
