// HX-UI 令牌: what HX-UI 2.30 - 2.33 added, on Theme. The seed skin (Theme.skin "seed", 14 seeds or three colours,
// seedContrast), the chart palette it derives, the window material (Theme.shellMaterial / Theme.shell), the base UI
// size (Theme.fontSize), the 2.30 type scale with tracking, radii up to radius3xl, blur and shadows.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "HX-UI 令牌"
    subtitle: "seed 皮肤、窗口材质、基准字号、字号阶与图表色板，数值取自 HX-UI 2.33.0 的 tokens.json。"

    // HX-UI #/ui/seed-skin presets (three colours per mode); the grey one is HX-AIOA's default dark accent
    readonly property var presets: [
        { name: "默认", seeds: ({}) },
        { name: "灰强调色", seeds: ({ dark: { bg: "#18181b", fg: "#fafafa", accent: "#e4e4e7" },
                                     light: { bg: "#fafafa", fg: "#18181b", accent: "#3f3f46" } }) },
        { name: "One Dark", seeds: ({ dark: { bg: "#282c34", fg: "#abb2bf", accent: "#61afef" },
                                     light: { bg: "#fafafa", fg: "#383a42", accent: "#4078f2" } }) }
    ]
    property int preset: 0
    readonly property var materials: ["", "flat", "paper", "glass", "relief", "solid"]

    // screenshot hooks
    function showSeed(i) { Theme.seeds = presets[i].seeds; preset = i; Theme.skin = "seed"; }
    function closeAll() { Theme.skin = "default"; Theme.seeds = ({}); Theme.shellMaterial = ""; Theme.fontSize = 0; preset = 0; }

    Demo {
        name: "Seed 皮肤"
        note: "Theme.skin: \"seed\"; Theme.seeds 给三色 {bg, fg, accent} 或 14 个 seed, 其余令牌按 HX-UI seed-theme.ts 推导"
        SettingRow {
            title: "皮肤"
            SegmentedControl {
                size: "sm"
                model: ["默认", "Seed"]
                currentIndex: Theme.skin === "seed" ? 1 : 0
                onActivated: i => Theme.skin = i === 1 ? "seed" : "default"
            }
        }
        SettingRow {
            title: "三色预设"
            divider: true
            SegmentedControl {
                size: "sm"
                model: page.presets.map(p => p.name)
                currentIndex: page.preset
                onActivated: i => { page.preset = i; Theme.seeds = page.presets[i].seeds; }
            }
        }
        SettingRow {
            title: "对比度"
            divider: true
            Slider { implicitWidth: 180; from: 0; to: 1; stepSize: 0.05; value: Theme.seedContrast; showValue: true; decimals: 2
                     onValueChanged: Theme.seedContrast = value }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2
            Repeater {
                model: [["canvas", Theme.canvas], ["sheet", Theme.background], ["card", Theme.card],
                        ["accent", Theme.brand], ["link", Theme.link], ["codeBg", Theme.codeBg]]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: Theme.radiusMd
                    color: modelData[1]
                    border.width: Theme.hairline
                    border.color: Theme.border
                    Text { anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: Theme.space2
                           text: modelData[0]; font.pixelSize: Theme.fontCaption; font.family: Theme.fontMono
                           color: modelData[0] === "accent" ? Theme.brandForeground : Theme.mutedForeground }
                }
            }
        }
    }

    Demo {
        name: "图表色板"
        note: "chart1..5: seed 皮肤用固定分类色板 (靛 青 琥珀 品红 绿), 强调色够鲜艳时 chart1 跟它, 每色对 sheet ≥ 3:1"
        BarChart {
            Layout.fillWidth: true
            implicitHeight: 150
            categories: ["一", "二", "三", "四", "五", "六"]
            series: [
                { name: "A", values: [4, 6, 5, 8, 7, 9] }, { name: "B", values: [3, 5, 6, 5, 8, 7] },
                { name: "C", values: [5, 4, 7, 6, 6, 8] }, { name: "D", values: [2, 3, 4, 6, 5, 6] },
                { name: "E", values: [6, 5, 3, 4, 7, 5] }
            ]
        }
    }

    Demo {
        name: "窗口材质 · 基准字号"
        note: "Theme.shellMaterial: \"\" 不变, 或 flat / paper / glass / relief / solid (Theme.shell 给每档数值); Theme.fontSize: 0 不变"
        SettingRow {
            title: "材质"
            SegmentedControl {
                size: "sm"
                model: ["不设", "flat", "paper", "glass", "relief", "solid"]
                currentIndex: page.materials.indexOf(Theme.shellMaterial)
                onActivated: i => Theme.shellMaterial = page.materials[i]
            }
        }
        SettingRow {
            title: "基准字号"
            divider: true
            Slider { implicitWidth: 180; from: 12; to: 17; stepSize: 1; value: Theme.fontSize > 0 ? Theme.fontSize : Theme.fontBody
                     showValue: true; suffix: " px"; onMoved: Theme.fontSize = value }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3
            Card {
                id: matCard
                Layout.fillWidth: true
                variant: "outline"
                Text { text: "Card"; color: Theme.foreground; font.pixelSize: Theme.fontBody; font.weight: Font.Medium }
                Text { text: "radius " + matCard.radius + " · sheetRadius " + Theme.shell.sheetRadius + " · blur "
                             + Theme.shell.blurSidebar + "/" + Theme.shell.blurSurface + "/" + Theme.shell.blurOverlay
                       color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
            }
        }
    }

    Demo {
        name: "字号阶 · 字距 · 圆角"
        note: "textDisplay..textMicro 与 trackingDisplay / trackingTitle (HX-UI 2.30); radiusSm..radius3xl 随圆角原语"
        Text { text: "显示 Display"; color: Theme.foreground; font.pixelSize: Theme.textDisplay; font.weight: Font.DemiBold
               font.letterSpacing: Theme.tracking(Theme.trackingDisplay, Theme.textDisplay) }
        Text { text: "标题 Title"; color: Theme.foreground; font.pixelSize: Theme.textTitle; font.weight: Font.DemiBold
               font.letterSpacing: Theme.tracking(Theme.trackingTitle, Theme.textTitle) }
        Text { text: "heading " + Theme.textHeading + " · body " + Theme.textBody + " · small " + Theme.textSmall + " · micro " + Theme.textMicro
               color: Theme.mutedForeground; font.pixelSize: Theme.textBody }
        RowLayout {
            spacing: Theme.space3
            Repeater {
                model: [["sm", Theme.radiusSm], ["md", Theme.radiusMd], ["lg", Theme.radiusLg], ["xl", Theme.radiusXl],
                        ["2xl", Theme.radius2xl], ["3xl", Theme.radius3xl]]
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: 64
                    implicitHeight: 64
                    radius: modelData[1]
                    color: Theme.muted
                    border.width: Theme.hairline
                    border.color: Theme.border
                    Text { anchors.centerIn: parent; text: modelData[0] + "\n" + modelData[1]; horizontalAlignment: Text.AlignHCenter
                           color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption; font.family: Theme.fontMono }
                }
            }
        }
    }
}
