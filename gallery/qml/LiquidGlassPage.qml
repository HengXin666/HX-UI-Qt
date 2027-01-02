// 液态玻璃: LiquidGlass (Apple's Liquid Glass, macOS 26) over a busy photo and over text: a floating toolbar, a
// segmented control and a composer pill on glass, and a round lens you drag around (the refraction, the chromatic
// fringe and the lit rim follow it). The material switcher sets the Theme primitive `material` (solid / frosted /
// liquid), the same switch as 外观 -> 侧栏材质, so the sidebar changes with it.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "液态玻璃"
    subtitle: "折射、高光与随背景明暗变化的着色; 拖动圆形透镜看边缘的折射。"
    readonly property string assets: "qrc:/qt/qml/Gallery/assets/"
    readonly property var materials: ["solid", "frosted", "liquid"]
    function setMaterial(m) { Theme.engine.setPrimitive(Theme.dark ? "dark" : "light", "material", m); }
    // screenshot hook: the lens over the photo's bright edge
    function placeLens() { lens.x = 380; lens.y = 64; }
    function closeAll() { lens.x = 120; lens.y = 110; }

    Demo {
        name: "材质"
        SegmentedControl {
            size: "sm"
            model: [qsTr("不透明"), qsTr("磨砂"), qsTr("液态玻璃")]
            currentIndex: Math.max(0, page.materials.indexOf(Theme.material))
            onActivated: i => page.setMaterial(page.materials[i])
        }
    }

    Demo {
        name: "LiquidGlass"
        note: "backdrop 是照片与彩条 (pane 的兄弟项); 工具条、分段控件与透镜都是 LiquidGlass"
        Item {
            Layout.fillWidth: true
            implicitHeight: 320
            // the content behind the glass (the backdrop); never contains the panes
            Item {
                id: scene
                anchors.fill: parent
                Image {
                    anchors.fill: parent
                    source: page.assets + "photo-large.jpg"
                    fillMode: Image.PreserveAspectCrop
                }
                Column {
                    x: 24; y: 150; spacing: 6
                    Repeater {
                        model: ["Liquid Glass 会弯折身后的内容", "边缘的光随位置移动", "着色跟着背景的明暗走"]
                        Text { text: modelData; color: "white"; font.pixelSize: 22; font.weight: Font.DemiBold; style: Text.Outline; styleColor: "#40000000" }
                    }
                }
                Row {
                    anchors { right: parent.right; bottom: parent.bottom; margins: 16 }
                    spacing: 0
                    Repeater {
                        model: ["#ff5f57", "#febc2e", "#28c840", "#339cff", "#a970ff", "#ffffff", "#111111"]
                        Rectangle { width: 26; height: 90; color: modelData }
                    }
                }
            }
            // floating toolbar
            LiquidGlass {
                backdrop: scene
                x: 24; y: 20; width: 300; height: 46
                lightAngle: -70
                Row {
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater {
                        model: ["search", "star", "link", "image", "list", "code"]
                        IconButton { iconName: modelData }
                    }
                }
            }
            // segmented control on glass
            LiquidGlass {
                backdrop: scene
                x: parent.width - width - 24; y: 20; width: 220; height: 40
                SegmentedControl {
                    anchors.centerIn: parent
                    size: "sm"
                    model: ["日", "周", "月"]
                }
            }
            // draggable lens: refraction and the lit rim follow it
            LiquidGlass {
                id: lens
                backdrop: scene
                x: 120; y: 110; width: 132; height: 132
                refraction: 26
                bezel: 40
                blur: 0
                dispersion: 0.6
                lightAngle: -45 + (x / Math.max(1, parent.width) - 0.5) * 60
                DragHandler { target: lens; xAxis.minimum: 0; xAxis.maximum: lens.parent.width - lens.width; yAxis.minimum: 0; yAxis.maximum: lens.parent.height - lens.height }
                Text { anchors.centerIn: parent; text: qsTr("拖我"); color: "white"; font.pixelSize: Theme.fontSmall; style: Text.Outline; styleColor: "#60000000" }
            }
        }
    }

    Demo {
        name: "内容之上"
        note: "在正文 (内容平面) 上浮着的输入条: 深色背景上偏亮, 浅色背景上偏暗"
        Item {
            Layout.fillWidth: true
            implicitHeight: 200
            Rectangle {
                id: text
                anchors.fill: parent
                radius: Theme.radiusXl
                color: Theme.card
                Column {
                    x: 20; y: 16; width: parent.width - 40; spacing: 6
                    Repeater {
                        model: 7
                        Text {
                            width: parent.width
                            text: index % 2 ? "组件从 Theme 读取颜色, 圆角和时长; 材质是主题原语, 切换后整个应用一起变。"
                                            : "Liquid Glass 的工具条浮在内容之上, 滚过它的文字会在边缘被轻轻弯折。"
                            color: index === 3 ? Theme.brand : Theme.textPrimary
                            font.pixelSize: Theme.fontBody
                            elide: Text.ElideRight
                        }
                    }
                }
            }
            LiquidGlass {
                backdrop: text
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - 18
                width: Math.min(520, parent.width - 48); height: 48
                Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: qsTr("给 HX 发消息…"); color: Theme.textSecondary; font.pixelSize: Theme.fontBody }
                IconButton { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } iconName: "arrow-up" }
            }
        }
    }
}
