// 特效: the shader / glass / motion primitives on real controls. While the page is open the effects switch is on
// (Theme.liquidFx, which drives Theme.rippleStyle / lensFx / prismFx / mergeFx), as under the liquid material;
// "扁平" turns it off to compare with the Codex-flat default. Leaving the page gives the switch back to the theme.
// Under the software renderer (screenshots) every shader primitive shows its stand-in (see each primitive's file).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "特效"
    subtitle: "弹簧、玻璃透镜、棱镜边、液态融合、扭曲波纹、水面与音频响应: 每个都是可复用的原语, 挂在现有控件上。"
    property bool fxOn: true
    property real demoLevel: 0.35
    property bool beating: false
    readonly property string assets: "qrc:/qt/qml/Gallery/assets/"
    Component.onCompleted: Theme.liquidFx = true
    Component.onDestruction: Theme.liquidFx = Qt.binding(() => Theme.material === "liquid" && Theme.translucentSidebar)
    onFxOnChanged: Theme.liquidFx = fxOn
    // screenshot hooks
    function showFlat() { fxOn = false; }
    function holdHalf() { hold.level = 0.55; group.pressDemo(1); water.demoDrops(); }
    function closeAll() { group.pressDemo(-1); hold.level = 0; liquidMenu.close(); fxOn = true; }

    Demo {
        name: "效果开关"
        note: "Theme.liquidFx: 液态材质下默认开启, 其余材质 (默认 HX / Frosted) 保持扁平"
        RowLayout {
            spacing: Theme.space3
            SegmentedControl {
                size: "sm"
                model: [qsTr("液态效果"), qsTr("扁平")]
                currentIndex: page.fxOn ? 0 : 1
                onActivated: i => page.fxOn = i === 0
            }
            Text { text: "rippleStyle: " + Theme.rippleStyle + " · lensFx " + Theme.lensFx + " · prismFx " + Theme.prismFx + " · mergeFx " + Theme.mergeFx
                   color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
        }
    }

    Demo {
        name: "弹簧 · Theme.spring*"
        note: "SpringValue { preset: Theme.springBouncy } / SpringBehavior; 减弱动态时 settle = 0, 直接落位"
        ColumnLayout {
            id: springDemo
            Layout.fillWidth: true
            spacing: Theme.space2
            property bool atEnd: false
            Button { text: springDemo.atEnd ? "回到左边" : "弹到右边"; size: "sm"; onClicked: springDemo.atEnd = !springDemo.atEnd }
            Repeater {
                model: [["springSnappy", Theme.springSnappy], ["springSmooth", Theme.springSmooth], ["springBouncy", Theme.springBouncy], ["springGentle", Theme.springGentle]]
                RowLayout {
                    required property var modelData
                    spacing: Theme.space3
                    Text { text: modelData[0]; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono; Layout.preferredWidth: 110 }
                    Item {
                        Layout.preferredWidth: 320; height: 20
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; color: Theme.divider }
                        SpringValue { id: sv; target: springDemo.atEnd ? 300 : 0; preset: modelData[1] }
                        Rectangle { x: sv.value; width: 20; height: 20; radius: 10; color: Theme.brand }
                    }
                    Text { text: modelData[1].settle + " ms · ζ " + modelData[1].ratio; color: Theme.textFaint; font.pixelSize: Theme.fontCaption }
                }
            }
        }
    }

    Demo {
        name: "GlassLens · PrismEdge · MergeGroup 在分段控件与标签上"
        note: "分段: 液滴拖尾 (MergeGroup) + 放大透镜 (GlassLens) + 彩虹金属边 (PrismEdge); 标签: lens: true"
        ColumnLayout {
            spacing: Theme.space4
            SegmentedControl { model: ["规则", "全局", "直连", "脚本"]; currentIndex: 1 }
            SegmentedControl { model: [{ text: "列表", icon: "list" }, { text: "网格", icon: "layout-grid" }, { text: "分栏", icon: "columns-2" }]; currentIndex: 0; size: "sm" }
            TabBar { lens: true; model: ["概览", "日志", { text: "设置", dot: true }, "关于"]; currentIndex: 0 }
        }
    }

    Demo {
        name: "液态开关 · 弹性滑条 · 长按解锁"
        note: "ToggleSwitch: 两滴融合的旋钮; Slider: 按住时轨道被压弯, 旋钮是放大镜; HoldButton: 长按液面上涨"
        RowLayout {
            spacing: Theme.space6
            ToggleSwitch { checked: true }
            ToggleSwitch { checked: false }
            Slider { implicitWidth: 240; value: 40; showValue: true; suffix: "%" }
            HoldButton { id: hold; text: "按住解锁"; iconName: "lock" }
        }
    }

    Demo {
        name: "ButtonGroup · 按下变形、邻居让位"
        note: "按下的按钮变宽变方, 邻居收窄 (总宽不变); mergeFx 下相邻按钮融成一体"
        ColumnLayout {
            spacing: Theme.space3
            ButtonGroup {
                id: group
                size: "lg"
                model: ["skip-back", { icon: "play", tip: "播放" }, "skip-forward", "repeat"]
                currentIndex: 1
                // screenshot hook: hold one button down without a pointer
                function pressDemo(i) { group._pressed = i; }
            }
            ButtonGroup { model: [{ text: "日" }, { text: "周" }, { text: "月" }, { text: "年" }]; currentIndex: 2; size: "sm" }
        }
    }

    Demo {
        name: "扭曲波纹 · Ripple mode \"distort\""
        note: "轻点弱、长按强; Theme.rippleStyle 全局切换, 或单个控件 Ripple { mode: \"distort\" }"
        RowLayout {
            spacing: Theme.space3
            Button { variant: "default"; text: "轻点或长按"; implicitWidth: 160 }
            Button { text: "次要按钮" }
            IconButton { iconName: "settings"; tip: "设置" }
            Rectangle {
                id: photo
                width: 220; height: 100; radius: Theme.radiusLg; clip: true
                color: Theme.muted
                Image { anchors.fill: parent; source: page.assets + "photo-large.jpg"; fillMode: Image.PreserveAspectCrop }
                Distortion { id: photoWarp; amplitude: 12 }
                TapHandler { onPressedChanged: pressed ? photoWarp.press(point.position.x, point.position.y, point.pressure) : photoWarp.release() }
            }
        }
    }

    Demo {
        name: "水面 · WaterSurface"
        note: "Card { water: true; beat: analyzer.beatPulse }: 指针划过留下尾迹, 每个节拍落成雨滴; 平静时不绘制、不计时"
        RowLayout {
            spacing: Theme.space4
            Card {
                id: water
                Layout.preferredWidth: 360
                implicitHeight: 150
                water: true
                title: "正在播放"
                subtitle: "Liquid Glass · 水面玻璃"
                function demoDrops() { drop(80, 60, 1); drop(250, 100, 0.8); waterSurface.field.step(14); }
                Button { text: page.beating ? "停止节拍" : "播放节拍"; size: "sm"; onClicked: page.beating = !page.beating }
            }
            Timer { interval: 480; repeat: true; running: page.beating && page.visible; onTriggered: water.drop(40 + Math.random() * 280, 30 + Math.random() * 100, 0.7 + Math.random() * 0.3) }
        }
    }

    Demo {
        name: "音频响应 · Reactive"
        note: "Button / IconButton { level: analyzer.rms }: 随音量鼓起、发光 (GPU 上按钮面凸起)"
        RowLayout {
            spacing: Theme.space6
            Button { variant: "default"; iconName: "audio-lines"; text: "录音"; level: page.demoLevel }
            IconButton { variant: "default"; iconName: "audio-lines"; level: page.demoLevel }
            Slider { implicitWidth: 200; from: 0; to: 100; value: page.demoLevel * 100; onMoved: page.demoLevel = value / 100 }
            Text { text: "level " + page.demoLevel.toFixed(2); color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
        }
    }

    Demo {
        name: "液态下拉菜单 · Menu"
        note: "Menu { liquid } (Theme.liquidFx): 从按钮处弹出 (Theme.springBouncy), LiquidGlass 表面与高光边"
        Button {
            id: menuButton
            text: "更多"; iconName: "chevron-down"
            onClicked: liquidMenu.popup(menuButton, 0, menuButton.height + 4)
            Menu {
                id: liquidMenu
                MenuItem { text: "新建会话"; iconName: "plus" }
                MenuItem { text: "复制链接"; iconName: "copy"; shortcut: "Ctrl+C" }
                MenuSeparator {}
                MenuItem { text: "删除"; iconName: "trash"; danger: true }
            }
        }
    }
}
