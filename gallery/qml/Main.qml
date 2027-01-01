// Gallery window: AppWindow + Sidebar grouped as 布局 / 组件 / 面板 / 整体, a Workbench inspector, the Ctrl+K
// CommandPalette (pages and actions) and the 外观 page (ThemeEditor) that edits the theme primitives live. Also the screenshot script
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

    readonly property var groups: ["布局", "组件", "面板", "整体"]
    readonly property var pages: [
        { group: 0, title: "布局原语", icon: "layout-grid", file: "layout", sub: "Stack · Section · Inset" },
        { group: 0, title: "分栏", icon: "panel-right", file: "split", sub: "可拖动的分隔" },
        { group: 0, title: "竖排标签", icon: "panel-left", file: "tabs", sub: "竖排的页签" },
        { group: 1, title: "按钮与输入", icon: "sliders-horizontal", file: "controls", sub: "按钮、输入框、开关" },
        { group: 1, title: "数据展示", icon: "table", file: "data", sub: "表格、列表与徽章" },
        { group: 1, title: "反馈与浮层", icon: "bell", file: "feedback", sub: "对话框、提示与通知" },
        { group: 1, title: "编辑与详情", icon: "code", file: "editor", sub: "代码与详情" },
        { group: 1, title: "图标", icon: "star", file: "icons", sub: "Lucide 线性图标" },
        { group: 1, title: "品牌图标", icon: "tag", file: "brands", sub: "品牌与程序图标" },
        { group: 1, title: "检查与链路", icon: "shield-check", file: "checks", sub: "检查项与链路" },
        { group: 2, title: "命令面板", icon: "command", file: "palette", sub: "Ctrl+K 跳转与命令", side: "CommandPalette", sideIcon: "code" },
        { group: 2, title: "检查器", icon: "panel-right", file: "inspector", sub: "右侧检查器" },
        { group: 2, title: "设置页", icon: "settings", file: "settings", sub: "分组设置列表", side: "SettingsPage", sideIcon: "code" },
        { group: 2, title: "性能概览", icon: "gauge", file: "overview", sub: "图表与统计" },
        { group: 2, title: "自动更新", icon: "download", file: "update", sub: "检查、下载与安装", status: "info" },
        { group: 2, title: "拓扑", icon: "route", file: "topology", sub: "节点与链路图" },
        { group: 2, title: "看图", icon: "image", file: "viewer", sub: "缩放与切换图片" },
        { group: 2, title: "播放器", icon: "play", file: "player", sub: "音乐与视频" },
        { group: 2, title: "灵动岛", icon: "audio-lines", file: "island", sub: "顶部浮动条" },
        { group: 2, title: "桌面通知", icon: "inbox", file: "notices", sub: "桌面通知窗口", status: "success" },
        { group: 2, title: "文件", icon: "folder-tree", file: "files", sub: "文件管理视图", side: "ItemViewKit", sideIcon: "code" },
        { group: 2, title: "任务", icon: "layers", file: "tasks", sub: "后台任务面板", status: "warning" },
        { group: 2, title: "预览", icon: "eye", file: "preview", sub: "文件快速预览" },
        { group: 2, title: "桌面", icon: "monitor", file: "desktop", sub: "托盘与桌面集成" },
        { group: 3, title: "应用外壳", icon: "app-window", file: "shell", sub: "窗口、侧栏、标题栏", side: "AppWindow · Sidebar", sideIcon: "app-window" },
        { group: 3, title: "外观", icon: "palette", file: "appearance", sub: "主题原语与预设", side: "ThemeEditor", sideIcon: "code" }
    ]
    function indexOf(file) { return pages.findIndex(p => p.file === file); }

    property bool floatingSidebar: false
    width: shooting ? 1268 : 1200
    height: shooting ? 828 : 780
    visible: true
    // shots: an opaque margin, so the software renderer leaves no stale pixels around the frame
    color: shooting ? "#000000" : "transparent"
    title: "HX-UI Qt Gallery"
    titleText: pages[page].title
    titleSubtitle: pages[page].sub
    commandPalette: jump
    // shots: a demo desktop around the window (HXUI_WALLPAPER or the bundled gradient), so the glass sidebar has a
    // wallpaper to sample; live, the Glass samples the real desktop wallpaper (or the compositor blurs)
    demoWallpaper: shooting ? (HxWallpaper.found ? "file://" + HxWallpaper.path : "qrc:/qt/qml/Gallery/assets/demo-wallpaper.png") : ""
    workbench: GalleryInspector { current: win.pages[win.page]; window: win }
    Component.onCompleted: {
        Theme.mode = startTheme;
        if (!shooting)
            Theme.engine.persistent = true; // the 外观 page's edits survive a restart
    }

    titleActions: [
        TitleBarButton {
            iconName: "search"
            tip: "跳转 (Ctrl+K)"
            onClicked: win.openCommandPalette()
        },
        TitleBarButton {
            iconName: Theme.dark ? "sun" : "moon"
            tip: Theme.dark ? "亮色" : "暗色"
            // the theme changes as a circular wave from this button (ThemeTransition)
            onClicked: { const p = mapToItem(null, width / 2, height / 2); win.toggleTheme(p.x, p.y); }
        },
        TitleBarButton {
            iconName: "panel-right"
            active: win.workbenchOpen
            tip: win.workbenchOpen ? "收起检查器" : "打开检查器"
            onClicked: win.toggleWorkbench()
        }
    ]

    sidebar: Sidebar {
        appName: "HX-UI Qt"
        appVersion: "v" + HxUtil.version
        appIcon: Demo.icon
        expandedWidth: Theme.sidebarWidth + 24
        floating: win.floatingSidebar
        Repeater {
            model: win.groups
            delegate: ColumnLayout {
                id: group
                required property int index
                required property string modelData
                Layout.fillWidth: true
                spacing: 1
                readonly property var entries: win.pages.map((p, i) => Object.assign({ index: i }, p)).filter(p => p.group === group.index)
                SidebarSection { text: group.modelData; count: group.entries.length; Layout.topMargin: group.index === 0 ? Theme.space1 : Theme.space5 }
                Repeater {
                    model: group.entries
                    delegate: SidebarItem {
                        required property var modelData
                        text: modelData.title
                        iconName: modelData.icon
                        subtitle: modelData.side || ""
                        subtitleIcon: modelData.sideIcon || ""
                        status: modelData.status || ""
                        selected: win.page === modelData.index
                        onClicked: win.page = modelData.index
                    }
                }
            }
        }
        footerBar: [
            TitleBarButton { kind: "ghost"; iconName: "settings"; tip: "外观"; onClicked: win.page = win.indexOf("appearance") },
            Item { Layout.fillWidth: true },
            SidebarSwitcher {
                iconName: "palette"
                model: Theme.engine.presets
                currentIndex: Theme.engine.presets.indexOf(Theme.engine.presetName)
                onActivated: i => Theme.engine.applyPreset(Theme.engine.presets[i])
            },
            Item { Layout.fillWidth: true },
            TitleBarButton { kind: "ghost"; iconName: "info"; tip: "关于"; onClicked: about.open() }
        ]
    }

    // one page at a time: a page is created when shown (and its live sampling stops when hidden)
    Loader {
        id: pageLoader
        anchors.fill: parent
        sourceComponent: ({
            layout: layoutPage, split: splitPage, tabs: tabsPage, controls: controls, data: data, feedback: feedback,
            editor: editor, icons: icons, brands: brands, checks: checks, overview: overview, update: update,
            topology: topology, viewer: viewer, player: player, island: island, notices: notices, files: filesPage,
            tasks: tasks, preview: preview, desktop: desktop, shell: shell, appearance: appearance,
            palette: palettePage, inspector: inspectorPage, settings: settingsPage
        })[win.pages[win.page].file]
    }
    Component { id: layoutPage; LayoutPage {} }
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
    Component { id: shell; ShellPage { window: win } }
    Component { id: appearance; AppearancePage {} }
    Component { id: palettePage; PalettePage { window: win } }
    Component { id: inspectorPage; InspectorPage { window: win } }
    Component { id: settingsPage; SettingsDemoPage {} }

    ThemeTransition { id: themeFx }
    // x / y: where the wave starts, in window coordinates; none = the window centre (shortcut, command palette)
    function toggleTheme(x, y) { themeFx.toggle(x, y); }
    Shortcut { sequences: ["Ctrl+B"]; onActivated: win.toggleSidebar() }
    Shortcut { sequences: ["Ctrl+I"]; onActivated: win.toggleWorkbench() }
    Shortcut { sequences: ["Ctrl+Shift+L"]; onActivated: win.toggleTheme() }

    CommandPalette {
        id: jump
        placeholderText: "搜索页面和命令…"
        model: {
            const out = win.pages.map((p, i) => ({ group: "页面", title: p.title, subtitle: win.groups[p.group], icon: p.icon,
                                                  keywords: p.file, action: () => win.page = i }));
            out.push({ group: "命令", title: Theme.dark ? "切换到亮色" : "切换到暗色", icon: Theme.dark ? "sun" : "moon",
                       keywords: "theme dark light 主题 明暗", shortcut: "Ctrl+Shift+L", action: win.toggleTheme });
            out.push({ group: "命令", title: win.sidebar.collapsed ? "展开侧栏" : "收起侧栏", icon: "panel-left",
                       keywords: "sidebar", shortcut: "Ctrl+B", action: win.toggleSidebar });
            out.push({ group: "命令", title: win.workbenchOpen ? "收起检查器" : "打开检查器", icon: "panel-right",
                       keywords: "workbench inspector 工作台", shortcut: "Ctrl+I", action: win.toggleWorkbench });
            out.push({ group: "命令", title: "重置主题", icon: "rotate-ccw", keywords: "reset theme", enabled: Theme.engine.modified,
                       action: () => Theme.engine.reset() });
            out.push({ group: "命令", title: "关于 HX-UI Qt", icon: "info", keywords: "about version", action: () => about.open() });
            for (const name of Theme.engine.presets)
                out.push({ group: "主题预设", title: name, subtitle: Theme.engine.presetName === name ? "当前" : "",
                           icon: "palette", keywords: "preset theme 主题 预设", action: () => Theme.engine.applyPreset(name) });
            return out;
        }
    }

    Dialog {
        id: about
        title: "HX-UI Qt"
        iconName: "info"
        text: "HX-UI 的 Qt Quick 版本: 主题由原语推导 (表面, 文字, 强调色, 对比度, 圆角, 密度, 动效), 组件只在这里维护, 各个桌面程序共用."
        KeyValueRow { key: "版本"; value: HxUtil.version; mono: true }
        KeyValueRow { key: "HX-UI 令牌"; value: HxUtil.tokensVersion; mono: true }
        KeyValueRow { key: "主题"; value: Theme.engine.name }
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
                { on: "feedback", extra: "dialog", file: "dialog" }, { on: "data", extra: "menu", file: "menu" },
                { on: "feedback", extra: "toasts", file: "toasts", wait: 700 }, { on: "controls", extra: "pink", file: "host-brand" },
                { on: "overview", extra: "chartHover", file: "chart-hover" }, { on: "brands", extra: "wall", file: "brand-wall" },
                { on: "topology", extra: "pin", file: "topology-hover" }, { on: "topology", extra: "fold", file: "topology-fold" },
                { on: "data", extra: "collapsed", file: "sidebar-collapsed" },
                { on: "player", extra: "tracks", file: "player-tracks", wait: 600 },
                { on: "island", extra: "menu", file: "island-menu" },
                { on: "notices", extra: "notices", file: "notices-live", wait: 600 },
                { on: "player", extra: "barPopup", file: "player-bar-episodes", wait: 600 },
                { on: "island", extra: "lyrics", file: "island-lyrics", wait: 600 },
                { on: "checks", extra: "flow", file: "checks-flowing", wait: 400 },
                { on: "preview", extra: "preview", file: "preview-open", wait: 500 },
                { on: "files", extra: "menu", file: "files-menu", wait: 300 },
                { on: "files", extra: "rename", file: "files-rename" },
                { on: "viewer", extra: "rename", file: "viewer-rename", wait: 400 },
                { on: "files", extra: "openWith", file: "files-open-with", wait: 500 },
                { on: "viewer", extra: "check", file: "viewer-check", wait: 400 },
                { on: "update", extra: "compare", file: "update-compare", wait: 400 },
                { on: "shell", extra: "workbench", file: "shell-workbench" },
                { on: "shell", extra: "palette", file: "shell-palette", wait: 300 },
                { on: "appearance", extra: "preset", file: "appearance-graphite" },
                { on: "appearance", extra: "compact", file: "appearance-compact" },
                { on: "layout", extra: "translucent", file: "layout-translucent" },
                { on: "palette", extra: "paletteQuery", file: "palette-query", wait: 300 },
                { on: "palette", extra: "paletteFiles", file: "palette-files", wait: 300 },
                { on: "inspector", extra: "inspectorFold", file: "inspector-fold" },
                { on: "settings", extra: "search", file: "settings-search" },
                { on: "settings", extra: "narrow", file: "settings-column", wait: 500 },
                { on: "appearance", extra: "picker", file: "appearance-picker", wait: 400 },
                { on: "appearance", extra: "editOther", file: "appearance-edit-other" },
                { on: "shell", extra: "shellDemos", file: "shell-demos", wait: 300 },
                { on: "shell", extra: "classic", file: "shell-classic" },
                { on: "overview", extra: "classic", file: "overview-classic" },
                { on: "shell", extra: "opaque", file: "shell-opaque" }
            ];
            extras.forEach((e, k) => out.push(Object.assign({}, e, { theme: theme, page: indexOf(e.on),
                file: theme + "-" + String(pages.length + k + 1).padStart(2, "0") + "-" + e.file })));
        }
        return out;
    }
    function prepareShot(shot) {
        Theme.mode = shot.theme;
        page = shot.page;
        const it = pageLoader.item;
        if (shot.extra === "dialog") it.openConfirm();
        else if (shot.extra === "menu") it.openMenu();
        else if (shot.extra === "toasts") it.burst();
        else if (shot.extra === "chartHover") it.pinHover();
        else if (shot.extra === "wall") it.showWall();
        else if (shot.extra === "pin") it.pin();
        else if (shot.extra === "fold") it.showFold();
        else if (shot.extra === "collapsed") sidebar.collapsed = true;
        else if (shot.extra === "tracks") it.openTracks();
        else if (shot.extra === "notices") it.seed();
        else if (shot.extra === "barPopup") it.openBarPopup();
        else if (shot.extra === "lyrics") it.showLyrics();
        else if (shot.extra === "flow") it.running = true;
        else if (shot.extra === "check") it.showCheck();
        else if (shot.extra === "compare") it.showCompare();
        else if (shot.extra === "preview") it.openPreview();
        else if (shot.extra === "rename") it.openRename();
        else if (shot.extra === "openWith") it.openWith();
        else if (shot.extra === "pink") Theme.brandOverride = "#ff88ff"; // a host brand, e.g. Studio's pink
        else if (shot.extra === "workbench") workbenchOpen = true;
        else if (shot.extra === "palette") jump.open();
        else if (shot.extra === "preset") Theme.engine.applyPreset("Graphite");
        else if (shot.extra === "compact") { Theme.engine.setPrimitive(shot.theme, "density", "compact"); Theme.engine.setPrimitive(shot.theme, "radius", 20); }
        else if (shot.extra === "paletteQuery") jump.open("主题");
        else if (shot.extra === "paletteFiles") it.openFiles();
        else if (shot.extra === "inspectorFold") { it.foldAll(); workbenchOpen = true; }
        else if (shot.extra === "search") it.search("更新");
        else if (shot.extra === "narrow") { sidebar.collapsed = true; workbenchOpen = true; it.settings.columnLayout = true; }
        else if (shot.extra === "picker") it.openPicker();
        else if (shot.extra === "editOther") it.editOther();
        else if (shot.extra === "shellDemos") it.showDemos();
        else if (shot.extra === "classic") floatingSidebar = false;
        else if (shot.extra === "opaque") Theme.engine.setPrimitive(shot.theme, "translucentSidebar", false);
        else if (shot.extra === "translucent") Theme.engine.setPrimitive(shot.theme, "translucentSidebar", true);
    }
    function finishShot(shot) {
        if (pageLoader.item && pageLoader.item.closeAll) pageLoader.item.closeAll();
        clearToasts();
        jump.close();
        sidebar.collapsed = false;
        floatingSidebar = false;
        workbenchOpen = false;
        Theme.brandOverride = "transparent";
        if (Theme.engine.modified || Theme.engine.presetName !== "HX")
            Theme.engine.applyPreset("HX");
    }
}
