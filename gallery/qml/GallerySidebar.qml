// The gallery's Sidebar, laid out like Open Vetta's: a header with the search (command palette) and collapse
// icons, five top-level shortcuts, a muted "更多" expander, a muted "全部" filter row, the four groups as folders
// (布局 / 组件 / 面板 / 整体) whose pages are indented children (the current page's folder opens), a "最近"
// section and an account footer (SidebarUserRow). No subtitles, counts or status dots.
//   sidebar: GallerySidebar { gallery: win }   // win: the gallery Main (pages, groups, page, indexOf())
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Sidebar {
    id: side
    required property var gallery
    property int openGroup: gallery.pages[gallery.page].group
    property bool moreOpen: false
    Connections {
        target: side.gallery
        function onPageChanged() { side.openGroup = side.gallery.pages[side.gallery.page].group; }
    }
    function go(file) { gallery.page = gallery.indexOf(file); }

    showAppName: false
    paletteIcon: "search"
    divider: true
    expandedWidth: 210
    appName: "HX-UI Qt"
    appIcon: Demo.icon

    // top-level shortcuts (like 新会话 / 能力 / 设计 / 智能体 / CPA 配置): they jump, they do not stay selected
    Repeater {
        model: [
            { text: "新窗口", icon: "square-pen", file: "shell" },
            { text: "组件", icon: "blocks", file: "controls" },
            { text: "外观", icon: "palette", file: "appearance" },
            { text: "命令面板", icon: "command", file: "palette" },
            { text: "性能概览", icon: "gauge", file: "overview" }
        ]
        delegate: SidebarItem {
            required property var modelData
            text: modelData.text
            iconName: modelData.icon
            onClicked: side.go(modelData.file)
        }
    }
    SidebarItem {
        text: side.moreOpen ? "收起" : "更多"
        iconName: side.moreOpen ? "chevron-up" : "chevron-down"
        muted: true
        onClicked: side.moreOpen = !side.moreOpen
    }
    Repeater {
        model: side.moreOpen ? [{ text: "图标", icon: "star", file: "icons" }, { text: "设置页", icon: "settings", file: "settings" }] : []
        delegate: SidebarItem {
            required property var modelData
            text: modelData.text
            iconName: modelData.icon
            onClicked: side.go(modelData.file)
        }
    }
    SidebarItem {
        Layout.topMargin: Theme.space2
        text: "全部"
        iconName: "layout-grid"
        muted: true
        trailingIcon: "chevron-down"
    }
    // the groups as folders, their pages as indented children
    Repeater {
        model: side.gallery.groups
        delegate: ColumnLayout {
            id: folder
            required property int index
            required property string modelData
            readonly property bool open: side.openGroup === index
            Layout.fillWidth: true
            Layout.topMargin: index === 0 ? Theme.space3 : 2 // folders sit on a 35 px pitch (Vetta)
            spacing: Theme.sidebarRowGap
            SidebarItem {
                text: folder.modelData
                iconName: "folder"
                expandable: true
                expanded: folder.open
                onExpandRequested: side.openGroup = folder.open ? -1 : folder.index
            }
            Repeater {
                model: folder.open ? side.gallery.pages.map((p, i) => Object.assign({ index: i }, p)).filter(p => p.group === folder.index) : []
                delegate: SidebarItem {
                    required property var modelData
                    level: 1
                    text: modelData.title
                    iconName: "message-circle-lines"
                    selected: side.gallery.page === modelData.index
                    onClicked: side.gallery.page = modelData.index
                }
            }
        }
    }
    SidebarSection { text: "最近"; chevron: true; Layout.topMargin: Theme.space3 }
    SidebarItem { text: "按钮与输入"; iconName: "message-circle-lines"; thread: true; onClicked: side.go("controls") }

    footer: [
        SidebarUserRow {
            name: "HX-UI Qt"
            avatar: Demo.icon
            chip: "Qt"
            trailingIcon: "bell"
            onClicked: side.go("appearance")
        }
    ]
}
