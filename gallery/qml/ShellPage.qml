// 应用外壳: AppWindow, Sidebar, TitleBar, Workbench and the Ctrl+K hook, driven live on this window.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    required property var window
    title: "应用外壳"
    subtitle: "侧栏、检查器与标题栏。"
    property int wbTab: 1
    property var wbTabs: [{ title: "文件", icon: "folder" }, { title: "Git", icon: "git-branch" },
                          { title: "浏览器", icon: "globe" }, { title: "终端", icon: "terminal" }]

    function closeAll() { window.workbenchOpen = false; }
    // a Staged block lands (and the column lays out) after the call: follow it until the user scrolls
    property Item scrollTarget: null
    function showDemos() { scrollTarget = items; scrollTo(items); }
    onContentHeightChanged: if (scrollTarget) scrollTo(scrollTarget)
    onMovementStarted: scrollTarget = null
    Connections { target: page.scrollTarget; function onYChanged() { page.scrollTo(page.scrollTarget); } }
    // below the first screen: built in stages after the switch (Staged)
    HxBackdropBlur { id: probe }

    Section {
        title: "窗口"
        surface: true
        SettingRow {
            title: "侧栏"
            text: "收起时宽度动画, 内容跟着重排; overlay 模式只重排一次, 侧栏从上面滑过"
            SegmentedControl {
                size: "sm"
                model: ["重排", "覆盖"]
                currentIndex: page.window.sidebarMotion === "overlay" ? 1 : 0
                onActivated: i => page.window.sidebarMotion = i === 1 ? "overlay" : "reflow"
            }
            Button { size: "sm"; text: page.window.sidebar.collapsed ? "展开" : "收起"; onClicked: page.window.toggleSidebar() }
        }
        SettingRow {
            divider: true
            title: "检查器 (Workbench)"
            text: "右侧面板, 从右边滑入; 关闭按钮或再次点击收起"
            ToggleSwitch { checked: page.window.workbenchOpen; onToggled: page.window.workbenchOpen = checked }
        }
        SettingRow {
            divider: true
            title: "命令面板"
            text: "Ctrl+K 打开; AppWindow.commandPalette 接任意有 open() 的浮层"
            Button { size: "sm"; iconName: "search"; text: "Ctrl K"; onClicked: page.window.openCommandPalette() }
        }
        SettingRow {
            divider: true
            title: "半透明侧栏"
            text: "主题原语 translucentSidebar; 合成器支持模糊时透出桌面"
            ToggleSwitch {
                checked: Theme.translucentSidebar
                onToggled: { const on = checked; page.window.restyle(() => Theme.engine.setPrimitive(Theme.dark ? "dark" : "light", "translucentSidebar", on)); }
            }
        }
        SettingRow {
            divider: true
            title: "背景模糊 (backdropBlur)"
            text: !page.window.backdropBlur ? "关: 侧栏是不透明的浅色调"
                  : probe.available ? "开: KWin 模糊侧栏后面的桌面, 跟着收起与缩放更新"
                  : "开: 本构建或合成器没有 KWin 模糊, 侧栏取样桌面壁纸做模糊 (不会全透明)"
            ToggleSwitch { checked: page.window.backdropBlur; onToggled: page.window.backdropBlur = checked }
        }
    }

    Staged {
        id: items
        stage: 1
        Section {
            title: "侧栏条目"
            description: "15px 条目, 行高宽松; 选中是一块很浅的圆角底, 没有边框和色条. 分组标题带数量, 条目可以两行, 右侧状态点."
            RowLayout {
                spacing: Theme.space5
                Inset {
                    tone: "sunken"
                    Layout.preferredWidth: 280
                    Layout.alignment: Qt.AlignTop
                    padding: Theme.space2
                    spacing: 2
                    SidebarSection { text: "需要你"; count: 1; Layout.topMargin: Theme.space1 }
                    SidebarItem { text: "回答澄清问题"; subtitle: "无项目"; subtitleIcon: "inbox"; status: "warning"; selected: true }
                    SidebarSection { text: "进行中"; count: 1 }
                    SidebarItem { text: "30 轮工具调用测试"; subtitle: "无项目"; subtitleIcon: "inbox"; status: "busy" }
                    SidebarSection { text: "未读"; count: 1 }
                    SidebarItem { text: "桌面上有什么"; subtitle: "hx-proxy"; subtitleIcon: "folder"; status: "success" }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.space3
                        TitleBarButton { variant: "ghost"; iconName: "settings"; tip: "设置" }
                        Item { Layout.fillWidth: true }
                        SidebarSwitcher { model: ["vetta", "hx-proxy", "studio"] ; onActivated: i => currentIndex = i }
                        Item { Layout.fillWidth: true }
                        TitleBarButton { variant: "ghost"; iconName: "filter"; tip: "筛选" }
                    }
                }
                Inset {
                    tone: "sunken"
                    Layout.preferredWidth: 280
                    Layout.alignment: Qt.AlignTop
                    padding: Theme.space2
                    spacing: 2
                    SidebarItem { text: "新会话"; iconName: "pencil" }
                    SidebarItem { text: "能力"; iconName: "layout-grid"; selected: true }
                    SidebarItem { text: "设计"; iconName: "palette" }
                    SidebarSection { text: "曲库"; count: 2 }
                    SidebarItem { text: "全部歌曲"; iconName: "library"; count: 167 }
                    SidebarItem { text: "最近播放"; iconName: "clock"; count: 24 }
                    SidebarSection { text: "分组" }
                    SidebarItem { text: "HXLoLi Studio"; image: Demo.studioIcon; count: 12 }
                    SidebarItem { text: "HX Proxy"; image: Demo.icon; badge: "新" }
                }
            }
        }
    }
    Staged {
        stage: 2
        Section {
            title: "工作台标签"
            description: "Workbench.tabs: 小图标 + 标题 + 关闭, 当前标签一块浅底; 末尾可加 +. 左右方向键切换, Delete 关闭."
            Inset {
                tone: "subtle"
                padding: Theme.space2
                WorkbenchTabs {
                    Layout.fillWidth: true
                    tabs: page.wbTabs
                    currentIndex: page.wbTab
                    addable: true
                    onActivated: i => page.wbTab = i
                    onCloseRequested: i => {
                        page.wbTabs = page.wbTabs.filter((t, k) => k !== i);
                        page.wbTab = Math.min(page.wbTab, page.wbTabs.length - 1);
                    }
                    onAddRequested: page.wbTabs = page.wbTabs.concat([{ title: "新标签", icon: "file" }])
                }
            }
        }
    }
    Staged {
        stage: 3
        Section {
            title: "标题栏"
            description: "标题加一行弱色副标题; 右侧动作是 36px 的灰色圆按钮 (TitleBarButton). 窗口按钮是安静的圆形幽灵按钮."
            Inset {
                tone: "subtle"
                padding: 0
                TitleBar {
                    Layout.fillWidth: true
                    window: page.window
                    text: "对话"
                    subtitle: "一般对话"
                    showMinimize: false; showMaximize: false; showClose: false
                    TitleBarButton { iconName: "pin"; tip: "固定" }
                    TitleBarButton { iconName: "panel-right"; tip: "工作台" }
                }
            }
            Inset {
                tone: "subtle"
                padding: 0
                TitleBar {
                    Layout.fillWidth: true
                    window: page.window
                    crumbs: ["面板", "文件", "Pictures"]
                    showMinimize: false; showMaximize: false; showClose: false
                    IconButton { iconName: "search"; size: Theme.controlHeightSm }
                    IconButton { iconName: "ellipsis"; size: Theme.controlHeightSm }
                }
            }
        }
    }
}
