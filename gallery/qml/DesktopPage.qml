// 桌面: what an app shows outside its window. The tray speed indicator (C++ renderer, image://hxtray) at real
// tray sizes on dark and light panels and enlarged, the floating speed bar, and the font fallback check.
// The speed bar and the font check are built in Staged blocks after the switch has settled.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    title: "桌面"
    subtitle: "托盘网速、悬浮网速条、字体回退。"

    readonly property var samples: [
        { tag: "busy", up: 1.3e6, down: 3.9e7, state: "busy", note: "↑ 1.2 MB/s ↓ 37 MB/s" },
        { tag: "mid", up: 8e3, down: 4.2e5, state: "busy", note: "↑ 7.8 KB/s ↓ 410 KB/s" },
        { tag: "trickle", up: 2e3, down: 2e3, state: "busy", note: "↑ 2 KB/s ↓ 2 KB/s" },
        { tag: "slow", up: 6e4, down: 2.4e6, state: "slow", note: "慢 (由应用判定)" },
        { tag: "idle", up: 0, down: 0, state: "idle", note: "空闲" },
        { tag: "offline", up: 0, down: 0, state: "offline", note: "离线" }
    ]
    property var ups: Demo.series(7, 60, 6e5, 4e5, 0, 2e6)
    property var downs: Demo.series(11, 60, 5e6, 3e6, 0, 1.2e7)

    Demo {
        name: "TrayIndicator"
        note: "托盘图标: 左列上传 (箭头朝上), 右列下载 (箭头朝下), 点亮的格数是对数刻度的速率档位 (1 KB, 64 KB, 1 MB, 10 MB); 数字放在提示与菜单头"
        Repeater {
            model: ["dark", "light"]
            delegate: Rectangle {
                id: panel
                required property string modelData
                Layout.fillWidth: true
                implicitHeight: grid.implicitHeight + 2 * Theme.space3
                radius: Theme.radiusLg
                color: modelData === "dark" ? "#1b1e22" : "#eff0f1" // Breeze panel colours, not the app theme
                GridLayout {
                    id: grid
                    anchors.fill: parent
                    anchors.margins: Theme.space3
                    columns: page.samples.length + 1
                    rowSpacing: Theme.space2
                    columnSpacing: Theme.space4
                    Text { text: panel.modelData === "dark" ? "深色面板" : "浅色面板"; color: panel.modelData === "dark" ? "#fcfcfc" : "#232629"; font.pixelSize: Theme.fontSmall }
                    Repeater {
                        model: page.samples
                        delegate: ColumnLayout {
                            id: cell
                            required property var modelData
                            readonly property string base: "image://hxtray/" + modelData.up + "/" + modelData.down + "/" + modelData.state + "/" + panel.modelData + "/"
                            spacing: 6
                            RowLayout {
                                spacing: 8
                                Repeater {
                                    model: [22, 24, 32]
                                    delegate: Image {
                                        required property int modelData
                                        Layout.alignment: Qt.AlignBottom
                                        Layout.preferredWidth: modelData
                                        Layout.preferredHeight: modelData
                                        source: cell.base + modelData + "@2"
                                    }
                                }
                            }
                            // enlarged 4x without smoothing: every pixel of the 22 px icon
                            Image {
                                Layout.preferredWidth: 88
                                Layout.preferredHeight: 88
                                source: cell.base + "22"
                                smooth: false
                            }
                            Text {
                                text: cell.modelData.note
                                color: panel.modelData === "dark" ? "#a1a9b1" : "#4d5257"
                                font.pixelSize: Theme.fontCaption
                            }
                        }
                    }
                }
            }
        }
    }

    Staged {
        stage: 1
        Demo {
            name: "SpeedBar / SpeedBarContent"
            note: "置顶无边框的悬浮网速窗 (可拖动, 记住位置, 可鼠标穿透, 可调透明度); 这里画它的内容"
            Flow {
                Layout.fillWidth: true
                spacing: Theme.space4
                SpeedBarContent { up: 1.31e6; down: 8.4e6; upValues: page.ups; downValues: page.downs }
                SpeedBarContent { up: 2048; down: 61440; upValues: page.ups; downValues: page.downs; showGraph: false }
                SpeedBarContent { up: 300; down: 2.6e6; tintedText: true; upColor: Theme.warning; downColor: Theme.chart2 }
                SpeedBarContent { offline: true }
                Button {
                    variant: "secondary"
                    size: "sm"
                    iconName: "picture-in-picture-2"
                    text: floating.visible ? "关闭悬浮窗" : "打开悬浮窗"
                    onClicked: floating.visible = !floating.visible
                }
            }
            SpeedBar {
                id: floating
                visible: false
                up: 1.31e6
                down: 8.4e6
                upValues: page.ups
                downValues: page.downs
                settingsCategory: "gallerySpeedBar"
            }
        }
    }

    Staged {
        stage: 2
        Demo {
            name: "字体回退"
            note: "hxui::init() 把已装的中日韩, 泰文, 彩色 emoji 与符号字体登记为每个书写系统的回退; 下面每行都不应出现豆腐块"
            Repeater {
                model: HxUtil.fontSamples()
                delegate: RowLayout {
                    required property string modelData
                    Layout.fillWidth: true
                    spacing: Theme.space3
                    Text { text: modelData; color: Theme.foreground; font.pixelSize: Theme.fontLarge; Layout.preferredWidth: 420; elide: Text.ElideRight }
                    Text { text: modelData; color: Theme.mutedForeground; font.pixelSize: Theme.fontBody; font.family: Theme.fontMono; Layout.fillWidth: true; elide: Text.ElideRight }
                    Badge {
                        readonly property int missing: HxUtil.missingGlyphs(modelData)
                        text: missing === 0 ? "无缺字" : missing + " 个缺字"
                        tone: missing === 0 ? "success" : "destructive"
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                text: "回退: " + HxUtil.sansFamilies.join(" → ")
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
                wrapMode: Text.Wrap
            }
        }
    }
}
