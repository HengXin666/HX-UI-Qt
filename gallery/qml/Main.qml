// Gallery window: AppWindow + Sidebar + one page per component group. Also the screenshot script
// (shotList / prepareShot / finishShot) the C++ Shooter drives.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

AppWindow {
    id: win
    property string startTheme: "dark"
    property int page: 0
    property bool shooting: false

    readonly property var pages: [
        { title: "概览", icon: "layout-dashboard", file: "overview" },
        { title: "按钮与输入", icon: "sliders-horizontal", file: "controls" },
        { title: "数据展示", icon: "table", file: "data" },
        { title: "反馈与浮层", icon: "bell", file: "feedback" },
        { title: "编辑与详情", icon: "code", file: "editor" },
        { title: "自动更新", icon: "download", file: "update" },
        { title: "图标", icon: "sparkles", file: "icons" },
        { title: "桌面", icon: "monitor", file: "desktop" },
        { title: "品牌图标", icon: "tag", file: "brands" },
        { title: "拓扑", icon: "route", file: "topology" },
        { title: "看图", icon: "image", file: "viewer" },
        { title: "播放器", icon: "play", file: "player" },
        { title: "灵动岛", icon: "audio-lines", file: "island" },
        { title: "桌面通知", icon: "bell", file: "notices" },
        { title: "文件", icon: "folder-tree", file: "files" },
        { title: "检查与链路", icon: "shield-check", file: "checks" },
        { title: "竖排标签", icon: "panel-left", file: "tabs" },
        { title: "分栏", icon: "layout-grid", file: "split" },
        { title: "任务", icon: "layers", file: "tasks" },
        { title: "预览", icon: "eye", file: "preview" }
    ]

    width: shooting ? 1268 : 1200
    height: shooting ? 828 : 780
    visible: true
    title: "HX-UI Qt Gallery"
    titleText: "HX-UI-Qt " + HxUtil.version + "  ·  HX-UI tokens " + HxUtil.tokensVersion
    Component.onCompleted: Theme.mode = startTheme

    titleLeading: [
        IconButton {
            iconName: "panel-left"
            tip: win.sidebar.collapsed ? "展开侧栏" : "收起侧栏"
            onClicked: win.sidebar.collapsed = !win.sidebar.collapsed
        }
    ]
    titleActions: [
        IconButton {
            iconName: Theme.dark ? "sun" : "moon"
            tip: Theme.dark ? "亮色" : "暗色"
            onClicked: Theme.mode = Theme.dark ? "light" : "dark"
        },
        IconButton {
            id: brandButton
            iconName: "palette"
            tip: "品牌色"
            onClicked: brandMenu.popup(brandButton, 0, brandButton.height + 4)
        }
    ]

    Menu {
        id: brandMenu
        MenuItem { text: "默认 (HX-UI)"; checkable: true; checked: Theme.skin === "default" && Theme.brandOverride.a === 0; onTriggered: { Theme.brandOverride = "transparent"; Theme.skin = "default"; } }
        MenuItem { text: "Emerald"; checkable: true; checked: Theme.skin === "emerald" && Theme.brandOverride.a === 0; onTriggered: { Theme.brandOverride = "transparent"; Theme.skin = "emerald"; } }
        MenuItem { text: "Rose"; checkable: true; checked: Theme.skin === "rose" && Theme.brandOverride.a === 0; onTriggered: { Theme.brandOverride = "transparent"; Theme.skin = "rose"; } }
        MenuItem { text: "Amber"; checkable: true; checked: Theme.skin === "amber" && Theme.brandOverride.a === 0; onTriggered: { Theme.brandOverride = "transparent"; Theme.skin = "amber"; } }
        MenuSeparator {}
        MenuItem { text: "Studio 粉 (宿主覆盖)"; iconName: "heart"; onTriggered: Theme.brandOverride = "#ff88ff" }
    }

    sidebar: Sidebar {
        appName: "HX-UI Qt"
        appVersion: "v" + HxUtil.version
        appIcon: Demo.icon
        SidebarSection { text: "组件" }
        Repeater {
            model: win.pages
            delegate: SidebarItem {
                required property var modelData
                required property int index
                text: modelData.title
                iconName: modelData.icon
                selected: win.page === index
                onClicked: win.page = index
            }
        }
        SidebarSection { text: "示例分组" }
        SidebarItem { text: "HXLoLi Studio"; image: Demo.studioIcon; count: 12 }
        SidebarItem { text: "HX Proxy"; image: Demo.icon; count: 3; badge: "新" }
        footer: [
            SidebarItem { text: "设置与性能"; iconName: "gauge"; onClicked: win.page = 0 },
            SidebarItem { text: "关于"; iconName: "info"; onClicked: about.open() }
        ]
    }

    // one page at a time: a page is created when shown (and its live sampling stops when hidden)
    Loader {
        id: pageLoader
        anchors.fill: parent
        sourceComponent: [overview, controls, data, feedback, editor, update, icons, desktop, brands, topology, viewer, player, island, notices, filesPage, checks, tabsPage, splitPage, tasks, preview][win.page]
    }
    Component { id: overview; OverviewPage { live: !win.shooting && win.visible } }
    Component { id: controls; ControlsPage {} }
    Component { id: data; DataPage {} }
    Component { id: feedback; FeedbackPage {} }
    Component { id: editor; EditorPage {} }
    Component { id: update; UpdatePage {} }
    Component { id: icons; IconsPage {} }
    Component { id: desktop; DesktopPage {} }
    Component { id: brands; BrandsPage {} }
    Component { id: topology; TopologyPage { live: !win.shooting && win.visible } }
    Component { id: viewer; ViewerPage {} }
    Component { id: player; PlayerPage {} }
    Component { id: island; IslandPage {} }
    Component { id: notices; NoticesPage {} }
    Component { id: filesPage; FilesPage {} }
    Component { id: checks; ChecksPage {} }
    Component { id: tabsPage; TabsPage {} }
    Component { id: splitPage; SplitPage {} }
    Component { id: tasks; TasksPage {} }
    Component { id: preview; PreviewPage {} }

    Dialog {
        id: about
        title: "HX-UI Qt"
        iconName: "sparkles"
        text: "HX-UI 的 Qt Quick 版本: 同一套令牌 (颜色, 圆角, 动效), 组件只在这里维护, 各个桌面程序共用."
        KeyValueRow { key: "版本"; value: HxUtil.version; mono: true }
        KeyValueRow { key: "HX-UI 令牌"; value: HxUtil.tokensVersion; mono: true }
        KeyValueRow { key: "图标"; value: "Lucide (ISC) · Simple Icons (CC0) · lobe-icons (MIT)" }
        buttons: [ Button { text: "好的"; kind: "primary"; onClicked: about.close() } ]
    }

    // ---- screenshot script ----
    function shotList() {
        const out = [];
        for (const theme of ["dark", "light"]) {
            for (let i = 0; i < pages.length; ++i)
                out.push({ theme: theme, page: i, file: theme + "-" + String(i + 1).padStart(2, "0") + "-" + pages[i].file });
            // extras are numbered after the pages, so a new page never collides with them
            const extras = [
                { page: 3, extra: "dialog", file: "dialog" }, { page: 2, extra: "menu", file: "menu" },
                { page: 3, extra: "toasts", file: "toasts", wait: 700 }, { page: 1, extra: "pink", file: "host-brand" },
                { page: 0, extra: "chartHover", file: "chart-hover" }, { page: 8, extra: "wall", file: "brand-wall" },
                { page: 9, extra: "pin", file: "topology-hover" }, { page: 9, extra: "fold", file: "topology-fold" },
                { page: 2, extra: "collapsed", file: "sidebar-collapsed" },
                { page: 11, extra: "tracks", file: "player-tracks", wait: 600 },
                { page: 12, extra: "menu", file: "island-menu" },
                { page: 13, extra: "notices", file: "notices-live", wait: 600 },
                { page: 11, extra: "barPopup", file: "player-bar-episodes", wait: 600 },
                { page: 12, extra: "lyrics", file: "island-lyrics", wait: 600 },
                { page: 15, extra: "flow", file: "checks-flowing", wait: 400 },
                { page: 19, extra: "preview", file: "preview-open", wait: 500 },
                { page: 14, extra: "menu", file: "files-menu", wait: 300 },
                { page: 14, extra: "rename", file: "files-rename" },
                { page: 10, extra: "rename", file: "viewer-rename", wait: 400 },
                { page: 14, extra: "openWith", file: "files-open-with", wait: 500 },
                { page: 10, extra: "check", file: "viewer-check", wait: 400 },
                { page: 5, extra: "compare", file: "update-compare", wait: 400 }
            ];
            extras.forEach((e, k) => out.push(Object.assign({}, e, { theme: theme,
                file: theme + "-" + String(pages.length + k + 1).padStart(2, "0") + "-" + e.file })));
        }
        return out;
    }
    function prepareShot(shot) {
        Theme.mode = shot.theme;
        page = shot.page;
        if (shot.extra === "dialog") pageLoader.item.openConfirm();
        else if (shot.extra === "menu") pageLoader.item.openMenu();
        else if (shot.extra === "toasts") pageLoader.item.burst();
        else if (shot.extra === "chartHover") pageLoader.item.pinHover();
        else if (shot.extra === "wall") pageLoader.item.showWall();
        else if (shot.extra === "pin") pageLoader.item.pin();
        else if (shot.extra === "fold") pageLoader.item.showFold();
        else if (shot.extra === "collapsed") sidebar.collapsed = true;
        else if (shot.extra === "tracks") pageLoader.item.openTracks();
        else if (shot.extra === "notices") pageLoader.item.seed();
        else if (shot.extra === "barPopup") pageLoader.item.openBarPopup();
        else if (shot.extra === "lyrics") pageLoader.item.showLyrics();
        else if (shot.extra === "flow") pageLoader.item.running = true;
        else if (shot.extra === "check") pageLoader.item.showCheck();
        else if (shot.extra === "compare") pageLoader.item.showCompare();
        else if (shot.extra === "preview") pageLoader.item.openPreview();
        else if (shot.extra === "rename") pageLoader.item.openRename();
        else if (shot.extra === "openWith") pageLoader.item.openWith();
        else if (shot.extra === "pink") Theme.brandOverride = "#ff88ff"; // a host brand, e.g. Studio's pink
    }
    function finishShot(shot) {
        if (pageLoader.item && pageLoader.item.closeAll) pageLoader.item.closeAll();
        clearToasts();
        sidebar.collapsed = false;
        Theme.brandOverride = "transparent";
    }
}
