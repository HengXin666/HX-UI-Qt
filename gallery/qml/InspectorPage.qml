// 检查器: Inspector next to a selection, as in a Workbench: pick an object on the left, its properties show on the
// right in collapsible groups; click (or Enter on) a value to copy it.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    required property var window
    property int selected: 0
    title: "检查器"
    subtitle: "属性分组可折叠, 值点一下即复制. 窗口右侧的工作台里也是它."

    readonly property var objects: [
        { name: "photo-1.jpg", icon: "image", groups: [
            { title: "文件", rows: [ { key: "名称", value: "photo-1.jpg" }, { key: "大小", value: "2.4 MB" }, { key: "路径", value: "/home/hx/Pictures/2026/photo-1.jpg", mono: true } ] },
            { title: "图像", rows: [ { key: "尺寸", value: "4032 × 3024" }, { key: "色彩", value: "Display P3" }, { key: "相机", value: "X100VI · 23 mm f/2" } ] },
            { title: "时间", collapsed: true, rows: [ { key: "拍摄", value: "2026-11-02 18:42" }, { key: "修改", value: "2026-12-30 09:10" } ] }
        ] },
        { name: "hk-edge-02", icon: "server", groups: [
            { title: "节点", rows: [ { key: "地址", value: "103.151.172.9:443", mono: true }, { key: "协议", value: "vless + reality" }, { key: "延迟", value: "38 ms" } ] },
            { title: "流量", rows: [ { key: "今日", value: "1.82 GB" }, { key: "本月", value: "64.3 GB" } ] },
            { title: "标识", rows: [ { key: "UUID", value: "9b1d2f64-7a0e-4c39-8d11-5f2a6e0c7b93", mono: true } ] }
        ] },
        { name: "强调色", icon: "palette", groups: [
            { title: "颜色", rows: [ { key: "accent", value: String(Theme.focusRing), mono: true }, { key: "accentSoft", value: String(Theme.accentSoft), mono: true }, { key: "link", value: String(Theme.link), mono: true } ] },
            { title: "对比", rows: [ { key: "与表面", value: Theme.engine.contrastRatio(Theme.focusRing, Theme.background).toFixed(2) + " : 1" } ] }
        ] }
    ]
    function foldAll() { inspector.folded = { "文件": false, "图像": true, "时间": true }; }
    function closeAll() { inspector.folded = ({}); selected = 0; }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        ColumnLayout {
            Layout.fillWidth: false // (the items' fillWidth would otherwise make the list take the row)
            Layout.preferredWidth: 220
            Layout.maximumWidth: 220
            Layout.alignment: Qt.AlignTop
            spacing: 1
            Repeater {
                model: page.objects
                delegate: SidebarItem {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    text: modelData.name
                    iconName: modelData.icon
                    selected: page.selected === index
                    onClicked: page.selected = index
                }
            }
            Button {
                Layout.topMargin: Theme.space4
                size: "sm"; variant: "ghost"; iconName: "panel-right"
                text: page.window.workbenchOpen ? "收起工作台" : "在工作台查看本页"
                onClicked: page.window.toggleWorkbench()
            }
        }
        Inset {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            tone: "sunken"
            padding: Theme.space3
            Inspector {
                id: inspector
                groups: page.objects[page.selected].groups
                onCopied: (key, value) => page.window.toast("已复制 " + key, "success", 1600)
            }
        }
    }
}
