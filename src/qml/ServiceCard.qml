// ServiceCard: one list card for a running service or port: a mono badge (solid accent when mapped, a quiet
// fill otherwise), the name, an optional small icon, a faint time on the right, and an optional second line
// (the command path, mono, elided). Chosen cards get a 1.5 px accent outline and may show a status chip
// ("● localhost:5173"); hovered cards lift to the hover fill and show the accent action ("↗ 映射").
// Measured on Open Vetta: 41 px one-line / 57 px two-line cards, radius 10, badge 12 px in.
//   ServiceCard {
//       badge: "5173"; title: "node"; titleIcon: "globe"; meta: "1分钟前"
//       subtitle: "node /home/admin123/Documents/codespace/node_modules/.bin/vite"
//       mapped: true; selected: true; chipText: "localhost:5173"
//       actionText: "映射"; actionIcon: "arrow-up-right"; trailingIcon: "circle-dot"
//       onClicked: select(); onActionTriggered: map()
//   }
// Keyboard: Tab focuses the card (focus ring), Space / Enter clicks it. The action appears on hover or focus.
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property string badge: ""
    property var contextMenu: null // a Menu on right click / Menu key
    ContextMenuArea { anchors.fill: parent; menu: root.contextMenu }
    property string title: ""
    property string titleIcon: ""
    property string meta: ""
    property string subtitle: ""
    property bool mapped: false
    property bool selected: false
    property string chipText: ""
    property string actionText: ""
    property string actionIcon: "arrow-up-right"
    property string trailingIcon: ""
    property bool forceHover: false         // demos and shots: show the hover state
    readonly property bool lifted: hovered || forceHover || visualFocus
    signal actionTriggered()

    implicitHeight: subtitle !== "" ? 57 : 41
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.ListItem
    Accessible.name: badge + " " + title

    background: Rectangle {
        Ripple { anchors.fill: parent; radius: parent.radius; control: root }
        radius: Theme.radiusLg
        color: root.lifted && !root.selected ? Theme.hover : "transparent"
        border.width: root.selected ? 1.5 : 0
        border.color: Theme.accentLine
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: root.visualFocus && !root.selected; radius: Theme.radiusLg + 2 }
    }
    contentItem: Item {
        Item {
            id: line1
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: root.subtitle !== "" ? 38 : root.height
            Rectangle {
                id: badgeBox
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: badgeText.implicitWidth + 10
                height: 19
                radius: Theme.radiusSm - 1
                color: root.mapped ? Theme.accentFill : Theme.selected
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: root.badge
                    color: root.mapped ? Theme.onSolid : Theme.textPrimary
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontCaption
                    font.weight: Font.DemiBold
                }
            }
            Text {
                id: titleText
                anchors { left: badgeBox.right; leftMargin: 7; verticalCenter: parent.verticalCenter }
                width: Math.min(implicitWidth, tail.x - x - 24)
                text: root.title
                elide: Text.ElideRight
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
            }
            Icon {
                visible: root.titleIcon !== ""
                anchors { left: titleText.right; leftMargin: 6; verticalCenter: parent.verticalCenter }
                name: root.titleIcon
                size: 12
                color: Theme.textFaint
                alignText: titleText
            }
            Row {
                id: tail
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: Theme.space3
                Text {
                    visible: root.meta !== "" && !(root.lifted && root.actionText !== "")
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.meta
                    color: Theme.textFaint
                    opacity: 0.75
                    font.pixelSize: 11
                }
                Rectangle {
                    visible: root.chipText !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20
                    width: chipRow.implicitWidth + 16
                    radius: Theme.radiusSm
                    color: Theme.brandSoft
                    Row {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 6
                        Rectangle { width: 5; height: 5; radius: 2.5; anchors.verticalCenter: parent.verticalCenter; color: Theme.success }
                        Text {
                            text: root.chipText
                            color: Theme.brand
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontCaption - 1
                        }
                    }
                }
                B.AbstractButton {
                    id: action
                    visible: root.actionText !== "" && root.lifted
                    anchors.verticalCenter: parent.verticalCenter
                    height: 22
                    focusPolicy: Qt.NoFocus
                    hoverEnabled: true
                    leftPadding: 8; rightPadding: 8
                    onClicked: root.actionTriggered()
                    background: Rectangle { radius: Theme.radiusSm; color: Theme.brandSoft; Ripple { anchors.fill: parent; radius: parent.radius; control: action; color: Theme.brand; strength: 0.18 } }
                    contentItem: Row {
                        spacing: 5
                        Icon { anchors.verticalCenter: parent.verticalCenter; name: root.actionIcon; size: 12; color: Theme.brand; alignText: actionLabel }
                        Text { id: actionLabel; anchors.verticalCenter: parent.verticalCenter; text: root.actionText; color: Theme.brand; font.pixelSize: Theme.fontCaption }
                    }
                }
                Icon {
                    visible: root.trailingIcon !== "" && root.lifted
                    anchors.verticalCenter: parent.verticalCenter
                    name: root.trailingIcon
                    size: 15
                    color: Theme.textSecondary
                }
            }
        }
        Text {
            visible: root.subtitle !== ""
            anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; top: line1.bottom; topMargin: -4 }
            text: root.subtitle
            elide: Text.ElideRight
            color: Theme.textFaint
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontCaption - 1
        }
    }
}
