// 反馈与浮层: Banner, Toaster, ProgressBar, SegmentBar, Spinner, EmptyState, Tooltip, Dialog / ConfirmDialog.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    function openConfirm() { confirm.open(); }
    function burst() {
        win.toast("订阅已更新: 42 个节点", "success");
        win.toast("系统代理已开启", "info");
        win.toast("连接 hk1.example.com 失败: 超时", "error");
    }
    function sideBurst() {
        win.toastPlacement = "right";
        burst();
    }
    property Item ctxRow: null
    function openContext() { if (ctxRow) ctxRow.openAt(140, 18, true); }
    function closeAll() { confirm.close(); form.close(); rowMenu.close(); }
    readonly property var placements: ["bottom", "bottom-right", "top-right", "top", "right", "left"]

    title: "反馈与浮层"
    subtitle: "提示、通知、进度与对话框。"

    Demo {
        name: "Banner"
        note: "info / success / warning / destructive; 可带操作与关闭"
        Banner { tone: "info"; title: "发现新版本 0.5.0"; text: "包含 TUN 模式与新的节点卡片."; actionText: "查看" }
        Banner { tone: "success"; title: "订阅已更新"; text: "42 个节点, 用时 1.2 秒." ; dismissible: true }
        Banner { tone: "warning"; title: "订阅还剩 3 天到期"; actionText: "续费"; dismissible: true }
        Banner { tone: "destructive"; title: "配置无法加载"; text: "第 10 行: 缩进必须是 2 个空格 (mapping values are not allowed here)." }
    }

    Demo {
        id: ctx
        name: "ContextMenuArea · 右键菜单"
        note: "右键或 Menu 键 / Shift+F10 在指针处打开菜单, 先选中所在行; 输入框自带 剪切 / 复制 / 粘贴 / 全选"
        property int picked: 0
        InsetGroup {
            Layout.fillWidth: true
            Repeater {
                model: ["黄昏.jpg", "城市夜景.png", "旅行笔记.md"]
                delegate: Rectangle {
                    id: fileRow
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: Theme.controlHeight + 4
                    radius: Theme.radiusMd
                    color: ctx.picked === index ? Theme.selected : "transparent"
                    activeFocusOnTab: true
                    FocusRing { shown: fileRow.activeFocus; radius: fileRow.radius }
                    Text { anchors.verticalCenter: parent.verticalCenter; x: Theme.space3; text: fileRow.modelData; color: Theme.textPrimary; font.pixelSize: Theme.fontBody }
                    ContextMenuArea {
                        id: rowArea
                        anchors.fill: parent
                        menu: rowMenu
                        onOpening: { ctx.picked = fileRow.index; fileRow.forceActiveFocus(); }
                        Component.onCompleted: if (fileRow.index === 1) page.ctxRow = rowArea
                    }
                }
            }
        }
        TextField { Layout.fillWidth: true; text: "右键这里: 剪切 / 复制 / 粘贴 / 全选" }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            name: "Toaster · Tooltip"
            note: "窗口底部 (或 toastPosition: top 时顶部) 堆叠的短通知, 可带一个操作按钮如 撤销; 悬停提示延迟出现"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Flow {
                Layout.fillWidth: true
                spacing: Theme.space2
                Button { text: "成功通知"; iconName: "circle-check"; onClicked: win.toast("已复制到剪贴板", "success") }
                Button { text: "错误通知"; iconName: "circle-x"; onClicked: win.toast("下载失败: 校验不符", "error") }
                Button { text: "可撤销通知"; iconName: "trash-2"; onClicked: win.toast("已移到回收站: 黄昏.jpg", "info", 6000, "撤销", () => win.toast("已恢复", "success")) }
                Button { text: "悬停看提示"; variant: "ghost"; tip: "提示画在窗口 overlay 上" }
            }
            // placement: bottom centre (default), corners, or sliding in from the right / left edge
            SegmentedControl {
                size: "sm"
                model: ["底部", "右下", "右上", "顶部", "右侧", "左侧"]
                currentIndex: Math.max(0, page.placements.indexOf(win.toastPlacement || "bottom"))
                onActivated: i => win.toastPlacement = page.placements[i]
            }
            Button { text: "连发三条"; iconName: "bell"; variant: "soft"; onClicked: page.burst() }
        }
        Demo {
            name: "ProgressBar · SegmentBar · Spinner"
            note: "确定进度与不确定进度; 分段条按比例分成几份 (悬停看每份); 只在可见时转动"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            ProgressBar { Layout.fillWidth: true; value: 0.62 }
            ProgressBar { Layout.fillWidth: true; value: 0.9; tone: "success" }
            ProgressBar { Layout.fillWidth: true; indeterminate: true }
            SegmentBar {
                Layout.fillWidth: true
                legend: true
                segments: [{ label: "可用", value: 84, tone: "success" }, { label: "不通", value: 12, tone: "danger" },
                           { label: "未测", value: 4, tone: "neutral" }]
            }
            SegmentBar {
                Layout.fillWidth: true
                thickness: 4
                segments: [{ value: 2334, tone: "success" }, { value: 4666, tone: "danger" }, { value: 0, tone: "neutral" }]
            }
            Row {
                spacing: Theme.space4
                Spinner { size: 16 }
                Spinner { size: 22; color: Theme.textPrimary }
                Spinner { size: 28; color: Theme.brand }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            name: "EmptyState"
            note: "列表或页面为空时"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            EmptyState {
                Layout.fillWidth: true
                Layout.topMargin: Theme.space3
                Layout.bottomMargin: Theme.space3
                iconName: "inbox"
                title: "还没有订阅"
                text: "粘贴订阅地址, 或者从剪贴板导入配置文件."
                actionText: "添加订阅"
                actionIcon: "plus"
                onAction: form.open()
            }
        }
        Demo {
            name: "Dialog · ConfirmDialog"
            note: "模态对话框: Esc 或点背景关闭; 危险操作用红色确认"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Flow {
                Layout.fillWidth: true
                spacing: Theme.space2
                Button { text: "删除订阅…"; variant: "destructive-secondary"; iconName: "trash"; onClicked: confirm.open() }
                Button { text: "添加订阅…"; iconName: "plus"; onClicked: form.open() }
            }
        }
    }

    ConfirmDialog {
        id: confirm
        title: "删除订阅「HX Cloud」?"
        text: "订阅下的 42 个节点会一起删掉, 正在使用的连接会断开. 这一步不能撤销."
        confirmText: "删除"
        danger: true
        onAccepted: win.toast("已删除订阅", "success")
    }
    Dialog {
        id: form
        title: "添加订阅"
        text: "粘贴订阅地址; 名称留空时用订阅里的名字."
        TextField { Layout.fillWidth: true; iconName: "link"; placeholderText: "https://…" }
        TextField { Layout.fillWidth: true; iconName: "tag"; placeholderText: "名称 (可选)" }
        RowLayout {
            ToggleSwitch { checked: true }
            Text { text: "每 12 小时自动更新"; color: Theme.mutedForeground; font.pixelSize: Theme.fontBody }
        }
        buttons: [
            Button { text: "取消"; variant: "ghost"; onClicked: form.close() },
            Button { text: "添加"; variant: "default"; onClicked: { form.close(); win.toast("订阅已添加", "success"); } }
        ]
    }
    Menu {
        id: rowMenu
        MenuItem { text: "打开"; iconName: "folder-open"; shortcut: "Enter" }
        MenuItem { text: "复制"; iconName: "copy"; shortcut: "Ctrl+C"; onTriggered: win.toast("已复制", "success") }
        MenuItem { text: "重命名"; iconName: "pencil"; shortcut: "F2" }
        MenuItem { text: "在文件夹中显示"; iconName: "folder"; shortcut: "Ctrl+Alt+R" }
        MenuSeparator {}
        MenuItem { text: "删除…"; iconName: "trash-2"; shortcut: "Delete"; danger: true }
    }
}
