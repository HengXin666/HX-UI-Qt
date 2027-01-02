// 按钮与输入: Button, IconButton, ToggleSwitch, CheckBox, SegmentedControl, TextField, SearchField, Badge, Tag, Avatar,
// SettingRow, StatusLine, PathBar, TimePicker, WeekdayPicker.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    property var days: [1, 2, 3, 4, 5]
    function openTime() { startTime.open(); }
    function closeAll() { startTime.close(); }

    title: "按钮与输入"
    subtitle: "按钮、输入与选择。"

    Demo {
        name: "Button"
        note: "default / secondary / ghost / soft / outline / destructive-secondary / destructive, 三种尺寸, 可带图标与加载态"
        Flow {
            Layout.fillWidth: true
            spacing: Theme.space2
            Button { variant: "default"; iconName: "download"; text: "下载并安装" }
            Button { variant: "secondary"; iconName: "refresh-cw"; text: "检查更新" }
            Button { variant: "ghost"; text: "稍后" }
            Button { variant: "soft"; iconName: "link"; text: "复制链接" }
            Button { variant: "outline"; iconName: "external-link"; text: "更新说明" }
            Button { variant: "destructive-secondary"; iconName: "trash"; text: "删除订阅" }
            Button { variant: "destructive"; text: "永久删除" }
            Button { variant: "default"; loading: true; text: "正在连接" }
            Button { variant: "secondary"; enabled: false; text: "已禁用" }
        }
        Flow {
            Layout.fillWidth: true
            spacing: Theme.space2
            Button { variant: "secondary"; size: "sm"; text: "小号" }
            Button { variant: "secondary"; size: "default"; text: "中号" }
            Button { variant: "secondary"; size: "lg"; text: "大号" }
            Button { variant: "secondary"; size: "sm"; iconName: "plus"; text: "添加" }
            Button { variant: "secondary"; iconName: "settings"; tip: "只有图标的按钮" }
        }
    }

    Demo {
        name: "TimePicker · WeekdayPicker"
        note: "时刻: 点开选小时与分钟, ↑ / ↓ 按 step 分钟, PageUp / PageDown 按小时; 星期: 周一在前, 至少留一天 (0 = 周日, 同 cron)"
        SettingRow {
            iconName: "clock"
            title: "定时下载"
            text: page.days.length === 7 ? "每天" : page.days.length === 5 && page.days.indexOf(0) < 0 && page.days.indexOf(6) < 0 ? "工作日" : "每周 " + page.days.length + " 天"
            RowLayout {
                spacing: Theme.space2
                TimePicker { id: startTime; hour: 2; minute: 0 }
                Text { text: "–"; color: Theme.mutedForeground; font.pixelSize: Theme.fontBody }
                TimePicker { hour: 7; minute: 30; step: 30 }
            }
        }
        WeekdayPicker { days: page.days; onPicked: d => page.days = d }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            name: "IconButton"
            note: "工具栏与行内操作; variant default 用于播放键, destructive-ghost 用于关闭"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Row {
                spacing: 4
                IconButton { iconName: "skip-back"; tip: "上一首" }
                IconButton { iconName: "pause"; variant: "default"; size: 40; iconSize: 18; tip: "暂停" }
                IconButton { iconName: "skip-forward"; tip: "下一首" }
                IconButton { iconName: "lock"; active: true; tip: "锁定 (打开)" }
                IconButton { iconName: "ellipsis"; tip: "更多" }
                IconButton { iconName: "x"; variant: "destructive-ghost"; tip: "关闭" }
                IconButton { iconName: "zap"; busy: true; tip: "测速中 (busy)" }
            }
        }
        Demo {
            name: "ToggleSwitch · SegmentedControl"
            note: "开关与单选分段"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            RowLayout {
                spacing: Theme.space3
                ToggleSwitch { checked: true }
                Text { text: "开机启动"; color: Theme.foreground; font.pixelSize: Theme.fontBody }
                ToggleSwitch { checked: false; Layout.leftMargin: Theme.space3 }
                Text { text: "系统代理"; color: Theme.foreground; font.pixelSize: Theme.fontBody }
            }
            SegmentedControl { model: [{ text: "规则", icon: "route" }, { text: "全局", icon: "globe" }, { text: "直连", icon: "zap" }] }
        }
    }

    Demo {
        name: "CheckBox"
        note: "选中, 未选与半选; 表头全选在部分选中时显示横杠, 点它全选; 空格切换, 勾号从左到右画出"
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space8
            ColumnLayout {
                id: picks
                spacing: Theme.space2
                property int picked: 2
                function setAll(value) {
                    for (let i = 0; i < rows.count; ++i)
                        rows.setProperty(i, "sel", value);
                    picked = value ? rows.count : 0;
                }
                ListModel {
                    id: rows
                    ListElement { name: "香港 01 · 127.0.0.1:7891"; sel: true }
                    ListElement { name: "日本 03 · 127.0.0.1:7892"; sel: false }
                    ListElement { name: "新加坡 02 · 127.0.0.1:7893"; sel: true }
                }
                CheckBox {
                    text: "全选 (" + picks.picked + " / " + rows.count + ")"
                    font.weight: Font.Medium
                    checkState: picks.picked === 0 ? Qt.Unchecked : picks.picked === rows.count ? Qt.Checked : Qt.PartiallyChecked
                    onToggled: picks.setAll(checked)
                }
                Repeater {
                    model: rows
                    CheckBox {
                        required property string name
                        required property bool sel
                        required property int index
                        Layout.leftMargin: Theme.space5
                        text: name
                        checked: sel
                        onToggled: { rows.setProperty(index, "sel", checked); picks.picked += checked ? 1 : -1; }
                    }
                }
            }
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: Theme.space2
                CheckBox { text: "三态 (tristate, 点击循环)"; tristate: true; checkState: Qt.PartiallyChecked }
                CheckBox { text: "已禁用 · 选中"; checked: true; enabled: false }
                CheckBox { text: "已禁用 · 未选"; enabled: false }
                Row {
                    spacing: Theme.space3
                    CheckBox { checked: true }
                    CheckBox { checkState: Qt.PartiallyChecked }
                    CheckBox {}
                }
            }
        }
    }

    Demo {
        name: "TextField · SearchField"
        note: "输入框带前置图标, 错误态与聚焦光晕; 搜索框带清除按钮, Esc 清空"
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3
            TextField { Layout.fillWidth: true; iconName: "link"; placeholderText: "订阅地址 https://…" }
            TextField { Layout.fillWidth: true; iconName: "key"; text: "not-a-token"; error: true }
            SearchField { Layout.fillWidth: true; text: "香港" }
        }
    }

    Demo {
        name: "PathBar"
        note: "面包屑路径; 点一段前往, 点空白处 (或聚焦后回车) 直接输入, Tab 补全, ↑↓ 选补全, Esc 退出"
        PathBar {
            id: crumbs
            Layout.fillWidth: true
            readonly property var folders: ["/home/hx/Pictures", "/home/hx/Pictures/2026", "/home/hx/Projects", "/home/hx/Downloads"]
            property string folder: "/home/hx/Pictures/2026/东京"
            segments: {
                const out = ["/home/hx"];
                let acc = "/home/hx";
                for (const part of folder.slice(9).split("/").filter(x => x)) { acc += "/" + part; out.push(acc); }
                return out;
            }
            rootLabel: "主目录"
            rootIcon: "house"
            completer: typed => folders.filter(f => f.startsWith(typed) && f !== typed)
            onActivated: path => folder = path.replace(/\/+$/, "").startsWith("/home/hx") ? path.replace(/\/+$/, "") : "/home/hx"
        }
        Text { text: "当前: " + crumbs.folder; color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            name: "Badge · Tag"
            note: "状态, 数量与类型; Tag 可选中, 可移除"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Badge { text: "中性" }
                Badge { text: "v0.23"; tone: "brand" }
                Badge { text: "在线"; tone: "success"; dot: true }
                Badge { text: "即将过期"; tone: "warning" }
                Badge { text: "失败"; tone: "destructive"; iconName: "circle-x" }
                Badge { text: "UDP"; tone: "info" }
                Badge { text: "3"; tone: "destructive"; solid: true }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Tag { text: "全部"; selected: true }
                Tag { text: "香港"; iconName: "globe" }
                Tag { text: "日本"; removable: true }
                Tag { text: "低延迟 < 100 ms"; removable: true; selected: true }
            }
        }
        Demo {
            name: "Avatar"
            note: "图片圆形遮罩; 没有图片时取名字首字 (跳过 emoji), 颜色按名字固定"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Row {
                spacing: Theme.space3
                Avatar { size: 40; source: Demo.studioIcon; name: "Studio"; statusColor: Theme.success }
                Avatar { size: 40; source: Demo.icon; name: "HX Proxy" }
                Avatar { size: 40; name: "Heng_Xin" }
                Avatar { size: 40; name: "东方 Project" }
                Avatar { size: 40; name: "🎵 miku" }
                Avatar { size: 40; name: "ヨスガノソラ"; round: false }
                Avatar { size: 40; name: "🌸🌸" }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            name: "SettingRow"
            note: "设置页的一行 (高 44): 标题与说明在左, 控件在右; 放进 InsetGroup 自动画内缩分隔线"
            Layout.preferredWidth: 3
            Layout.fillHeight: true
            spacing: Theme.space4
            InsetGroup {
                SettingRow { iconName: "power"; title: "登录时启动"; text: "写入 ~/.config/autostart, 启动后只在托盘"; ToggleSwitch { checked: true } }
                SettingRow {
                    iconName: "palette"
                    title: "主题"
                    SegmentedControl { size: "sm"; model: ["跟随系统", "深色", "浅色"] }
                }
                SettingRow { iconName: "languages"; title: "语言"; TextField { implicitWidth: 140; size: "sm"; text: "简体中文" } }
            }
        }
        Demo {
            name: "StatusLine"
            note: "卡片里的状态标题, 按 tone 着色"
            Layout.preferredWidth: 2
            Layout.fillHeight: true
            StatusLine { iconName: "shield"; text: "已开启 · tun0"; tone: "success" }
            StatusLine { iconName: "triangle-alert"; text: "不可用"; tone: "warning" }
            StatusLine { iconName: "cpu"; text: "已关闭" }
        }
    }
}
