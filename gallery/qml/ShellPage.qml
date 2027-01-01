// 应用外壳: AppWindow, Sidebar, TitleBar, Workbench and the Ctrl+K hook, driven live on this window.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    required property var window
    title: "应用外壳"
    subtitle: "侧栏可折叠, 右侧检查器滑入, 标题栏只有面包屑和少量动作. 都在这个窗口上实时演示."

    function closeAll() { window.workbenchOpen = false; }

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
                onToggled: Theme.engine.setPrimitive(Theme.dark ? "dark" : "light", "translucentSidebar", checked)
            }
        }
    }

    Section {
        title: "侧栏条目"
        description: "选中是一块浅底, 没有左侧色条; 分组标题小而弱."
        Inset {
            tone: "sunken"
            Layout.maximumWidth: 280
            padding: Theme.space2
            spacing: 1
            SidebarSection { text: "曲库"; Layout.topMargin: Theme.space1 }
            SidebarItem { text: "全部歌曲"; iconName: "library"; count: 167; selected: true }
            SidebarItem { text: "最近播放"; iconName: "clock"; count: 24 }
            SidebarSection { text: "分组" }
            SidebarItem { text: "HXLoLi Studio"; image: Demo.studioIcon; count: 12 }
            SidebarItem { text: "HX Proxy"; image: Demo.icon; count: 3 }
        }
    }

    Section {
        title: "标题栏"
        description: "面包屑: 前面的层级弱, 当前位置用主文字色. 窗口按钮平时半透明."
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
