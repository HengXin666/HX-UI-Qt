// TextField: single-line input with optional leading icon, error state and trailing items.
//   TextField { placeholderText: "订阅地址"; iconName: "link"; error: !valid }
// `trailing` takes extra items shown inside the field on the right (e.g. an IconButton).
// Codex-flat: no fill, a low contrast hairline at rest; focus draws an accent hairline and a soft accent halo.
//   size: sm | md | lg (Theme.controlHeightSm / controlHeight / controlHeightLg)
import QtQuick
import QtQuick.Controls.Basic as B

B.TextField {
    id: field
    property string iconName: ""
    property bool error: false
    property string size: "md" // sm | md | lg
    default property alias trailing: trail.data

    implicitHeight: size === "sm" ? Theme.controlHeightSm : size === "lg" ? Theme.controlHeightLg : Theme.controlHeight
    implicitWidth: 220
    leftPadding: iconName !== "" ? 32 : 10
    rightPadding: 10 + trail.width + (trail.width > 0 ? 4 : 0)
    verticalAlignment: TextInput.AlignVCenter
    font.pixelSize: Theme.fontBody
    color: Theme.textPrimary
    placeholderTextColor: Theme.textFaint
    selectionColor: Theme.accentSoft
    selectedTextColor: Theme.textPrimary
    selectByMouse: true
    opacity: enabled ? 1 : 0.5

    background: Rectangle {
        radius: Theme.radiusMd
        color: field.hovered && !field.activeFocus ? Theme.hover : "transparent"
        border.width: 1
        border.color: field.error ? Theme.destructive : field.activeFocus ? Theme.focusRing : Theme.input
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
        Rectangle { // soft focus halo
            anchors.fill: parent
            anchors.margins: -3
            radius: parent.radius + 3
            color: "transparent"
            border.width: 3
            border.color: field.error ? Theme.destructiveSoft : Theme.accentSoft
            opacity: field.activeFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }
        Icon {
            visible: field.iconName !== ""
            name: field.iconName
            size: 15
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            color: field.activeFocus ? Theme.textSecondary : Theme.textFaint
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Row {
            id: trail
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
        }
    }
    property var contextMenu: null // replaces the built-in 剪切 / 复制 / 粘贴 / 全选 menu
    ContextMenuArea { anchors.fill: parent; textTarget: field; menu: field.contextMenu }
}
