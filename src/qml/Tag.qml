// Tag: a removable chip (filters, selected items, labels).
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

    implicitHeight: 26
    implicitWidth: row.implicitWidth + 20
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    background: Rectangle {
        radius: height / 2
        color: root.selected ? Theme.brandSoft : (root.hovered ? Theme.hover : "transparent")
        border.color: root.selected ? Qt.rgba(Theme.brand.r, Theme.brand.g, Theme.brand.b, 0.4) : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: root.visualFocus; radius: height / 2 + 3 }
    }
    contentItem: Item {
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 5
            Icon { visible: root.iconName !== ""; name: root.iconName; size: 13; color: label.color }
            Text {
                id: label
                text: root.text
                font.pixelSize: Theme.fontSmall
                color: root.selected ? Theme.brand : (root.hovered ? Theme.foreground : Theme.mutedForeground)
            }
            Icon {
                visible: root.removable
                name: "x"
                size: 12
                color: removeArea.containsMouse ? Theme.foreground : Theme.textFaint
                MouseArea {
                    id: removeArea
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.removed()
                }
            }
        }
    }
}
