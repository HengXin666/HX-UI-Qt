// SidebarItem: one navigation row (31 px, 33 px pitch in a Sidebar): a 16 px Lucide icon (stroke 2, as the set) or cover image, a
// 13 px label with an optional muted second line (a tiny icon + text), and on the right a count, a badge, a status
// dot or a trailing chevron. Selected rows get a soft rounded fill (Theme.glassSelected, radiusSm): no bar, no border.
// Tree rows: `level: 1` indents by Theme.sidebarIndent (quiet icon); a folder row sets `expandable: true` and binds
// `expanded`: its icon turns into a chevron while open and a click emits expandRequested() as well as clicked().
//   SidebarItem { text: "codespace"; iconName: "folder"; expandable: true; expanded: open; onExpandRequested: open = !open }
//   SidebarItem { visible: open; level: 1; text: "本机硬件配置查询"; iconName: "message-circle-lines" } // a thread / chat row
//   SidebarItem { text: "按钮与输入"; iconName: "message-circle-lines"; thread: true }     // a top-level thread: quiet icon
//   SidebarItem { text: "全部"; iconName: "layout-grid"; muted: true; trailingIcon: "chevron-down" }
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
    property int indent: 0 // extra px on top of level * Theme.sidebarIndent
    // a thread / chat row: its icon sits a step quieter at any level (tree children are threads by default), as
    // Codex and Open Vetta dim the bubble / pin of a thread against the nav and folder icons
    property bool thread: level > 0
    property int level: 0
    property bool muted: false // quiet label and icon (filters, "更多")
    property bool expandable: false
    property bool expanded: false
    property string trailingIcon: ""
    signal expandRequested()
    property string subtitle: ""
    property string subtitleIcon: ""
    property string status: ""
    signal menuRequested(real x, real y)
    property var contextMenu: null // a Menu opened at the pointer on a right click (menuRequested still fires)

    readonly property bool hasImage: image.toString() !== ""
    readonly property bool twoLine: subtitle !== ""
    readonly property color statusColor: status === "success" ? Theme.success : status === "warning" ? Theme.warning
                                       : status === "danger" ? Theme.destructive : status === "info" ? Theme.info
                                       : Theme.brand
    Layout.fillWidth: true
    readonly property color inkColor: muted ? Theme.glassLabelSecondary : Theme.glassLabel
    implicitHeight: twoLine ? Theme.controlHeightLg * 2 - Theme.space2 + 2
                  : hasImage ? Theme.controlHeightLg + 12 : Theme.sidebarRowHeight
    onClicked: if (expandable) expandRequested()
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.PageTab
    Accessible.name: twoLine ? text + ", " + subtitle : text

    background: Rectangle {
        radius: Theme.radiusSm
        color: nav.selected ? (nav.lensed ? "transparent" : Theme.glassSelected) : (nav.pressed ? Theme.glassSelected : nav.hovered ? Theme.glassHover : "transparent")
        Behavior on color { enabled: !nav.selected || !nav._bar || !nav._bar.hxLensOn; ColorAnimation { duration: Theme.durFast } }
        Ripple { anchors.fill: parent; radius: parent.radius; control: nav }
        FocusRing { shown: nav.visualFocus; anchors.margins: -2; radius: Theme.radiusSm + 2 }
    }
    contentItem: RowLayout {
        spacing: Theme.space2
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
            // the drawing on the first line's visual centre (cap height), one line or two
            objectName: "sidebarIcon"
            textFont: label.font
            shift: topFor(textCol.y + label.y + label.baselineOffset) - y
            name: nav.expandable && nav.expanded ? "chevron-down" : nav.iconName
            size: Theme.sidebarIconSize
            // tree children (thread rows) sit a step quieter, as Open Vetta (measured ~22 % ink at rest, ~50 % selected)
            color: nav.thread ? (nav.selected || nav.hovered ? Theme.glassLabelSecondary : Theme.glassLabelFaint)
                 : nav.selected || nav.hovered || !nav.muted ? Theme.glassLabel : Theme.glassLabelSecondary
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        ColumnLayout {
            id: textCol
            Layout.fillWidth: nav.trailingIcon === ""
            Layout.alignment: Qt.AlignVCenter
            spacing: 3
            Text {
                id: label
                objectName: "sidebarLabel"
                Layout.fillWidth: true
                text: nav.text
                color: nav.selected ? Theme.textPrimary : nav.hovered ? Theme.glassLabel : nav.inkColor
                font.pixelSize: Theme.fontSmall
                font.weight: Font.Normal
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
        Icon {
            visible: nav.trailingIcon !== ""
            name: nav.trailingIcon
            size: 12
            color: Theme.glassLabelSecondary
        }
        Item { visible: nav.trailingIcon !== ""; Layout.fillWidth: true }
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
    leftPadding: Theme.sidebarRowInset - Theme.sidebarRowMargin + level * Theme.sidebarIndent + indent
    rightPadding: Theme.space2
    topPadding: nav.twoLine ? Theme.space2 : 0
    bottomPadding: nav.twoLine ? Theme.space2 : 0
    // the Sidebar this row sits in (null outside one); under Theme.lensFx its glass lens draws the selection in flight
    property Item _bar: null
    readonly property bool lensed: _bar !== null && _bar.hxLensSliding && _bar.hxSelected === nav
    function findBar() {
        let p = parent;
        while (p && typeof p.hxSidebarReveal !== "function")
            p = p.parent;
        return p;
    }
    function reveal() {
        if (!_bar)
            _bar = findBar();
        if (_bar) {
            _bar.hxSidebarReveal(nav);
            _bar.hxSelected = nav;
        }
    }
    onSelectedChanged: {
        if (selected)
            reveal();
        else if (_bar && _bar.hxSelected === nav)
            _bar.hxSelected = null;
    }
    Component.onCompleted: { _bar = findBar(); if (selected) reveal(); }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: (ev, button) => { nav.menuRequested(ev.position.x, ev.position.y); if (nav.contextMenu) nav.contextMenu.popup(nav, ev.position.x, ev.position.y); }
    }
    Tooltip { text: nav.text; shown: nav.hovered && label.truncated; side: "right" }
    HoverHandler { cursorShape: Theme.clickCursor } // the pointing hand when Theme.pointerCursors is on
}
