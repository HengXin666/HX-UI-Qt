// 外观: edits the theme primitives of the variant on screen, live (HxThemeEngine through Theme.engine): presets,
// colours, contrast, radius, density, motion, translucent sidebar, fonts, semantic colours, and sharing as a
// hxui-theme-v1 string or a JSON file. The gallery saves the result (Theme.engine.persistent).
import QtQuick
import QtQuick.Layouts
import QtCore
import HxUi

Page {
    id: page
    readonly property string v: Theme.dark ? "dark" : "light"
    readonly property var prim: Theme.dark ? Theme.engine.darkPrimitives : Theme.engine.lightPrimitives
    property string status: ""
    property bool statusError: false

    function set(key, value) {
        if (!Theme.engine.setPrimitive(v, key, value)) { status = Theme.engine.lastError; statusError = true; }
    }
    function report(ok, okText) { statusError = !ok; status = ok ? okText : Theme.engine.lastError; }

    title: "外观"
    subtitle: "主题由几项原语推导出全部颜色, 圆角, 间距和动效. 改动立即作用于整个应用, 可以导出分享."
    actions: [
        Button {
            size: "sm"; kind: "ghost"; iconName: "rotate-ccw"; text: "重置"
            enabled: Theme.engine.modified
            onClicked: Theme.engine.reset()
        }
    ]

    // one colour primitive: swatch + hex field (+ optional quick picks)
    component ColorRow: SettingRow {
        id: row
        property string key
        property var picks: []
        readonly property string current: {
            const parts = key.split(".");
            return parts.length > 1 ? page.prim[parts[0]][parts[1]] : page.prim[key];
        }
        Repeater {
            model: row.picks
            delegate: Rectangle {
                required property string modelData
                implicitWidth: 18; implicitHeight: 18; radius: 9
                color: modelData
                border.width: row.current === modelData ? 2 : 0
                border.color: Theme.textPrimary
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.set(row.key, parent.modelData) }
            }
        }
        Rectangle {
            implicitWidth: 24; implicitHeight: 24; radius: Theme.radiusSm
            color: row.current
            border.width: 1; border.color: Theme.border
        }
        TextField {
            implicitWidth: 104
            size: "sm"
            font.family: Theme.fontMono
            text: row.current
            error: text.length > 0 && !/^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$/.test(text)
            onEditingFinished: if (!error && text !== row.current) page.set(row.key, text)
        }
    }

    Section {
        title: "预设"
        Flow {
            Layout.fillWidth: true
            spacing: Theme.space3
            Repeater {
                model: Theme.engine.presets
                delegate: PresetTile {
                    required property string modelData
                    name: modelData
                    primitives: Theme.engine.presetPrimitives(modelData, page.v)
                    selected: Theme.engine.presetName === modelData
                    onClicked: Theme.engine.applyPreset(modelData)
                }
            }
        }
    }

    Section {
        title: "预览"
        surface: true
        RowLayout {
            spacing: Theme.space2
            Button { kind: "primary"; text: "主要操作" }
            Button { kind: "secondary"; text: "次要" }
            Button { kind: "ghost"; text: "取消" }
            Item { Layout.fillWidth: true }
            ToggleSwitch { checked: true }
            SegmentedControl { size: "sm"; model: ["日", "周", "月"] }
        }
        RowLayout {
            spacing: Theme.space4
            Text { text: "主文字"; color: Theme.textPrimary; font.pixelSize: Theme.fontBody }
            Text { text: "次级文字"; color: Theme.textSecondary; font.pixelSize: Theme.fontBody }
            Text { text: "弱文字"; color: Theme.textFaint; font.pixelSize: Theme.fontBody }
            Text { text: "链接"; color: Theme.link; font.pixelSize: Theme.fontBody; font.underline: true }
            Item { Layout.fillWidth: true }
            Repeater {
                model: [Theme.success, Theme.warning, Theme.destructive, Theme.info]
                delegate: Rectangle { required property color modelData; implicitWidth: 10; implicitHeight: 10; radius: 5; color: modelData }
            }
        }
    }

    Section {
        title: "颜色"
        description: "当前编辑: " + (Theme.dark ? "暗色" : "亮色") + " 变体. 切换明暗编辑另一份."
        actions: [
            SegmentedControl {
                size: "sm"
                model: ["跟随系统", "暗色", "亮色"]
                currentIndex: Theme.mode === "dark" ? 1 : Theme.mode === "light" ? 2 : 0
                onActivated: i => Theme.mode = ["system", "dark", "light"][i]
            }
        ]
        ColorRow { title: "表面"; text: "主区域背景, 其余底色由它推导"; key: "surface" }
        ColorRow { title: "文字"; text: "主文字色, 次级/弱文字按比例混合"; key: "ink"; divider: true }
        ColorRow {
            title: "强调色"; text: "焦点环, 链接, 选中指示; 对比不足时自动调亮度"; key: "accent"; divider: true
            picks: ["#339cff", "#0a7ae6", "#10a37f", "#e5484d", "#f76b15", "#8e8e93"]
        }
    }

    Section {
        title: "形状与密度"
        SettingRow {
            title: "对比度"; text: "派生色离表面多远: 分隔线, 悬停, 侧栏层次"
            Slider { implicitWidth: 220; value: page.prim.contrast; showValue: true; onMoved: page.set("contrast", Math.round(value)) }
        }
        SettingRow {
            divider: true; title: "圆角"; text: "0 为直角, 50 为默认 (控件 6 / 浮层 12)"
            Slider { implicitWidth: 220; value: page.prim.radius; showValue: true; onMoved: page.set("radius", Math.round(value)) }
        }
        SettingRow {
            divider: true; title: "密度"; text: "控件高度 28 / 32 / 36 与间距"
            SegmentedControl {
                size: "sm"; model: ["紧凑", "标准", "宽松"]
                currentIndex: ["compact", "standard", "comfortable"].indexOf(page.prim.density)
                onActivated: i => page.set("density", ["compact", "standard", "comfortable"][i])
            }
        }
        SettingRow {
            divider: true; title: "动效"; text: "关闭时所有过渡直接到终态"
            SegmentedControl {
                size: "sm"; model: ["关闭", "减弱", "标准"]
                currentIndex: ["off", "reduced", "standard"].indexOf(page.prim.motion)
                onActivated: i => page.set("motion", ["off", "reduced", "standard"][i])
            }
        }
        SettingRow {
            divider: true; title: "半透明侧栏"
            ToggleSwitch { checked: page.prim.translucentSidebar === true; onToggled: page.set("translucentSidebar", checked) }
        }
    }

    Section {
        title: "字体"
        SettingRow {
            title: "界面字体"
            TextField { implicitWidth: 200; size: "sm"; placeholderText: "系统默认"; text: page.prim.fonts.ui || ""; onEditingFinished: page.set("fonts.ui", text.length ? text : null) }
        }
        SettingRow {
            divider: true; title: "等宽字体"
            TextField { implicitWidth: 200; size: "sm"; placeholderText: "系统默认"; text: page.prim.fonts.mono || ""; onEditingFinished: page.set("fonts.mono", text.length ? text : null) }
        }
    }

    Section {
        title: "语义色"
        ColorRow { title: "成功"; key: "semantic.success" }
        ColorRow { title: "警告"; key: "semantic.warning"; divider: true }
        ColorRow { title: "危险"; key: "semantic.danger"; divider: true }
        ColorRow { title: "信息"; key: "semantic.info"; divider: true }
    }

    Section {
        title: "分享"
        description: "一行 hxui-theme-v1 字符串只带当前变体; 文件带暗亮两份. 导入时缺的字段取当前预设, 多余字段忽略."
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2
            TextField {
                id: exported
                Layout.fillWidth: true
                readOnly: true
                size: "sm"
                font.family: Theme.fontMono
                text: { Theme.engine.darkPrimitives; Theme.engine.lightPrimitives; Theme.engine.name; return Theme.engine.exportString(page.v); }
                cursorPosition: 0
            }
            Button { size: "sm"; iconName: "copy"; text: "复制"; onClicked: { HxUtil.copyText(exported.text); page.report(true, "已复制到剪贴板"); } }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2
            TextField { id: importField; Layout.fillWidth: true; size: "sm"; font.family: Theme.fontMono; placeholderText: "粘贴 hxui-theme-v1:{…}" }
            Button {
                size: "sm"; iconName: "download"; text: "导入"
                enabled: importField.text.length > 0
                onClicked: { page.report(Theme.engine.importString(importField.text), "已导入 " + Theme.engine.name); if (!page.statusError) importField.clear(); }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2
            TextField {
                id: pathField
                Layout.fillWidth: true
                size: "sm"
                font.family: Theme.fontMono
                text: StandardPaths.writableLocation(StandardPaths.DocumentsLocation).toString().replace("file://", "") + "/hxui-theme.json"
            }
            Button { size: "sm"; iconName: "upload"; text: "导出文件"; onClicked: page.report(Theme.engine.exportFile(pathField.text), "已写入 " + pathField.text) }
            Button { size: "sm"; kind: "ghost"; text: "从文件导入"; onClicked: page.report(Theme.engine.importFile(pathField.text), "已从文件导入 " + Theme.engine.name) }
        }
        Text {
            visible: page.status.length > 0
            Layout.fillWidth: true
            text: page.status
            color: page.statusError ? Theme.destructive : Theme.textSecondary
            font.pixelSize: Theme.fontSmall
            wrapMode: Text.Wrap
        }
    }
}
