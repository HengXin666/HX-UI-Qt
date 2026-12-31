// 品牌图标: BrandIcon (name matching, brand wall), LatencyPill states, and long values in KeyValueRow,
// StatTile and StatusLine that elide instead of covering their label.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property string filter: ""
    readonly property var groups: ["🎥 奈飞 Netflix", "📹 油管视频", "📲 电报消息", "🐦 推特", "📺 哔哩哔哩",
        "🤖 ChatGPT", "🧠 Claude", "✨ Gemini", "🐋 DeepSeek", "☁️ 通义千问", "🌙 Kimi", "🫘 豆包", "🪟 微软服务", "🎵 TikTok 国际版", "🍎 苹果服务", "🎶 Apple Music", "🎮 游戏平台",
        "🛑 广告拦截", "🇭🇰 香港节点", "🚀 节点选择", "🐟", "⚡ Grok"]
    readonly property string longVersion: "Mihomo Meta alpha-g4b3c2a1 linux amd64 with go1.23.4 built at 2026-12-18T10:00:00Z"

    function showWall() { wallTimer.start(); }
    Timer { id: wallTimer; interval: 120; onTriggered: page.scrollTo(wall) } // after the page has laid out

    title: "品牌图标"
    subtitle: HxBrands.slugs.length + " 个品牌 (Simple Icons, CC0; AI 品牌来自 lobe-icons, MIT). BrandIcon { name: \"🎥 奈飞 Netflix\" } 按关键词匹配, 没有匹配时画字母块"
    actions: [ SearchField { width: 220; size: "sm"; placeholderText: "搜索品牌"; onTextChanged: page.filter = text.toLowerCase() } ]

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4

        Section {
            name: "名称匹配"
            note: "代理组名 (带 emoji, 中文别名) → 品牌; 单色跟随文字色, colored 用品牌色"
            Layout.alignment: Qt.AlignTop
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.space4
                rowSpacing: Theme.space2
                Repeater {
                    model: page.groups
                    delegate: RowLayout {
                        required property string modelData
                        Layout.fillWidth: true
                        spacing: Theme.space2
                        BrandIcon { id: bi; name: modelData; size: 18; color: Theme.foreground }
                        BrandIcon { name: modelData; size: 18; colored: true }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: modelData
                            color: Theme.foreground
                            font.pixelSize: Theme.fontBody
                            elide: Text.ElideRight
                        }
                        Text {
                            text: bi.matched ? bi.slug : "未匹配"
                            color: bi.matched ? Theme.mutedForeground : Theme.textFaint
                            font.pixelSize: Theme.fontCaption
                            font.family: Theme.fontMono
                        }
                    }
                }
            }
            RowLayout {
                spacing: Theme.space4
                Repeater {
                    model: [14, 20, 28, 48]
                    delegate: BrandIcon { required property int modelData; brand: "github"; size: modelData }
                }
                Repeater {
                    model: [14, 20, 28, 48]
                    delegate: BrandIcon { required property int modelData; name: "🇯🇵 日本节点"; size: modelData }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: Theme.space4

            Section {
                name: "LatencyPill"
                note: "< 200 绿 · 200-299 青柠 · 300-499 黄 · ≥ 500 橙 · 超时红 · 未测灰; 点击测速; quiet 让超时变灰"
                Repeater {
                    model: ["md", "sm"]
                    delegate: Flow {
                        required property string modelData
                        Layout.fillWidth: true
                        spacing: Theme.space2
                        LatencyPill { size: modelData; delay: 0 }
                        LatencyPill { size: modelData; delay: 86 }
                        LatencyPill { size: modelData; delay: 245 }
                        LatencyPill { size: modelData; delay: 388 }
                        LatencyPill { size: modelData; delay: 912 }
                        LatencyPill { size: modelData; delay: "timeout" }
                        LatencyPill { size: modelData; delay: 132; testing: true }
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    LatencyPill { size: "sm"; quiet: true; delay: 0 }
                    LatencyPill { size: "sm"; quiet: true; delay: "timeout" }
                    LatencyPill { size: "sm"; quiet: true; delay: -1; testing: true }
                    LatencyPill { size: "sm"; quiet: true; delay: 86 }
                    Text { text: "quiet: 未测 / 超时 灰色描边, 满屏死节点不刷红"; color: Theme.textFaint; font.pixelSize: Theme.fontCaption }
                }
                RowLayout {
                    spacing: Theme.space2
                    LatencyPill {
                        id: live
                        property int step: 0
                        delay: [0, 143, 268, 421, 655, -1][step]
                        onClicked: { testing = true; liveTimer.restart(); }
                        Timer { id: liveTimer; interval: 900; onTriggered: { live.testing = false; live.step = (live.step + 1) % 6; } }
                    }
                    Text { text: "点一下: 测速后换到下一档, 颜色过渡"; color: Theme.textFaint; font.pixelSize: Theme.fontCaption }
                }
            }

            Section {
                name: "长值不遮挡"
                note: "窄卡片里: 键保持宽度, 值先缩并省略 (悬停看全文), wrap 时换行"
                Rectangle {
                    Layout.preferredWidth: 340
                    Layout.maximumWidth: 340
                    implicitHeight: narrow.implicitHeight + 2 * Theme.space3
                    radius: Theme.radiusMd
                    color: "transparent"
                    border.color: Theme.border
                    ColumnLayout {
                        id: narrow
                        anchors.fill: parent
                        anchors.margins: Theme.space3
                        spacing: 0
                        StatusLine { iconName: "server"; tone: "success"; text: "运行中 · " + page.longVersion }
                        KeyValueRow { key: "版本"; value: page.longVersion; mono: true; copyable: true }
                        KeyValueRow { key: "版本 (wrap)"; value: page.longVersion; mono: true; wrap: true }
                        KeyValueRow { key: "订阅"; value: "我的机场 · 到期 2027-03-01 · 剩余 238.4 GB / 500 GB" }
                        StatTile { Layout.fillWidth: true; value: "9876543210987654321098765432.10"; unit: "MB"; caption: "累计下载 · 自 2026-01-01 起的全部连接"; tint: Theme.brand }
                    }
                }
            }
        }
    }

    Section {
        id: wall
        name: "品牌墙"
        note: "每个品牌: 单色 (Theme.foreground) 和品牌色; 品牌色太接近背景时 (黑色 / 近白) 改用前景色"
        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor(width / 104))
            columnSpacing: 4
            rowSpacing: 4
            Repeater {
                model: HxBrands.slugs.filter(s => page.filter === "" || s.indexOf(page.filter) >= 0
                                             || HxBrands.title(s).toLowerCase().indexOf(page.filter) >= 0)
                delegate: Rectangle {
                    id: cell
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 70
                    radius: Theme.radiusMd
                    color: hover.hovered ? Theme.hover : "transparent"
                    HoverHandler { id: hover }
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 10
                            BrandIcon { brand: cell.modelData; size: 22; color: Theme.foreground }
                            BrandIcon { brand: cell.modelData; size: 22; colored: true }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.maximumWidth: cell.width - 8
                            text: HxBrands.title(cell.modelData)
                            color: Theme.textFaint
                            font.pixelSize: Theme.fontCaption - 1
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
