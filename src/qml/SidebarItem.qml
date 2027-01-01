// SidebarItem: one navigation row: Lucide icon or cover image, a label (15 px) with an optional muted second line
// (a tiny icon + text, e.g. the project a session belongs to), and on the right a count, a badge or a status dot.
// Selected rows get a very soft rounded fill (Theme.selected) and medium weight: no colour bar, no border.
//   SidebarItem { text: "全部歌曲"; iconName: "library"; count: 167; selected: page === 0; onClicked: page = 0 }
//   SidebarItem { text: "东方"; image: cover; count: 2 }                          // 30 px cover, taller row
//   SidebarItem { text: "30 轮工具调用"; subtitle: "无项目"; subtitleIcon: "inbox"; status: "busy" }
//   SidebarItem { text: "桌面上有什么"; subtitle: "hx-proxy"; subtitleIcon: "folder"; status: "success" }
// status: "" | "busy" (spinner) | a tone for a dot: "success" | "warning" | "danger" | "info" | "brand".
// Signals: clicked(), menuRequested(x, y) on right click. Keyboard: Tab focus, Space / Enter, focus ring.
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
    property string subtitle: ""
    property string subtitleIcon: ""
    property string status: ""
    signal menuRequested(real x, real y)

    readonly property bool hasImage: image.toString() !== ""
    readonly property bool twoLine: subtitle !== ""
    readonly property color statusColor: status === "success" ? Theme.success : status === "warning" ? Theme.warning
                                       : status === "danger" ? Theme.destructive : status === "info" ? Theme.info
                                       : Theme.brand
    Layout.fillWidth: true
    implicitHeight: twoLine ? Theme.controlHeightLg * 2 - Theme.space2 + 2
                  : hasImage ? Theme.controlHeightLg + 12 : Theme.controlHeightLg + Theme.space1
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.PageTab
    Accessible.name: twoLine ? text + ", " + subtitle : text

    background: Rectangle {
        radius: Theme.radiusLg
        color: nav.selected ? Theme.glassSelected : (nav.pressed ? Theme.glassSelected : nav.hovered ? Theme.glassHover : "transparent")
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Ripple { anchors.fill: parent; radius: parent.radius; control: nav }
        FocusRing { shown: nav.visualFocus; anchors.margins: -2; radius: Theme.radiusLg + 2 }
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
            Layout.alignment: nav.twoLine ? Qt.AlignTop : Qt.AlignVCenter
            Layout.topMargin: nav.twoLine ? 2 : 0
            name: nav.iconName
            size: 18
            strokeWidth: 1.6
            color: nav.selected || nav.hovered ? Theme.glassLabel : Theme.glassLabelSecondary
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 3
            Text {
                id: label
                Layout.fillWidth: true
                text: nav.text
                color: nav.selected || nav.hovered || nav.twoLine ? Theme.glassLabel : Theme.glassLabelSecondary
                font.pixelSize: Theme.fontLarge
                font.weight: nav.selected ? Font.Medium : Font.Normal
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }
            RowLayout {
                visible: nav.twoLine
                Layout.fillWidth: true
                spacing: 5
                Icon {
                    visible: nav.subtitleIcon !== ""
                    name: nav.subtitleIcon
                    size: 13
                    strokeWidth: 1.6
                    color: Theme.glassLabelSecondary
                }
                Text {
                    Layout.fillWidth: true
                    text: nav.subtitle
                    color: Theme.glassLabelSecondary
                    font.pixelSize: Theme.fontSmall
                    elide: Text.ElideRight
                }
            }
        }
        Badge { visible: nav.badge !== ""; text: nav.badge; tone: nav.badgeTone }
        Text {
            visible: nav.count >= 0
            text: nav.count
            color: Theme.glassLabelFaint
            font.pixelSize: Theme.fontSmall
            font.features: { "tnum": 1 }
        }
        Spinner {
            visible: nav.status === "busy"
            running: visible
            size: 14
            color: Theme.glassLabelFaint
        }
        Rectangle {
            visible: nav.status !== "" && nav.status !== "busy"
            implicitWidth: 8
            implicitHeight: 8
            radius: 4
            color: nav.statusColor
        }
    }
    leftPadding: Theme.space3 + indent
    rightPadding: Theme.space3
    topPadding: nav.twoLine ? Theme.space2 : 0
    bottomPadding: nav.twoLine ? Theme.space2 : 0
    function reveal() {
        let p = parent;
        while (p && typeof p.hxSidebarReveal !== "function")
            p = p.parent;
        if (p)
            p.hxSidebarReveal(nav);
    }
    onSelectedChanged: if (selected) reveal()
    Component.onCompleted: if (selected) reveal()
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: (ev, button) => nav.menuRequested(ev.position.x, ev.position.y)
    }
    Tooltip { text: nav.text; shown: nav.hovered && label.truncated }
}
