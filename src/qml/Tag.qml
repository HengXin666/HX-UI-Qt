// Tag: a removable chip (filters, selected items, labels): a quiet fill, selected = the selected fill.
//   Tag { text: "香港"; selected: true; removable: true; onRemoved: ... ; onClicked: ... }
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: root
    property bool selected: false
    property bool removable: false
    property string iconName: ""
    signal removed()

    implicitHeight: Theme.controlHeightSm - 2
    implicitWidth: row.implicitWidth + 20
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    background: Rectangle {
        radius: Theme.radiusMd
        color: root.selected ? (root.hovered ? Theme.pressed : Theme.selected) : (root.hovered ? Theme.accent : Theme.muted)
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Ripple { anchors.fill: parent; radius: parent.radius; control: root }
        FocusRing { shown: root.visualFocus; radius: Theme.radiusMd + 3 }
    }
    contentItem: Item {
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 5
            Icon { visible: root.iconName !== ""; name: root.iconName; size: 13; color: label.color; alignText: label }
            Text {
                id: label
                text: root.text
                font.pixelSize: Theme.fontSmall
                color: root.selected || root.hovered ? Theme.textPrimary : Theme.textSecondary
                font.weight: root.selected ? Font.Medium : Font.Normal
            }
            Icon {
                visible: root.removable
                name: "x"
                size: 12
                alignText: label
                color: removeArea.containsMouse ? Theme.textPrimary : Theme.textFaint
                Ripple { id: removeRip; anchors.fill: parent; anchors.margins: -4; radius: width / 2; centered: true }
                MouseArea {
                    id: removeArea
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: removeRip.pulse()
                    onClicked: root.removed()
                }
            }
        }
    }
}
