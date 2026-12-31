// 竖排标签: VerticalTabBar over a ListModel of open folders, the way a file manager keeps many tabs; the page
// owns the model and answers the bar's signals (close, move, new).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property int current: 1
    property string last: "—"
    property int made: 0

    title: "竖排标签"
    subtitle: "VerticalTabBar: 图标 + 标题, 悬停出现 ×, 中键关闭, 拖动排序, 末尾 + 新建; ↑↓ / Ctrl+Tab 切换, Ctrl+↑↓ 移动, Delete 关闭"

    ListModel {
        id: tabs
        ListElement { title: "下载"; icon: "download"; path: "~/Downloads" }
        ListElement { title: "图片"; icon: "image"; path: "~/Pictures" }
        ListElement { title: "2026 东京 旅行 原片与导出 (RAW + JPEG)"; icon: "folder"; path: "~/Pictures/2026/东京 旅行 原片与导出 (RAW + JPEG)" }
        ListElement { title: "HX-UI-Qt"; icon: "code"; path: "~/code/HX-UI-Qt" }
        ListElement { title: "音乐"; icon: "music"; path: "~/Music" }
        ListElement { title: "移动硬盘"; icon: "hard-drive"; path: "/run/media/hx/T7" }
    }

    Section {
        name: "VerticalTabBar"
        note: "模型驱动: 标签栏只发 activated / closeRequested / moved / newRequested, 由页面改模型"
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 330
            spacing: Theme.space4
            Rectangle {
                Layout.preferredWidth: 232
                Layout.fillHeight: true
                radius: Theme.radiusMd
                color: Theme.sidebar
                border.color: Theme.sidebarBorder
                VerticalTabBar {
                    id: bar
                    anchors.fill: parent
                    anchors.margins: Theme.space2
                    model: tabs
                    tipRole: "path"
                    currentIndex: page.current
                    onActivated: i => { page.current = i; page.last = "activated(" + i + ")"; }
                    onCloseRequested: i => {
                        tabs.remove(i);
                        page.current = Math.min(page.current > i ? page.current - 1 : page.current, tabs.count - 1);
                        page.last = "closeRequested(" + i + ")";
                    }
                    onMoved: (from, to) => {
                        tabs.move(from, to, 1);
                        page.current = bar.indexAfterMove(page.current, from, to);
                        page.last = "moved(" + from + ", " + to + ")";
                    }
                    onNewRequested: {
                        tabs.append({ title: "新标签 " + (++page.made), icon: "folder", path: "~" });
                        page.current = tabs.count - 1;
                        page.last = "newRequested()";
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.space2
                Text {
                    text: page.current >= 0 && page.current < tabs.count ? tabs.get(page.current).title : "没有标签"
                    color: Theme.foreground
                    font.pixelSize: Theme.fontLarge
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: page.current >= 0 && page.current < tabs.count ? tabs.get(page.current).path : ""
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontSmall
                    elide: Text.ElideMiddle
                    Layout.fillWidth: true
                }
                KeyValueRow { Layout.fillWidth: true; key: "标签数"; value: bar.count; mono: true }
                KeyValueRow { Layout.fillWidth: true; key: "currentIndex"; value: bar.currentIndex; mono: true }
                KeyValueRow { Layout.fillWidth: true; key: "最后的信号"; value: page.last; mono: true }
                Item { Layout.fillHeight: true }
            }
        }
    }

    Section {
        name: "固定标签"
        note: "closable: false, showNew: false, reorderable: false; 数组模型, switchShortcuts: false (一个窗口只让一个标签栏响应 Ctrl+Tab)"
        VerticalTabBar {
            Layout.preferredWidth: 220
            Layout.preferredHeight: implicitHeight
            closable: false
            showNew: false
            reorderable: false
            switchShortcuts: false
            iconRole: "icon"
            model: [{ title: "主页", icon: "house" }, { title: "最近", icon: "clock" }, { title: "收藏", icon: "star" }]
        }
    }
}
