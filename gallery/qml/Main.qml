// Gallery window: AppWindow + Sidebar grouped as 布局 / 组件 / 面板 / 整体, a Workbench inspector, the Ctrl+K
// CommandPalette (pages and actions) and the 外观 page (ThemeEditor) that edits the theme primitives live. Also the screenshot script
// (shotList / prepareShot / finishShot) the C++ Shooter drives.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo
import "shots.js" as Shots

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
        { group: 1, title: "文件图标", icon: "file-code", file: "file-icons", sub: "VS Code 图标主题" },
        { group: 1, title: "检查与链路", icon: "shield-check", file: "checks", sub: "检查项与链路" },
        { group: 1, title: "数据可视化", icon: "chart-column", file: "charts", sub: "统计图与数值计算" },
        { group: 1, title: "指标与时间线", icon: "activity", file: "metric-timeline", sub: "指标卡、走势与进展时间线", side: "Metric · Timeline", sideIcon: "code" },
        { group: 1, title: "交互过渡", icon: "sparkles", file: "motion", sub: "弹簧、安全三角、吸附、展开与神灯" },
        { group: 2, title: "命令面板", icon: "command", file: "palette", sub: "Ctrl+K 跳转与命令", side: "CommandPalette", sideIcon: "code" },
        { group: 2, title: "搜索选择", icon: "search", file: "search-picker", sub: "锚定浮层, 服务端搜索与万行列表", side: "SearchPicker", sideIcon: "code" },
        { group: 2, title: "工具条与页头", icon: "sliders-horizontal", file: "toolbar", sub: "Toolbar、PageHeader 与 OptionSelect", side: "Toolbar", sideIcon: "code" },
        { group: 2, title: "检查器", icon: "panel-right", file: "inspector", sub: "右侧检查器" },
        { group: 2, title: "设置页", icon: "settings", file: "settings", sub: "分组设置列表", side: "SettingsPage", sideIcon: "code" },
        { group: 2, title: "性能概览", icon: "gauge", file: "overview", sub: "图表与统计" },
        { group: 2, title: "自动更新", icon: "download", file: "update", sub: "检查、下载与安装", status: "info" },
        { group: 2, title: "拓扑", icon: "route", file: "topology", sub: "节点与链路图" },
        { group: 2, title: "看图", icon: "image", file: "viewer", sub: "缩放与切换图片" },
        { group: 2, title: "播放器", icon: "play", file: "player", sub: "音乐与视频" },
        { group: 2, title: "灵动岛", icon: "audio-lines", file: "island", sub: "顶部浮动条" },
        { group: 2, title: "音频可视化", icon: "headphones", file: "audio", sub: "频谱、节拍与波形" },
        { group: 2, title: "桌面通知", icon: "inbox", file: "notices", sub: "桌面通知窗口", status: "success" },
        { group: 2, title: "文件", icon: "folder-tree", file: "files", sub: "文件管理视图", side: "ItemViewKit", sideIcon: "code" },
        { group: 2, title: "任务", icon: "layers", file: "tasks", sub: "后台任务面板", status: "warning" },
        { group: 2, title: "预览", icon: "eye", file: "preview", sub: "文件快速预览" },
        { group: 2, title: "下载", icon: "download", file: "downloads", sub: "任务行、分片图与速度曲线" },
        { group: 2, title: "新建下载", icon: "file-down", file: "new-download", sub: "文件树勾选与拖放" },
        { group: 2, title: "桌面", icon: "monitor", file: "desktop", sub: "托盘与桌面集成" },
        { group: 3, title: "应用外壳", icon: "app-window", file: "shell", sub: "窗口、侧栏、标题栏", side: "AppWindow · Sidebar", sideIcon: "app-window" },
        { group: 3, title: "外观", icon: "palette", file: "appearance", sub: "主题原语与预设", side: "ThemeEditor", sideIcon: "code" },
        { group: 3, title: "HX-UI 令牌", icon: "layers", file: "tokens", sub: "seed 皮肤、材质、字号阶" },
        { group: 3, title: "皮肤", icon: "layers", file: "skins", sub: "quiet · multica" },
        { group: 3, title: "Vetta 复刻", icon: "message-circle-lines", file: "replica", sub: "Open Vetta 对话窗口 1:1",
          windowTitle: "React鹈鹕骑车小游戏开发", chip: "ubuntu", chipIcon: "server" },
        { group: 3, title: "液态玻璃", icon: "sparkles", file: "liquid", sub: "Liquid Glass 材质", side: "LiquidGlass", sideIcon: "code" },
        { group: 3, title: "特效", icon: "droplets", file: "effects", sub: "透镜、融合、波纹、水面", side: "GlassLens · MergeGroup", sideIcon: "code" }
    ]
    function indexOf(file) { return pages.findIndex(p => p.file === file); }

    property bool floatingSidebar: false
    readonly property string galleryPreset: "Vetta"
    // shots: the frame is 1260 x 786 (Open Vetta's window) inside the 44 px demo-desktop margin
    width: shooting ? 1260 + 88 : 1200
    height: shooting ? 786 + 88 : 780
    visible: true
    // shots: an opaque margin, so the software renderer leaves no stale pixels around the frame
    color: shooting ? "#000000" : "transparent"
    title: "HX-UI Qt Gallery"
    titleText: pages[page].windowTitle || pages[page].title
    titleSize: Theme.fontSmall
    titleTopMargin: Theme.titleContentOffset // Vetta: centred 30 px down the 52 px bar; Codex: centred in 44
    titleChip: pages[page].chip || groups[pages[page].group]
    titleChipIcon: pages[page].chipIcon || "folder"
    readonly property bool replica: pages[page].file === "replica"
    commandPalette: jump
    // shots: a demo desktop around the window (HXUI_WALLPAPER or the bundled gradient), so the glass sidebar has a
    // wallpaper to sample; live, the Glass samples the real desktop wallpaper (or the compositor blurs)
    demoWallpaper: shooting ? (HxWallpaper.found ? "file://" + HxWallpaper.path : "qrc:/qt/qml/Gallery/assets/demo-wallpaper.png") : ""
    workbench: GalleryInspector { current: win.pages[win.page]; window: win }
    Component.onCompleted: {
        Theme.mode = startTheme;
        if (!shooting)
            Theme.engine.persistent = true; // the 外观 page's edits survive a restart
        if (shooting || (!Theme.engine.modified && Theme.engine.presetName === "HX"))
            Theme.engine.applyPreset(galleryPreset); // the gallery wears Open Vetta's look unless the user chose
    }

    // the Vetta 复刻 page wears Open Vetta's own title actions (share, pin, layout, panel) instead of the gallery's
    titleActions: [
        TitleBarButton { visible: win.replica; variant: "ghost"; size: Theme.controlHeightSm; iconSize: 15; iconName: "external-link"; tip: "分享" },
        TitleBarButton { visible: win.replica; variant: "ghost"; size: Theme.controlHeightSm; iconSize: 15; iconName: "pin"; tip: "置顶" },
        TitleBarButton { visible: win.replica; variant: "ghost"; size: Theme.controlHeightSm; iconSize: 15; iconName: "layout-dashboard"; tip: "布局" },
        TitleBarButton { visible: win.replica; variant: "ghost"; size: Theme.controlHeightSm; iconSize: 15; iconName: "panel-right"; tip: "面板"; active: true },
        TitleBarButton {
            visible: !win.replica
            variant: "ghost"; size: Theme.controlHeightSm; iconSize: Theme.sidebarIconSize
            iconName: "search"
            tip: "跳转 (Ctrl+K)"
            onClicked: win.openCommandPalette()
        },
        TitleBarButton {
            visible: !win.replica
            variant: "ghost"; size: Theme.controlHeightSm; iconSize: Theme.sidebarIconSize
            iconName: Theme.dark ? "sun" : "moon"
            tip: Theme.dark ? "亮色" : "暗色"
            // the theme changes as a circular wave from this button (ThemeTransition)
            onClicked: { const p = mapToItem(null, width / 2, height / 2); win.toggleTheme(p.x, p.y); }
        },
        TitleBarButton {
            visible: !win.replica
            variant: "ghost"; size: Theme.controlHeightSm; iconSize: Theme.sidebarIconSize
            iconName: "panel-right"
            active: win.workbenchOpen
            tip: win.workbenchOpen ? "收起检查器" : "打开检查器"
            onClicked: win.toggleWorkbench()
        }
    ]

    sidebar: GallerySidebar { gallery: win; floating: win.floatingSidebar }

    // the page area: PageHost crossfades between pages, incubates a new page off the click and keeps the last few
    // alive (hidden pages stop sampling); shots create synchronously and keep nothing, so every shot starts fresh
    PageHost {
        id: pageHost
        objectName: "pageHost" // --bench-switch reads currentKey
        anchors.fill: parent
        current: win.pages[win.page].file
        order: win.pages.map(p => p.file)
        asynchronous: !win.shooting
        cacheSize: win.shooting ? 0 : 4
        pages: ({
            layout: layoutPage, split: splitPage, tabs: tabsPage, controls: controls, data: data, feedback: feedback,
            editor: editor, icons: icons, brands: brands, checks: checks, overview: overview, update: update,
            topology: topology, viewer: viewer, player: player, island: island, audio: audioPage, notices: notices, files: filesPage,
            tasks: tasks, preview: preview, desktop: desktop, shell: shell, appearance: appearance,
            palette: palettePage, inspector: inspectorPage, settings: settingsPage, replica: replicaPage, liquid: liquidPage, charts: chartsPage, effects: effectsPage, motion: motionPage,
            downloads: downloadsPage, "new-download": newDownloadPage, "search-picker": searchPickerPage, tokens: tokensPage, skins: skinsPage, "file-icons": fileIconsPage, toolbar: toolbarPage,
            "metric-timeline": metricTimelinePage
        })
    }
    // live pages sample only while shown and settled (not during a switch, not while cached)
    function liveOn(file) { return !win.shooting && win.visible && pageHost.currentKey === file && !pageHost.transitioning; }
    Component { id: layoutPage; LayoutPage {} }
    Component { id: tokensPage; TokensPage {} }
    Component { id: skinsPage; SkinsPage {} }
    Component { id: fileIconsPage; FileIconsPage {} }
    Component { id: chartsPage; ChartsPage { live: win.liveOn("charts") } }
    Component { id: overview; OverviewPage { live: win.liveOn("overview") } }
    Component { id: controls; ControlsPage {} }
    Component { id: data; DataPage {} }
    Component { id: feedback; FeedbackPage {} }
    Component { id: editor; EditorPage {} }
    Component { id: update; UpdatePage {} }
    Component { id: icons; IconsPage {} }
    Component { id: desktop; DesktopPage {} }
    Component { id: brands; BrandsPage {} }
    Component { id: topology; TopologyPage { live: win.liveOn("topology") } }
    Component { id: viewer; ViewerPage {} }
    Component { id: player; PlayerPage {} }
    Component { id: island; IslandPage {} }
    Component { id: notices; NoticesPage {} }
    Component { id: filesPage; FilesPage {} }
    Component { id: audioPage; AudioPage {} }
    Component { id: checks; ChecksPage {} }
    Component { id: tabsPage; TabsPage {} }
    Component { id: splitPage; SplitPage {} }
    Component { id: tasks; TasksPage {} }
    Component { id: preview; PreviewPage {} }
    Component { id: shell; ShellPage { window: win } }
    Component { id: appearance; AppearancePage {} }
    Component { id: palettePage; PalettePage { window: win } }
    Component { id: searchPickerPage; SearchPickerPage {} }
    Component { id: toolbarPage; ToolbarPage {} }
    Component { id: metricTimelinePage; MetricTimelinePage {} }
    Component { id: inspectorPage; InspectorPage { window: win } }
    Component { id: settingsPage; SettingsDemoPage {} }
    Component { id: replicaPage; ReplicaPage {} }
    Component { id: liquidPage; LiquidGlassPage {} }
    Component { id: effectsPage; EffectsPage {} }
    Component { id: motionPage; MotionPage {} }
    Component { id: downloadsPage; DownloadsPage {} }
    Component { id: newDownloadPage; NewDownloadPage {} }

    ThemeTransition { id: themeFx }
    // x / y: where the wave starts, in window coordinates; none = the window centre (shortcut, command palette)
    function toggleTheme(x, y) { themeFx.toggle(x, y); }
    // a preset / material / primitive change as one cross-fade of the frozen window (ThemeTransition.crossFade)
    function restyle(change) { if (win.shooting) change(); else themeFx.crossFade(change); }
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
                       action: () => win.restyle(() => Theme.engine.reset()) });
            out.push({ group: "命令", title: "关于 HX-UI Qt", icon: "info", keywords: "about version", action: () => about.open() });
            for (const name of Theme.engine.presets)
                out.push({ group: "主题预设", title: name, subtitle: Theme.engine.presetName === name ? "当前" : "",
                           icon: "palette", keywords: "preset theme 主题 预设", action: () => win.restyle(() => Theme.engine.applyPreset(name)) });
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
        buttons: [ Button { text: "好的"; variant: "default"; onClicked: about.close() } ]
    }

    // ---- screenshot script ----
    function shotList() {
        const out = [];
        for (const theme of ["dark", "light"]) {
            for (let i = 0; i < pages.length; ++i)
                out.push({ theme: theme, page: i, file: theme + "-" + String(i + 1).padStart(2, "0") + "-" + pages[i].file });
            // extras (shots.js) are numbered after the pages, so a new page never collides with them
            Shots.extras.forEach((e, k) => out.push(Object.assign({}, e, { theme: theme, page: indexOf(e.on),
                file: theme + "-" + String(pages.length + k + 1).padStart(2, "0") + "-" + e.file })));
        }
        return out;
    }
    function prepareShot(shot) {
        Theme.mode = shot.theme;
        page = shot.page;
        const it = pageHost.currentItem;
        if (shot.extra === "dialog") it.openConfirm();
        else if (shot.extra === "menu") it.openMenu();
        else if (shot.extra === "toasts") it.burst();
        else if (shot.extra === "sideToasts") it.sideBurst();
        else if (shot.extra === "ctxMenu") it.openContext();
        else if (shot.extra === "chartHover") it.pinHover();
        else if ((shot.extra || "").startsWith("scroll")) it.contentY = Math.min(it.contentHeight - it.height, Number(shot.extra.slice(6)) * (it.height - 80));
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
        else if (shot.extra === "timePicker") it.openTime();
        else if (shot.extra === "sizeSort") it.sortBig();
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
        else if (shot.extra === "optionSelectOpen") it.openOptionSelect();
        else if ((shot.extra || "").startsWith("searchPicker")) it.openSearchPicker(shot.extra.slice(12).toLowerCase());
        else if (shot.extra === "editOther") it.editOther();
        else if (shot.extra === "metricAlt") it.showAlt();
        else if (shot.extra === "shellDemos") it.showDemos();
        else if (shot.extra === "classic") floatingSidebar = false;
        else if (shot.extra === "opaque") Theme.engine.setPrimitive(shot.theme, "translucentSidebar", false);
        else if (shot.extra === "translucent") Theme.engine.setPrimitive(shot.theme, "translucentSidebar", true);
        else if (shot.extra === "frosted") Theme.engine.applyPreset("Frosted");
        else if (shot.extra === "liquid") Theme.engine.applyPreset("Liquid Glass");
        else if (shot.extra === "codex") Theme.engine.applyPreset("HX");
        else if (shot.extra === "liquidPalette") { Theme.engine.applyPreset("Liquid Glass"); jump.open(); }
        else if (shot.extra === "liquidToasts") { Theme.engine.applyPreset("Liquid Glass"); it.burst(); }
        else if (shot.extra === "lens") it.placeLens();
        else if (shot.extra === "fxFlat") it.showFlat();
        else if (shot.extra === "fxHold") it.holdHalf();
        else if (shot.extra === "fxLiquid") { Theme.engine.applyPreset("Liquid Glass"); it.holdHalf(); }
        else if ((shot.extra || "").startsWith("seed")) it.showSeed(Number(shot.extra.slice(4) || 0));
        else if ((shot.extra || "").startsWith("skin:")) it.showSkin(shot.extra.slice(5));
        else if ((shot.extra || "").startsWith("motionOpen")) it.showAll(Number(shot.extra.slice(10) || 0));
    }
    function finishShot(shot) {
        if (pageHost.currentItem && pageHost.currentItem.closeAll) pageHost.currentItem.closeAll();
        clearToasts();
        toastPlacement = "";
        jump.close();
        sidebar.collapsed = false;
        floatingSidebar = false;
        workbenchOpen = false;
        Theme.brandOverride = "transparent";
        if (Theme.engine.modified || Theme.engine.presetName !== galleryPreset)
            Theme.engine.applyPreset(galleryPreset);
    }
}
