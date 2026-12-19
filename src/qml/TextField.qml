// TextField: single-line input with optional leading icon, error state and trailing items.
//   TextField { placeholderText: "订阅地址"; iconName: "link"; error: !valid }
// `trailing` takes extra items shown inside the field on the right (e.g. an IconButton).
import QtQuick
import QtQuick.Controls.Basic as B

B.TextField {
    id: field
    property string iconName: ""
    property bool error: false
    property string size: "md" // sm 28 | md 32 | lg 36
    default property alias trailing: trail.data

    implicitHeight: size === "sm" ? 28 : size === "lg" ? 36 : 32
    implicitWidth: 220
    leftPadding: iconName !== "" ? 32 : 10
    rightPadding: 10 + trail.width + (trail.width > 0 ? 4 : 0)
    verticalAlignment: TextInput.AlignVCenter
    font.pixelSize: Theme.fontBody
    color: Theme.foreground
    placeholderTextColor: Theme.textFaint
    selectionColor: Theme.brandSoft
    selectedTextColor: Theme.foreground
    selectByMouse: true
    opacity: enabled ? 1 : 0.5

    background: Rectangle {
        radius: Theme.radiusMd
        color: Theme.dark ? Theme.muted : Theme.card
        border.width: 1
        border.color: field.error ? Theme.destructive : field.activeFocus ? Theme.brand : (field.hovered ? Theme.borderStrong : Theme.input)
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
        // soft focus halo
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: parent.radius + 3
            color: "transparent"
            border.width: 3
            border.color: field.error ? Theme.destructiveSoft : Theme.brandSoft
            opacity: field.activeFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }
        Icon {
            visible: field.iconName !== ""
            name: field.iconName
            size: 15
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            color: field.activeFocus ? Theme.foreground : Theme.textFaint
        }
        Row {
            id: trail
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
        }
    }
}
