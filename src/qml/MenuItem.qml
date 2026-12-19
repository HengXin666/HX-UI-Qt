// MenuItem: one row of a Menu: icon, label, shortcut hint, check mark when checkable, danger colouring.
//   MenuItem { text: "开机启动"; checkable: true; checked: autostart; onTriggered: ... }
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.MenuItem {
    id: item
    property string iconName: ""
    property string shortcut: ""
    property bool danger: false

    implicitHeight: 32
    implicitWidth: row.implicitWidth + 24
    leftPadding: 10
    rightPadding: 10
    readonly property color ink: !enabled ? Theme.textFaint : danger ? Theme.destructive : Theme.popoverForeground

    background: Rectangle {
        radius: Theme.radiusSm
        color: item.highlighted ? (item.danger ? Theme.destructiveSoft : Theme.popoverHover) : "transparent"
    }
    contentItem: RowLayout {
        id: row
        spacing: 9
        Icon {
            name: item.checkable ? (item.checked ? "check" : "") : item.iconName
            visible: item.iconName !== "" || item.checkable
            size: 15
            color: item.checkable && item.checked ? Theme.brand : item.danger ? Theme.destructive : Theme.mutedForeground
        }
        Text {
            Layout.fillWidth: true
            text: item.text
            color: item.ink
            font.pixelSize: Theme.fontBody
            elide: Text.ElideRight
        }
        Text {
            visible: item.shortcut.length > 0
            text: item.shortcut
            color: Theme.textFaint
            font.pixelSize: Theme.fontCaption
        }
        Icon { visible: item.subMenu !== null; name: "chevron-right"; size: 14; color: Theme.textFaint }
    }
    indicator: Item {}
    arrow: Item {}
}
