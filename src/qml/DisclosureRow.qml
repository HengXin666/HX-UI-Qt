// DisclosureRow: a quiet one-line row with a leading icon (or chevron), a label and a trailing chevron: the
// "收起1个步骤" fold in a chat turn, a finished step ("✓ 清理 5173-5177 端口占用的进程 ›"), or a collapsed group at the
// end of a list ("25 个未识别进程的端口 ›"). Clicking it (or Space / Enter) emits clicked(); it does not fold by itself.
//   DisclosureRow { text: "收起1个步骤"; leadingChevron: "down" }
//   DisclosureRow { iconName: "circle-check"; iconColor: Theme.success; text: "清理端口"; chevron: "right" }
//   DisclosureRow { iconName: "hourglass"; text: "另有 22 个临时端口"; chevron: "down"; fill: true }
// chevron / leadingChevron: "", "right" or "down". fill: the label stretches and the chevron sits at the far right.
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property string iconName: ""
    property color iconColor: Theme.textFaint
    property color textColor: Theme.textSecondary
    property int textSize: Theme.fontSmall
    property real textOpacity: 1
    property string chevron: ""
    property string leadingChevron: ""
    property bool fill: false
    property int iconSize: 15

    implicitHeight: 30
    implicitWidth: row.implicitWidth + leftPadding + rightPadding
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.Button
    Accessible.name: text
    leftPadding: 0
    rightPadding: 0

    background: Item {
        Ripple { anchors.fill: parent; anchors.margins: -2; radius: Theme.radiusSm; control: root }
        FocusRing { shown: root.visualFocus; radius: Theme.radiusSm }
    }
    contentItem: Item {
        Row {
            id: row
            anchors.verticalCenter: parent.verticalCenter
            width: root.fill ? parent.width : implicitWidth
            spacing: Theme.space2
            Icon {
                visible: root.leadingChevron !== ""
                anchors.verticalCenter: parent.verticalCenter
                name: root.leadingChevron === "down" ? "chevron-down" : "chevron-right"
                size: 12
                color: root.iconColor
                alignText: label
            }
            Icon {
                visible: root.iconName !== ""
                anchors.verticalCenter: parent.verticalCenter
                name: root.iconName
                size: root.iconSize
                color: root.iconColor
                alignText: label
            }
            Text {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                width: root.fill ? row.width - x - (tail.visible ? tail.width + row.spacing : 0) : implicitWidth
                text: root.text
                elide: Text.ElideRight
                color: root.hovered ? Theme.textPrimary : root.textColor
                opacity: root.hovered ? 1 : root.textOpacity
                font.pixelSize: root.textSize
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }
            Icon {
                id: tail
                visible: root.chevron !== ""
                anchors.verticalCenter: parent.verticalCenter
                name: root.chevron === "down" ? "chevron-down" : "chevron-right"
                size: 13
                color: Theme.textFaint
                alignText: label
            }
        }
    }
}
