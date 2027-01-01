// 布局原语: Section, Inset, Divider, Stack and SplitPane. Hierarchy from whitespace, weight and lightness steps;
// spacing follows the density primitive (change it on the 外观 page and watch this page breathe).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "布局原语"
    subtitle: "无边框分区, 留白和明度差做层次. 间距随主题密度变化."

    Section {
        title: "Section"
        description: "标题 + 内容, 没有框. 需要成组时 surface: true 给一层浅底."
        SettingRow { title: "启动时检查更新"; ToggleSwitch { checked: true } }
        SettingRow { title: "发送匿名统计"; divider: true; ToggleSwitch {} }
    }

    Section {
        title: "Section · surface"
        surface: true
        actions: [ Button { size: "sm"; kind: "ghost"; text: "重置" } ]
        SettingRow { title: "界面语言"; SegmentedControl { size: "sm"; model: ["中文", "English"] } }
        SettingRow { title: "字号"; divider: true; Slider { implicitWidth: 180; from: 12; to: 16; value: 13; showValue: true; suffix: " px" } }
    }

    Section {
        title: "Inset"
        description: "内边距, 可选浅底. 四种色调, 都不带边框."
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3
            Repeater {
                model: ["none", "subtle", "raised", "sunken"]
                delegate: Inset {
                    required property string modelData
                    Layout.preferredWidth: 1
                    tone: modelData
                    Text { text: modelData; color: Theme.textPrimary; font.pixelSize: Theme.fontBody; font.weight: Font.Medium }
                    Text { text: "tone: \"" + modelData + "\""; color: Theme.textFaint; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
                }
            }
        }
    }

    Section {
        title: "Divider · Stack"
        description: "分隔线只在留白不够时用. Stack 的 gap 是密度档位, 不是像素."
        Stack {
            Layout.fillWidth: true
            gap: 3
            Repeater {
                model: [1, 2, 4]
                delegate: ColumnLayout {
                    required property int modelData
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    Text { text: "gap: " + modelData; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
                    Stack {
                        horizontal: true
                        gap: modelData
                        Repeater {
                            model: 6
                            delegate: Rectangle { implicitWidth: 44; implicitHeight: 28; radius: Theme.radiusSm; color: Theme.muted }
                        }
                    }
                }
            }
            Divider {}
            RowLayout {
                spacing: Theme.space3
                Text { text: "左"; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
                Divider { orientation: Qt.Vertical; Layout.preferredHeight: 16 }
                Text { text: "右"; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
            }
        }
    }

    Section {
        title: "SplitPane"
        description: "拖动分隔条调宽度, 双击还原; 折叠有宽度动画. settingsKey 记住宽度与折叠状态."
        actions: [
            Button {
                size: "sm"; kind: "ghost"
                iconName: "panel-left"
                text: split.collapsed ? "展开左栏" : "折叠左栏"
                onClicked: split.collapsed = !split.collapsed
            }
        ]
        SplitPane {
            id: split
            Layout.fillWidth: true
            Layout.preferredHeight: 180
            ratio: 0.32
            firstMinimum: 140
            secondMinimum: 220
            settingsKey: "gallery/layoutSplit"
            Inset {
                tone: "sunken"
                radius: 0
                Text { text: "导航"; color: Theme.textPrimary; font.pixelSize: Theme.fontBody; font.weight: Font.Medium }
                Repeater { model: ["收件箱", "已归档", "草稿"]; delegate: Text { required property string modelData; text: modelData; color: Theme.textSecondary; font.pixelSize: Theme.fontBody } }
            }
            Inset {
                tone: "none"
                Text { text: "内容"; color: Theme.textPrimary; font.pixelSize: Theme.fontBody; font.weight: Font.Medium }
                Text {
                    Layout.fillWidth: true
                    text: "右侧在左栏折叠时平滑占满. 键盘: Tab 聚焦分隔条, 方向键移动, Enter 还原."
                    color: Theme.textSecondary; font.pixelSize: Theme.fontBody; wrapMode: Text.Wrap
                }
            }
        }
    }
}
