// SidebarItem: one navigation row: Lucide icon or cover image, label, trailing count or badge.
// Selected rows get a soft neutral fill (Theme.selected) and full-strength text: no colour bar, no tint.
//   SidebarItem { text: "全部歌曲"; iconName: "library"; count: 167; selected: page === 0; onClicked: page = 0 }
//   SidebarItem { text: "东方"; image: cover; count: 2 }         // 30 px cover, taller row
// Signals: clicked(), menuRequested(x, y) on right click. Keyboard: Tab focus, Space / Enter.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: nav
    property string iconName: ""
    property url image: ""
    property int count: -1
    property string badge: ""
    property string badgeTone: "brand"
    property bool selected: false
    property int indent: 0
    signal menuRequested(real x, real y)

    readonly property bool hasImage: image.toString() !== ""
    Layout.fillWidth: true
    implicitHeight: hasImage ? 44 : Theme.rowHeight
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.PageTab
    Accessible.name: text

    background: Rectangle {
        radius: Theme.radiusMd
        color: nav.selected ? Theme.selected : (nav.pressed ? Theme.pressed : nav.hovered ? Theme.hover : "transparent")
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: nav.visualFocus; anchors.margins: -2; radius: Theme.radiusMd + 2 }
    }
    contentItem: RowLayout {
        spacing: Theme.space2 + 2
        Avatar {
            visible: nav.hasImage
            source: nav.image
            name: nav.text
            size: 30
            round: false
        }
        Icon {
            visible: !nav.hasImage && nav.iconName !== ""
            name: nav.iconName
            size: 16
            color: nav.selected || nav.hovered ? Theme.textPrimary : Theme.textSecondary
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Text {
            id: label
            Layout.fillWidth: true
            text: nav.text
            color: nav.selected || nav.hovered ? Theme.textPrimary : Theme.textSecondary
            font.pixelSize: Theme.fontBody
            font.weight: nav.selected ? Font.Medium : Font.Normal
            elide: Text.ElideRight
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Badge { visible: nav.badge !== ""; text: nav.badge; tone: nav.badgeTone }
        Text {
            visible: nav.count >= 0
            text: nav.count
            color: Theme.textFaint
            font.pixelSize: Theme.fontCaption
            font.features: { "tnum": 1 }
        }
    }
    leftPadding: Theme.space2 + 2 + indent
    rightPadding: Theme.space2 + 2
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: (ev, button) => nav.menuRequested(ev.position.x, ev.position.y)
    }
    Tooltip { text: nav.text; shown: nav.hovered && label.truncated }
}
