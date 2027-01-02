// MenuItem: one row of a Menu: icon, label, shortcut hint, check mark when checkable, danger colouring.
//   MenuItem { text: "开机启动"; checkable: true; checked: autostart; onTriggered: ... }
//   MenuItem { text: "Firefox"; iconSource: ThemeIcons.source("firefox") } // a program's own icon, in colour
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.MenuItem {
    id: item
    property string iconName: ""
    // an image instead of the Lucide iconName (a theme icon, a program's icon file, an image:// url); not tinted
    property string iconSource: ""
    property string shortcut: ""
    property bool danger: false

    // heading for the open submenu of its Menu (SafeTriangle): the row lets the pointer pass without taking the highlight
    hoverEnabled: !(menu && menu.safe !== undefined && menu.safe.aiming)
    implicitHeight: Theme.controlHeight - 2
    implicitWidth: row.implicitWidth + 24
    leftPadding: 8
    rightPadding: 8
    readonly property color ink: !enabled ? Theme.textFaint : danger ? Theme.destructive : Theme.textPrimary

    background: Rectangle {
        radius: Theme.skinValue("menuItemRadius", Math.max(3, Theme.radiusMd - 2)) // multica: HX-UI multica.css:27-29
        color: item.highlighted ? (item.danger ? Theme.destructiveSoft : Theme.popoverHover) : "transparent"
        Ripple { anchors.fill: parent; radius: parent.radius; control: item; color: item.ink }
    }
    contentItem: RowLayout {
        id: row
        spacing: 8
        Image {
            visible: item.iconSource !== "" && !item.checkable
            source: visible ? item.iconSource : ""
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            sourceSize: Qt.size(32, 32) // sharp at 2x
            fillMode: Image.PreserveAspectFit
            smooth: true
            opacity: item.enabled ? 1 : 0.45
        }
        Icon {
            name: item.checkable ? (item.checked ? "check" : "") : item.iconName
            visible: (item.iconName !== "" && item.iconSource === "") || item.checkable
            size: 15
            color: item.checkable && item.checked ? Theme.textPrimary : item.danger ? Theme.destructive : Theme.textSecondary
            alignText: menuLabel
        }
        Text {
            id: menuLabel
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
