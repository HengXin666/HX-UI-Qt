// TerminalPanel: the chrome of a docked terminal under a conversation or editor: a rounded panel with a header
// chip (status dot, icon, session name), trailing header actions, and the terminal view as its content.
// It draws no terminal itself; put a real terminal widget or, in demos, a mono Text in it.
//   TerminalPanel {
//       title: "codespace"; icon: "command"; running: false
//       actions: [ { icon: "circle-plus", tip: "新终端" }, { icon: "columns-2", tip: "分屏" } ]
//       onActionTriggered: i => ...
//       Text { textFormat: Text.StyledText; font.family: Theme.fontMono; text: log }
//   }
// Keyboard: each header action is a focusable IconButton.
import QtQuick

Rectangle {
    id: root
    property string title: ""
    property string icon: "square-terminal"
    property bool running: false            // the chip's dot: success while a process runs, faint when idle
    property var actions: []                // [{ icon, tip }]
    default property alias content: body.data
    property int headerHeight: 38
    signal actionTriggered(int index)

    radius: Theme.radiusXl
    color: Theme.background
    border.width: 1
    border.color: Theme.border

    Rectangle {
        id: chip
        x: 7; y: 6
        height: 24
        width: chipRow.implicitWidth + 20
        radius: Theme.radiusMd
        color: Theme.muted
        Row {
            id: chipRow
            anchors.verticalCenter: parent.verticalCenter
            x: 8
            spacing: 6
            Rectangle {
                width: 6; height: 6; radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: root.running ? Theme.success : Theme.textFaint
            }
            Icon { anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 14; color: Theme.textPrimary }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontSmall
            }
        }
    }
    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: chip.verticalCenter }
        spacing: 2
        Repeater {
            model: root.actions
            delegate: IconButton {
                required property var modelData
                required property int index
                iconName: modelData.icon
                tip: modelData.tip || ""
                size: 24
                iconSize: 14
                onClicked: root.actionTriggered(index)
            }
        }
    }
    Item {
        id: body
        anchors { fill: parent; topMargin: root.headerHeight + 4; leftMargin: 9; rightMargin: 9; bottomMargin: 8 }
        clip: true
    }
}
