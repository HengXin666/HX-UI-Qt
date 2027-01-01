// ChatMessage: one assistant (or user) turn in a conversation column: a small square avatar tile, the sender name,
// a faint timestamp, then the body (any items, stacked). Measured on Open Vetta: 22 px tile, 14 px name, 11 px time.
//   ChatMessage {
//       name: "Vetta"; time: "16:18:41"; avatarIcon: "bot"
//       DisclosureRow { text: "收起1个步骤"; chevron: "down" }
//       ChatText { text: "已将 5173 到 5177 端口上运行的进程全部清理完毕:" }
//   }
// The header is not interactive; keyboard focus goes to the body's own controls.
import QtQuick

Column {
    id: root
    property string name: ""
    property string time: ""
    property string avatarIcon: ""          // Lucide name drawn on the accent tile; "" shows the name's initial
    property color avatarColor: Theme.accentFill
    default property alias body: bodyCol.data
    property int headerHeight: 30
    spacing: Theme.space1

    Item {
        width: root.width
        height: root.headerHeight
        Rectangle {
            id: tile
            width: 22; height: 22
            radius: Theme.radiusSm
            anchors.verticalCenter: parent.verticalCenter
            color: root.avatarColor
            // the "••" face when there is no icon: two eyes on the tile
            Row {
                visible: root.avatarIcon === "face"
                anchors.centerIn: parent
                spacing: 4
                Repeater { model: 2; Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.onSolid } }
            }
            Icon {
                visible: root.avatarIcon !== "" && root.avatarIcon !== "face"
                anchors.centerIn: parent
                name: visible ? root.avatarIcon : ""
                size: 14
                color: Theme.onSolid
            }
            Text {
                visible: root.avatarIcon === ""
                anchors.centerIn: parent
                text: root.name.length ? root.name[0] : ""
                color: Theme.onSolid
                font.pixelSize: Theme.fontCaption
                font.weight: Font.DemiBold
            }
        }
        Text {
            id: nameText
            anchors.left: tile.right
            anchors.leftMargin: Theme.space2
            anchors.verticalCenter: parent.verticalCenter
            text: root.name
            color: Theme.textPrimary
            font.pixelSize: Theme.fontBody
            font.weight: Font.Medium
        }
        Text {
            anchors.left: nameText.right
            anchors.leftMargin: Theme.space2
            anchors.baseline: nameText.baseline
            text: root.time
            color: Theme.textFaint
            opacity: 0.6
            font.pixelSize: 11
        }
    }
    Column {
        id: bodyCol
        width: root.width
        spacing: 0
    }
}
