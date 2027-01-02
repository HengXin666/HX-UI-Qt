// The gallery's Workbench: an Inspector of what is on screen (page, group) and the live theme it is drawn with.
import QtQuick
import QtQuick.Layouts
import HxUi

Workbench {
    id: root
    property var current: ({})
    property var window: null
    title: "检查器"
    panelWidth: 300

    // the rows are built once per theme change: a binding reading 15 Theme values ran once per value that changed
    // (a mode switch re-made the Inspector's rows ~15 times, 70-85 ms of the switch's ~95 ms)
    readonly property var _inputs: [Theme.derived, Theme.dark, Theme.engine.name, Theme.engine.modified, root.current]
    on_InputsChanged: Qt.callLater(root._rebuild)
    Component.onCompleted: _rebuild()
    function _rebuild() {
        inspector.groups = [
            { title: "当前页", rows: [
                { key: "页面", value: root.current.title || "" },
                { key: "文件", value: (root.current.file || "").charAt(0).toUpperCase() + (root.current.file || "").slice(1) + "Page.qml", mono: true }
            ] },
            { title: "主题", rows: [
                { key: "名称", value: Theme.engine.name + (Theme.engine.modified ? " · 已修改" : "") },
                { key: "变体", value: Theme.dark ? "暗色" : "亮色" },
                { key: "密度", value: Theme.density },
                { key: "动效", value: Theme.motion },
                { key: "圆角", value: Theme.radiusSm + " / " + Theme.radiusMd + " / " + Theme.radiusXl, mono: true }
            ] },
            { title: "派生色", rows: ["background", "sidebar", "card", "elevated", "hover", "textSecondary", "textFaint", "divider"]
                .map(k => ({ key: k, value: String(Theme[k]), mono: true }))
                .concat([{ key: "accent", value: String(Theme.focusRing), mono: true }]) }
        ];
    }

    Inspector {
        id: inspector
        onCopied: (key, value) => { if (root.window) root.window.toast("已复制 " + key, "success", 1600); }
    }
}
