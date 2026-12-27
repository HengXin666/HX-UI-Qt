// 桌面通知: NoticeCard, NoticeStack / NoticeWindow driven by a NoticeHost, the island handoff (ScriptedHandoff
// stands in for a dynamic island) and the placement math on a two-screen desktop with panels.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property int posted: 0
    function seed() { // screenshots: one notice per kind, the island offline so all of them show
        island.available = false;
        host.post({ title: "需要授权", text: "pacman · 需要授权才能安装软件包\npacman -Syu", icon: "shield", tone: "warning",
                    actions: [{ id: "deny", label: "拒绝", style: "danger" }, { id: "allow", label: "允许", style: "primary" }] });
        host.post({ title: "已同步 42 个节点", text: "6 秒后自动消失, 悬停时暂停", icon: "circle-check", tone: "success",
                    timeoutMs: 600000 });
    }
    function closeAll() { for (const k of host.model ? keysOf() : []) host.withdraw(k); desktop.checked = false; }
    function keysOf() { const out = []; for (let i = 0; i < stateList.count; ++i) out.push(stateList.itemAt(i).noticeKey); return out; }

    title: "桌面通知"
    subtitle: "窗口之外的通知卡片: 选用户正在用的屏幕, 放在面板下方的角落, 可交给灵动岛处理, 每条只被回答一次."

    NoticeHost {
        id: host
        handoff: island
        onResolved: (key, action, source) => win.toast(key + " → " + action + (source === "handoff" ? " (岛上)" : " (卡片)"), "info")
    }
    ScriptedHandoff { id: island; available: true; autoAccept: quick.checked; acceptDelay: 120 }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Section {
            name: "NoticeCard"
            note: "info / success / warning / danger; 操作按钮, 关闭, 可放输入框 (密码卡片会拿键盘焦点)"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            NoticeCard {
                Layout.fillWidth: true
                title: "高风险操作需要授权"; iconName: "shield"; tone: "danger"
                text: "rm · 删除 /etc 下的文件\nrm -rf /etc/pacman.d/hooks"
                actions: [{ id: "deny", label: "拒绝", style: "danger" }, { id: "open", label: "详情", style: "plain" }]
            }
            NoticeCard {
                Layout.fillWidth: true
                title: "输入密码"; iconName: "lock"; tone: "info"
                text: "以 root 身份运行 systemctl restart sshd"
                actions: [{ id: "cancel", label: "取消", style: "plain" }, { id: "ok", label: "认证", style: "primary" }]
                TextField { Layout.fillWidth: true; placeholderText: "密码"; echoMode: TextInput.Password }
            }
        }
        Section {
            id: demo
            name: "NoticeHost · NoticeStack"
            note: "岛在线时卡片先交给岛 (300 ms 内没确认就自己显示); 岛上 打开 会把卡片也显示出来"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Flow {
                Layout.fillWidth: true
                spacing: Theme.space2
                Button {
                    text: "授权请求"; iconName: "shield"; kind: "primary"
                    onClicked: host.post({ key: "req" + (++page.posted), title: "需要授权", icon: "shield", tone: "warning",
                        text: "pacman -S base-devel", actions: [{ id: "deny", label: "拒绝", style: "danger" }, { id: "allow", label: "允许", style: "primary" }] })
                }
                Button {
                    text: "6 秒提示"; iconName: "bell"
                    onClicked: host.post({ title: "订阅已更新", text: "42 个节点", icon: "circle-check", tone: "success", timeoutMs: 6000, handoff: false })
                }
                Button {
                    text: "密码卡片"; iconName: "lock"
                    onClicked: host.post({ title: "输入密码", text: "只在卡片里输入, 不交给岛", icon: "lock", keyboard: true,
                        actions: [{ id: "cancel", label: "取消", style: "plain" }] })
                }
            }
            RowLayout {
                spacing: Theme.space2
                ToggleSwitch { id: online; checked: island.available; onToggled: island.available = checked }
                Text { text: "灵动岛在线"; color: Theme.foreground; font.pixelSize: Theme.fontBody }
                Item { width: Theme.space3 }
                ToggleSwitch { id: quick; checked: true }
                Text { text: "岛及时确认"; color: Theme.foreground; font.pixelSize: Theme.fontBody }
                Item { width: Theme.space3 }
                ToggleSwitch { id: desktop }
                Text { text: "桌面窗口"; color: Theme.foreground; font.pixelSize: Theme.fontBody }
            }
            Flow {
                Layout.fillWidth: true
                spacing: Theme.space1
                Repeater {
                    id: stateList
                    model: host.model
                    delegate: Tag {
                        required property var model
                        readonly property string noticeKey: model.key
                        text: model.key + " · " + ({ offered: "交给岛…", deferred: "在岛上 (点一下 = 岛上允许)", shown: "卡片", hidden: "已关闭" })[model.state]
                        selected: model.state === "shown"
                        onClicked: if (model.state === "deferred") island.answer(noticeKey, "allow")
                    }
                }
            }
            NoticeStack { host: host; Layout.fillWidth: true; Layout.preferredHeight: implicitHeight; maxHeight: 360 }
        }
    }

    Section {
        name: "放置"
        note: "左: 笔记本 eDP-1 1.5x, 右: 27\" HDMI-A-3 1.7x (主屏), 两块屏顶部都有 50 px 面板, 灵动岛在各屏顶部居中. 卡片在光标 (或活动窗口) 所在屏的右上角, 面板下方"
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space4
            Diagram { cursorOn: 0; caption: "光标在笔记本"; Layout.fillWidth: true; Layout.preferredWidth: 1 }
            Diagram { cursorOn: 1; caption: "光标在 27\" (主屏)"; Layout.fillWidth: true; Layout.preferredWidth: 1 }
            Diagram { cursorOn: 0; panelEdge: "left"; caption: "面板在左侧, 3 张卡片"; cards: 3; Layout.fillWidth: true; Layout.preferredWidth: 1 }
            Diagram { cursorOn: 1; panelEdge: "bottom"; corner: "bottom-right"; caption: "面板在底部, 右下角"; Layout.fillWidth: true; Layout.preferredWidth: 1 }
        }
    }

    Instantiator { // not a Loader: a Window under an Item would be embedded in the gallery window
        active: desktop.checked
        delegate: NoticeWindow { host: host }
    }

    component Diagram: ColumnLayout {
        id: d
        property int cursorOn: 0
        property string panelEdge: "top"
        property string corner: "top-right"
        property string caption: ""
        property int cards: 1
        readonly property var screens: [0, 1].map(i => {
            const g = i === 0 ? { x: 0, y: 0, w: 1920, h: 1200 } : { x: 1920, y: 0, w: 2259, h: 1271 };
            const a = panelEdge === "left" ? { x: g.x + 50, y: g.y, w: g.w - 50, h: g.h }
                    : panelEdge === "bottom" ? { x: g.x, y: g.y, w: g.w, h: g.h - 50 }
                    : { x: g.x, y: g.y + 50, w: g.w, h: g.h - 50 };
            return { name: i === 0 ? "eDP-1" : "HDMI-A-3", x: g.x, y: g.y, width: g.w, height: g.h, primary: i === 1,
                     availableX: a.x, availableY: a.y, availableWidth: a.w, availableHeight: a.h };
        })
        readonly property var result: host.preview(screens, { cursorX: cursorOn === 0 ? 900 : 3000, cursorY: 600 },
            Array(cards).fill({ width: 404, height: 190 }), { corner: corner })
        readonly property real k: width / 4179
        spacing: Theme.space1
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 1271 * d.k
            Repeater {
                model: d.screens
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    x: modelData.x * d.k; y: modelData.y * d.k
                    width: modelData.width * d.k; height: modelData.height * d.k
                    color: Theme.muted
                    border.color: index === d.result.screen ? Theme.brand : Theme.border
                    border.width: index === d.result.screen ? 2 : 1
                    Rectangle { // the panel
                        color: Theme.mutedForeground; opacity: 0.45
                        x: d.panelEdge === "left" ? 0 : 0
                        y: d.panelEdge === "bottom" ? parent.height - height : 0
                        width: d.panelEdge === "left" ? 50 * d.k : parent.width
                        height: d.panelEdge === "left" ? parent.height : 50 * d.k
                    }
                    Rectangle { // the island pill, top centre (below a top panel)
                        width: 240 * d.k; height: Math.max(3, 36 * d.k); radius: height / 2; color: "#000000"
                        x: (parent.width - width) / 2
                        y: (d.panelEdge === "top" ? 50 * d.k : 0) + 2
                    }
                }
            }
            Repeater {
                model: d.result.cards
                delegate: Rectangle {
                    required property var modelData
                    x: modelData.x * d.k; y: modelData.y * d.k
                    width: modelData.width * d.k; height: modelData.height * d.k
                    radius: 3; color: Theme.popover; border.color: Theme.warning
                }
            }
            Rectangle { // the cursor
                width: 6; height: 6; radius: 3; color: Theme.destructive
                x: (d.cursorOn === 0 ? 900 : 3000) * d.k - 3; y: 600 * d.k - 3
            }
        }
        Text { text: d.caption; color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall }
    }
}
