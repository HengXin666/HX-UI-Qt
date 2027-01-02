// 皮肤: HX-UI 2.33 的材质皮肤 quiet 与 multica (Theme.skin). 它们换中性色, 描边, 语义色与组件材质 (胶囊控件,
// 卡片与浮层圆角, 内高光, 凹槽, 滑块), 强调色仍听主题 (HX-UI src/hooks/theme-script.ts:8). 颜色取自
// tokens.json skins.<name>, 材质取自 quiet.css / multica.css (tools/gen_theme.py SKIN_MATERIAL).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "皮肤"
    subtitle: "quiet 与 multica: 换中性色与材质, 不换强调色。取自 HX-UI 2.33.0 的 quiet.css / multica.css。"

    readonly property var skinNames: ["default", "quiet", "multica"]
    property int seg: 0
    property bool sw1: true

    readonly property var materials: ["", "flat", "paper", "glass", "relief", "solid"]

    // screenshot hooks: "quiet", or a skin and a window material "quiet/relief"
    function showSkin(look) { const p = look.split("/"); Theme.skin = p[0]; Theme.shellMaterial = p.length > 1 ? p[1] : ""; }
    function closeAll() { Theme.skin = "default"; Theme.shellMaterial = ""; }

    Demo {
        name: "皮肤"
        note: "Theme.skin: \"quiet\" | \"multica\"; 不设 (default) 时组件一条都不变"
        SettingRow {
            title: "皮肤"
            SegmentedControl {
                objectName: "skinPicker"
                size: "sm"
                model: ["默认", "quiet", "multica"]
                currentIndex: Math.max(0, page.skinNames.indexOf(Theme.skin))
                onActivated: i => Theme.skin = page.skinNames[i]
            }
        }
        SettingRow {
            title: "窗口材质"
            text: "Theme.shellMaterial: 设了以后 AppWindow 把标题栏和内容放进浮起的嵌板 (ShellSheet), 侧栏落在外壳底色上"
            divider: true
            SegmentedControl {
                objectName: "materialPicker"
                size: "sm"
                model: ["不设", "flat", "paper", "glass", "relief", "solid"]
                currentIndex: Math.max(0, page.materials.indexOf(Theme.shellMaterial))
                onActivated: i => Theme.shellMaterial = page.materials[i]
            }
        }
    }

    Demo {
        name: "按钮 · 输入 · 开关 · 分段"
        note: "quiet: 胶囊, 主按钮 2-3% 竖向渐变, 输入是凹槽, 开关 44 x 26; multica: 描边款用表面描边, 悬停一层浅灰"
        RowLayout {
            spacing: Theme.space2
            Button { variant: "default"; text: "主要操作" }
            Button { variant: "secondary"; text: "次要" }
            Button { variant: "outline"; text: "描边"; iconName: "download" }
            Button { variant: "ghost"; text: "幽灵" }
            Button { variant: "destructive-secondary"; text: "删除" }
        }
        RowLayout {
            spacing: Theme.space3
            TextField { placeholderText: "搜索组件"; iconName: "search"; implicitWidth: 220 }
            ToggleSwitch { checked: page.sw1; onToggled: page.sw1 = checked }
            ToggleSwitch { checked: false }
            SegmentedControl { model: ["日", "周", "月"]; currentIndex: page.seg; onActivated: i => page.seg = i }
        }
        RowLayout {
            spacing: Theme.space2
            Badge { text: "中性" }
            Badge { text: "Beta"; tone: "brand" }
            Badge { text: "在线"; tone: "success"; dot: true }
            Badge { text: "3"; tone: "destructive"; solid: true }
        }
    }

    Demo {
        name: "卡片 · 浮层"
        note: "quiet: 卡片 24px + 顶部内高光 + 大而柔的投影, 浮层 16px; multica: 卡片表面描边 + 贴边浅影, 菜单与对话框 12px"
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space4
            Card {
                Layout.fillWidth: true
                title: "本月用量"
                subtitle: "soft 卡片"
                Text { text: "128.4 GB"; color: Theme.foreground; font.pixelSize: Theme.fontStat; font.weight: Font.DemiBold }
            }
            Card {
                Layout.fillWidth: true
                variant: "outline"
                title: "节点"
                subtitle: "outline 卡片"
                RowLayout { spacing: Theme.space2; Badge { text: "香港"; tone: "info" } Badge { text: "12 ms"; tone: "success" } }
            }
            Item { // a static menu surface (a real Menu is a popup; this shows its material in place)
                Layout.preferredWidth: 200
                Layout.preferredHeight: 132
                PopupSurface {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: Theme.skinValue("popupRadius", Theme.radiusLg)
                    Column {
                        anchors.fill: parent
                        anchors.margins: 4
                        Repeater {
                            model: ["复制", "重命名", "移到…"]
                            delegate: Rectangle {
                                required property string modelData
                                required property int index
                                width: parent.width
                                height: 36
                                radius: Theme.skinValue("menuItemRadius", Math.max(3, Theme.radiusMd - 2))
                                color: index === 1 ? Theme.popoverHover : "transparent"
                                Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData
                                       color: Theme.textPrimary; font.pixelSize: Theme.fontBody }
                            }
                        }
                    }
                }
            }
        }
    }
}
