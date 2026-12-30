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
    function closeAll() { confirm.close(); form.close(); }

    title: "反馈与浮层"
    subtitle: "提示条, 通知, 进度, 空状态与对话框. 浮层画在窗口 overlay 上, 不会被卡片裁掉."

    Section {
        name: "Banner"
        note: "info / success / warning / error; 可带操作与关闭"
        Banner { tone: "info"; title: "发现新版本 0.5.0"; text: "包含 TUN 模式与新的节点卡片."; actionText: "查看" }
        Banner { tone: "success"; title: "订阅已更新"; text: "42 个节点, 用时 1.2 秒." ; dismissible: true }
        Banner { tone: "warning"; title: "订阅还剩 3 天到期"; actionText: "续费"; dismissible: true }
        Banner { tone: "error"; title: "配置无法加载"; text: "第 10 行: 缩进必须是 2 个空格 (mapping values are not allowed here)." }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Section {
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
                Button { text: "悬停看提示"; kind: "ghost"; tip: "提示画在窗口 overlay 上" }
            }
        }
        Section {
            name: "ProgressBar · SegmentBar · Spinner"
            note: "确定进度与不确定进度; 分段条按比例分成几份 (悬停看每份); 只在可见时转动"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            ProgressBar { Layout.fillWidth: true; value: 0.62 }
            ProgressBar { Layout.fillWidth: true; value: 0.9; tone: "success" }
            ProgressBar { Layout.fillWidth: true; indeterminate: true; tone: "warning" }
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
                Spinner { size: 22; color: Theme.info }
                Spinner { size: 28; color: Theme.mutedForeground }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Section {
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
        Section {
            name: "Dialog · ConfirmDialog"
            note: "模态对话框: Esc 或点背景关闭; 危险操作用红色确认"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Flow {
                Layout.fillWidth: true
                spacing: Theme.space2
                Button { text: "删除订阅…"; kind: "danger"; iconName: "trash"; onClicked: confirm.open() }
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
            Button { text: "取消"; onClicked: form.close() },
            Button { text: "添加"; kind: "primary"; onClicked: { form.close(); win.toast("订阅已添加", "success"); } }
        ]
    }
}
