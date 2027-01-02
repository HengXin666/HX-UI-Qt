// ThemeEditor: the whole theme editor as one block: preset cards, a live preview of the variant being edited,
// light / dark editing (independent of what the app shows), colours with a picker, contrast and radius sliders,
// density and motion, fonts, semantic colours, sharing (ThemeShare) and reset. Edits apply through Theme.engine at
// once; set Theme.engine.persistent in the app to keep them.
//   Page { title: "外观"; ThemeEditor {} }
//   SettingsSection { title: "外观"; ThemeEditor { showShare: false } }
// variant: the variant being edited ("dark" | "light"); it follows the app's until the user picks one.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string variant: Theme.dark ? "dark" : "light"
    property bool showModeSwitch: true
    property bool showShare: true
    property var accentPicks: ["#339cff", "#0a7ae6", "#10a37f", "#e5484d", "#f76b15", "#8e8e93"]
    readonly property var prim: variant === "dark" ? Theme.engine.darkPrimitives : Theme.engine.lightPrimitives
    readonly property var palette: variant === "dark" ? Theme.engine.darkPalette : Theme.engine.lightPalette
    property string error: ""

    function set(key, value) {
        error = Theme.engine.setPrimitive(variant, key, value) ? "" : Theme.engine.lastError;
    }
    // a discrete restyle (preset, material, density, ...): one cross-fade of the frozen window, no per-item animations
    function restyle(change) { modeFx.crossFade(change); }
    function valueOf(key) {
        const parts = key.split(".");
        return parts.length > 1 ? (prim[parts[0]] || {})[parts[1]] : prim[key];
    }

    Layout.fillWidth: true
    spacing: Theme.space8

    // one colour primitive as a setting row
    component ColorRow: SettingRow {
        id: crow
        property string key
        property var picks: []
        ColorField {
            objectName: "colorField:" + crow.key
            value: root.valueOf(crow.key) || Theme.background.toString()
            swatches: crow.picks
            onEdited: hex => root.set(crow.key, hex)
        }
    }

    // ---- presets + preview ----
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3
            Text {
                Layout.fillWidth: true
                text: qsTr("主题")
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
                font.weight: Font.DemiBold
            }
            Text {
                visible: Theme.engine.modified
                text: qsTr("%1 · 已修改").arg(Theme.engine.presetName)
                color: Theme.textFaint
                font.pixelSize: Theme.fontSmall
            }
            Button {
                size: "sm"; variant: "ghost"; iconName: "rotate-ccw"; text: qsTr("重置")
                enabled: Theme.engine.modified
                onClicked: { root.restyle(() => Theme.engine.reset()); root.error = ""; }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: Theme.space3
            Repeater {
                model: Theme.engine.presets
                delegate: ThemePresetCard {
                    required property string modelData
                    name: modelData
                    primitives: Theme.engine.presetPrimitives(modelData, root.variant)
                    selected: Theme.engine.presetName === modelData
                    onClicked: root.restyle(() => Theme.engine.applyPreset(modelData))
                }
            }
        }
        // Codex: the app's mode and the preview share one inset group
        InsetGroup {
            SettingRow {
                visible: root.showModeSwitch
                title: qsTr("主题"); text: qsTr("浅色、深色或跟随系统")
                SegmentedControl {
                    id: modeSeg
                    size: "sm"
                    model: [{ text: qsTr("浅色"), icon: "sun" }, { text: qsTr("深色"), icon: "moon" }, { text: qsTr("跟随系统"), icon: "monitor" }]
                    currentIndex: Theme.mode === "light" ? 0 : Theme.mode === "dark" ? 1 : 2
                    // the new mode washes over the window from the chosen segment
                    onActivated: i => {
                        const p = modeSeg.mapToItem(null, modeSeg.width * (i + 0.5) / 3, modeSeg.height / 2);
                        modeFx.run(p.x, p.y, () => Theme.mode = ["light", "dark", "system"][i]);
                    }
                    ThemeTransition { id: modeFx }
                }
            }
            ThemePreview {
                Layout.fillWidth: true
                Layout.topMargin: root.showModeSwitch ? 0 : Theme.space4
                Layout.bottomMargin: Theme.space4
                variant: root.variant
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3
            Text { text: qsTr("编辑"); color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
            SegmentedControl {
                size: "sm"
                model: [qsTr("暗色"), qsTr("亮色")]
                currentIndex: root.variant === "dark" ? 0 : 1
                onActivated: i => root.variant = i === 0 ? "dark" : "light"
            }
            Item { Layout.fillWidth: true }
        }
        Text {
            visible: root.error.length > 0
            Layout.fillWidth: true
            text: root.error
            color: Theme.destructive
            font.pixelSize: Theme.fontSmall
            wrapMode: Text.Wrap
        }
    }

    SettingsGroup {
        title: qsTr("颜色")
        ColorRow { title: qsTr("表面"); text: qsTr("主区域背景, 其余底色由它推导"); key: "surface" }
        ColorRow { title: qsTr("文字"); text: qsTr("主文字色, 次级 / 弱文字按比例混合"); key: "ink" }
        ColorRow {
            title: qsTr("强调色")
            text: qsTr("焦点环, 链接, 选中指示 · 与表面对比 %1:1").arg(Theme.engine.contrastRatio(root.palette.accent, root.palette.background).toFixed(1))
            key: "accent"
            picks: root.accentPicks
        }
    }

    SettingsGroup {
        title: qsTr("形状与密度")
        SettingRow {
            title: qsTr("对比度"); text: qsTr("派生色离表面多远: 分隔线, 悬停, 侧栏层次")
            Slider { Layout.preferredWidth: 220; Layout.minimumWidth: 220; Layout.maximumWidth: 220; value: root.prim.contrast; showValue: true; onMoved: root.set("contrast", Math.round(value)) }
        }
        SettingRow {
            title: qsTr("圆角"); text: qsTr("0 为直角, 50 为默认 (控件 6 / 浮层 12)")
            Slider { Layout.preferredWidth: 220; Layout.minimumWidth: 220; Layout.maximumWidth: 220; value: root.prim.radius; showValue: true; onMoved: root.set("radius", Math.round(value)) }
        }
        SettingRow {
            title: qsTr("密度"); text: qsTr("控件高度 28 / 32 / 36 与间距")
            SegmentedControl {
                size: "sm"; model: [qsTr("紧凑"), qsTr("标准"), qsTr("宽松")]
                currentIndex: ["compact", "standard", "comfortable"].indexOf(root.prim.density)
                onActivated: i => root.restyle(() => root.set("density", ["compact", "standard", "comfortable"][i]))
            }
        }
        SettingRow {
            title: qsTr("动效"); text: qsTr("关闭时所有过渡直接到终态")
            SegmentedControl {
                size: "sm"; model: [qsTr("关闭"), qsTr("减弱"), qsTr("标准")]
                currentIndex: ["off", "reduced", "standard"].indexOf(root.prim.motion)
                onActivated: i => root.restyle(() => root.set("motion", ["off", "reduced", "standard"][i]))
            }
        }
        SettingRow {
            title: qsTr("半透明侧栏"); text: qsTr("合成器支持时透出桌面的模糊")
            ToggleSwitch { checked: root.prim.translucentSidebar === true; onToggled: { const on = checked; root.restyle(() => root.set("translucentSidebar", on)); } }
        }
        SettingRow {
            title: qsTr("侧栏材质"); text: qsTr("磨砂: 着色 + 模糊; 液态玻璃: 边缘折射与高光 (LiquidGlass)")
            SegmentedControl {
                size: "sm"; model: [qsTr("不透明"), qsTr("磨砂"), qsTr("液态玻璃")]
                currentIndex: Math.max(0, ["solid", "frosted", "liquid"].indexOf(root.prim.material))
                onActivated: i => root.restyle(() => root.set("material", ["solid", "frosted", "liquid"][i]))
            }
        }
        SettingRow {
            title: qsTr("玻璃着色"); text: qsTr("着色盖住背景的比例; 越低越通透 (Vetta 96, 磨砂 ~70)")
            Slider { Layout.preferredWidth: 220; Layout.minimumWidth: 220; Layout.maximumWidth: 220; value: root.prim.glassOpacity === null || root.prim.glassOpacity === undefined ? (Theme.dark ? 72 : 80) : root.prim.glassOpacity; showValue: true; onMoved: root.set("glassOpacity", Math.round(value)) }
        }
    }

    SettingsGroup {
        title: qsTr("字体")
        SettingRow {
            title: qsTr("界面字体"); text: qsTr("留空为系统默认")
            TextField {
                implicitWidth: 200; size: "sm"; placeholderText: qsTr("系统默认")
                text: (root.prim.fonts || {}).ui || ""
                onEditingFinished: root.set("fonts.ui", text.length ? text : null)
            }
        }
        SettingRow {
            title: qsTr("等宽字体"); text: qsTr("代码, 数值, 路径")
            TextField {
                implicitWidth: 200; size: "sm"; placeholderText: qsTr("系统默认")
                font.family: Theme.fontMono
                text: (root.prim.fonts || {}).mono || ""
                onEditingFinished: root.set("fonts.mono", text.length ? text : null)
            }
        }
    }

    SettingsGroup {
        title: qsTr("语义色")
        description: qsTr("对比不足时自动调亮度; 浅色底版本按比例派生")
        ColorRow { title: qsTr("成功"); key: "semantic.success" }
        ColorRow { title: qsTr("警告"); key: "semantic.warning" }
        ColorRow { title: qsTr("危险"); key: "semantic.danger" }
        ColorRow { title: qsTr("信息"); key: "semantic.info" }
    }

    ThemeShare {
        visible: root.showShare
        variant: root.variant
    }
}
