// 交互过渡: the interaction / transition primitives on real controls. AnimatedContainer (a card's rows, the
// CommandPalette drilling into a sub-list, MenuPopup unfolding level by level), SafeTriangle (Menu / ContextMenuArea
// submenus), SnapGuides + SplitGrip (cards dragged and resized on a canvas, SplitPane and SplitView dividers),
// ExpandTransition (SearchField growing into filters and suggestions, the palette opening from its button, a stacked
// Toaster opening into a list), MorphPill (a glass capsule morphing into a live chart) and Genie (a Dialog pouring
// out of and back into its button). Theme.popupMotion switches every Dialog / CommandPalette at once.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "交互过渡"
    subtitle: "弹簧过渡、安全三角、吸附参考线、从原点展开与神灯。"
    property int rows: 2
    property var cpu: [12, 18, 15, 22, 30, 26, 24, 31, 28, 35, 33, 29]
    readonly property var motions: ["scale", "expand", "genie"]
    // screenshot hook: everything in its open state, scrolled to part 0 (top), 1 (snapping, search, toasts), 2 (pill)
    function showAll(part) {
        rows = 4;
        levels.openAt(330, 0);
        levels.activate(2);
        search.forceActiveFocus();
        pill.expanded = true;
        for (const s of ["已复制链接", "下载完成: report.pdf", "同步成功"])
            toasts.show(s, "success", 600000);
        toasts.expand();
        contentY = part === 1 ? Math.min(contentHeight - height, snapDemo.y) : part === 2 ? Math.max(0, contentHeight - height) : 0;
    }
    function closeAll() {
        levels.close(); pill.expanded = false; toasts.clear(); toasts.collapse(); Theme.popupMotion = "scale";
    }

    Demo {
        name: "AnimatedContainer · 高度随内容弹簧过渡"
        RowLayout {
            spacing: Theme.space4
            SegmentedControl { size: "sm"; model: ["2 行", "4 行", "6 行"]; currentIndex: page.rows / 2 - 1
                               onActivated: i => page.rows = (i + 1) * 2 }
            Button { id: paletteButton; size: "sm"; variant: "soft"; iconName: "command"; text: "命令面板 (从按钮展开)"
                     onClicked: page.popup("palette").open() }
            Button { id: menuButton; size: "sm"; variant: "soft"; iconName: "ellipsis"; text: "逐层菜单"
                     onClicked: levels.visible ? levels.close() : levels.openAt(330, 0) }
        }
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(card.height, 250)
            PopupSurface {
                id: card
                width: 300
                height: box.height + 2 * Theme.space3
                radius: Theme.radiusLg
                AnimatedContainer {
                    id: box
                    x: Theme.space3; y: Theme.space3
                    width: parent.width - 2 * Theme.space3
                    animateWidth: false
                    Column {
                        width: box.width
                        Repeater {
                            model: page.rows
                            KeyValueRow { required property int index; width: box.width; key: "条目 " + (index + 1); value: (index + 1) * 12 + " MB" }
                        }
                    }
                }
            }
            MenuPopup {
                id: levels
                x: 330
                model: [ { id: 1, label: "打开", icon: "external-link" }, { separator: true },
                         { id: 2, label: "更多", icon: "ellipsis", children: [ { id: 3, label: "关于", icon: "info" },
                           { id: 4, label: "设置", icon: "settings" }, { id: 5, label: "反馈", icon: "message-square" },
                           { id: 6, label: "日志", icon: "file-text" } ] } ]
            }
        }
    }

    Demo {
        name: "SafeTriangle · 子菜单斜穿不误关"
        RowLayout {
            spacing: Theme.space4
            Button { id: fileButton; size: "sm"; text: "文件"; iconName: "folder"; onClicked: fileMenu.popup(fileButton, 0, fileButton.height + 4) }
            Rectangle {
                implicitWidth: 260; implicitHeight: 56
                radius: Theme.radiusMd
                color: Theme.muted
                Text { anchors.centerIn: parent; text: "右键这里 (ContextMenuArea)"; color: Theme.textSecondary; font.pixelSize: Theme.fontBody }
                ContextMenuArea { anchors.fill: parent; menu: fileMenu }
            }
        }
        Menu {
            id: fileMenu
            model: [ { id: "new", text: "新建", icon: "plus", children: [ { id: "f", text: "文件" }, { id: "d", text: "文件夹" },
                       { id: "l", text: "链接" }, { id: "t", text: "模板" }, { id: "s", text: "快捷方式" } ] },
                     { id: "open", text: "打开", icon: "folder-open" }, { id: "copy", text: "复制", icon: "copy", shortcut: "Ctrl+C" },
                     { id: "share", text: "分享", icon: "send", children: [ { id: "m", text: "邮件" }, { id: "k", text: "链接" } ] },
                     { separator: true }, { id: "del", text: "删除", icon: "trash", danger: true } ]
        }
    }

    Demo {
        id: snapDemo
        name: "SnapGuides · SplitGrip · 拖动与分栏吸附"
        Rectangle {
            id: canvas
            Layout.fillWidth: true
            implicitHeight: 220
            radius: Theme.radiusLg
            color: "transparent"
            border.width: Theme.hairline
            border.color: Theme.border
            Repeater {
                id: cards
                model: [ { x: 24, y: 24, w: 140, h: 80, t: "面板 A" }, { x: 230, y: 90, w: 120, h: 96, t: "面板 B" },
                         { x: 420, y: 36, w: 150, h: 70, t: "面板 C" } ]
                delegate: PopupSurface {
                    id: c
                    required property var modelData
                    property real x0
                    property real y0
                    property real w0
                    x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
                    radius: Theme.radiusMd
                    Text { anchors.centerIn: parent; text: c.modelData.t; color: Theme.textPrimary; font.pixelSize: Theme.fontBody }
                    DragHandler {
                        target: null
                        onActiveChanged: if (active) { c.x0 = c.x; c.y0 = c.y; } else guides.clear()
                        onTranslationChanged: if (active) {
                            const p = guides.snapRect(c, c.x0 + translation.x, c.y0 + translation.y, c.width, c.height);
                            c.x = p.x; c.y = p.y;
                        }
                    }
                    Rectangle { // resize grip: the right edge snaps to the other cards' edges
                        anchors.right: parent.right; anchors.bottom: parent.bottom
                        width: 12; height: 12; radius: 3
                        color: Theme.borderStrong
                        DragHandler {
                            target: null
                            cursorShape: Qt.SizeFDiagCursor
                            onActiveChanged: if (active) c.w0 = c.width; else guides.clear()
                            onTranslationChanged: if (active) {
                                const right = guides.snapEdge(c.x + c.w0 + translation.x, guides.linesOf(c).xs, true);
                                c.width = Math.max(60, right - c.x);
                            }
                        }
                    }
                }
            }
            SnapGuides { id: guides; anchors.fill: parent; items: cards.count ? [cards.itemAt(0), cards.itemAt(1), cards.itemAt(2)] : []
                         xLines: [canvas.width / 2]; yLines: [canvas.height / 2] }
        }
        SplitPane {
            Layout.fillWidth: true
            Layout.preferredHeight: 120
            snapRatios: [0.25, 0.5, 0.75]
            Rectangle { color: Theme.muted; radius: Theme.radiusSm; Text { anchors.centerIn: parent; text: "吸附 25% / 50% / 75%"; color: Theme.textSecondary } }
            Rectangle { color: Theme.muted; radius: Theme.radiusSm }
        }
        B.SplitView {
            Layout.fillWidth: true
            Layout.preferredHeight: 90
            handle: SplitGrip { orientation: Qt.Horizontal }
            Rectangle { implicitWidth: 200; color: Theme.muted; radius: Theme.radiusSm; Text { anchors.centerIn: parent; text: "B.SplitView + SplitGrip"; color: Theme.textSecondary } }
            Rectangle { color: Theme.muted; radius: Theme.radiusSm }
        }
    }

    Demo {
        name: "ExpandTransition · 搜索展开与通知堆叠"
        RowLayout {
            spacing: Theme.space4
            Layout.alignment: Qt.AlignTop
            SearchField {
                id: search
                Layout.alignment: Qt.AlignTop
                width: implicitWidth
                expandedWidth: 340
                placeholderText: "搜索组件…"
                filters: ["组件", "命令", "设置"]
                suggestions: ["主题预设", { text: "分栏", icon: "columns-2" }, { text: "命令面板", icon: "command" }]
            }
            Button { size: "sm"; variant: "soft"; iconName: "bell"; text: "来一条通知"
                     onClicked: toasts.show(["已复制链接", "下载完成", "同步成功", "已保存"][Math.floor(Math.random() * 4)], "success", 8000) }
        }
        Item {
            Layout.fillWidth: true
            implicitHeight: 230
            Toaster { id: toasts; stacked: true; placement: "bottom-right"; bottomMargin: 8; maxCount: 4 }
        }
    }

    Demo {
        name: "MorphPill · 玻璃胶囊展开成实时图表"
        Item {
            Layout.fillWidth: true
            implicitHeight: 250
            MorphPill {
                id: pill
                iconName: "cpu"; text: "CPU"; value: page.cpu[page.cpu.length - 1] + "%"
                panelWidth: 360; panelHeight: 220
                panel: Component { LineChart { series: [{ name: "CPU", values: page.cpu }]; area: true; unit: "%"; legendSpace: false } }
            }
            Timer { // samples only while the panel is open: nothing redraws at rest
                running: pill.expanded && !Theme.reducedMotion
                interval: 800; repeat: true
                onTriggered: page.cpu = page.cpu.slice(1).concat([Math.round(15 + Math.random() * 25)])
            }
        }
    }

    Demo {
        name: "Genie · 对话框神灯过渡"
        RowLayout {
            spacing: Theme.space4
            Button { id: genieButton; text: "神灯打开"; iconName: "sparkles"; variant: "default"; onClicked: page.popup("genie").open() }
            Button { id: expandButton; text: "从按钮展开"; iconName: "expand"; onClicked: page.popup("expand").open() }
            Text { text: "Theme.popupMotion"; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
            SegmentedControl { size: "sm"; model: page.motions; currentIndex: page.motions.indexOf(Theme.popupMotion)
                               onActivated: i => Theme.popupMotion = page.motions[i] }
        }
    }

    // the two dialogs and the palette are made on first open: a switch here does not build three popups nobody opened
    property var popups: ({})
    function popup(name) {
        if (!popups[name])
            popups[name] = ({ genie: genieDialogC, expand: expandDialogC, palette: paletteC })[name].createObject(page);
        return popups[name];
    }
    Component {
        id: genieDialogC
        Dialog { id: genieDialog; motion: "genie"; origin: genieButton; title: "神灯对话框"; iconName: "sparkles"
                 text: "从按钮倒出来, 关闭时吸回按钮里 (软件渲染下退回缩放)."
                 buttons: [ Button { text: "关闭"; variant: "default"; onClicked: genieDialog.close() } ] }
    }
    Component {
        id: expandDialogC
        Dialog { id: expandDialog; motion: "expand"; origin: expandButton; title: "从原点展开"; iconName: "expand"
                 text: "ExpandTransition: 从按钮的位置与圆角长成对话框, 关闭时收回去."
                 buttons: [ Button { text: "关闭"; variant: "default"; onClicked: expandDialog.close() } ] }
    }
    Component {
        id: paletteC
        CommandPalette {
            id: palette
            motion: "expand"
            origin: paletteButton
            model: [ { group: "页面", title: "交互过渡", icon: "sparkles" },
                     { group: "命令", title: "主题", icon: "palette", subtitle: "进入下一级", children: [
                         { title: "暗色", icon: "moon", action: () => Theme.mode = "dark" }, { title: "亮色", icon: "sun", action: () => Theme.mode = "light" },
                         { title: "跟随系统", icon: "monitor", action: () => Theme.mode = "system" } ] },
                     { group: "命令", title: "弹出动效", icon: "sparkles", children: page.motions.map(m => ({ title: m, action: () => Theme.popupMotion = m })) } ]
        }
    }
}
