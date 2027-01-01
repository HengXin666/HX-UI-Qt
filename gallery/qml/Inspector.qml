// The gallery's Workbench: what is on screen (page, group) and the live theme values it is drawn with.
import QtQuick
import QtQuick.Layouts
import HxUi

Workbench {
    id: root
    property var current: ({})
    title: "检查器"
    panelWidth: 300

    component Swatch: RowLayout {
        property string label
        property color value
        Layout.fillWidth: true
        spacing: Theme.space2
        Rectangle {
            implicitWidth: 14; implicitHeight: 14; radius: 4
            color: parent.value
            border.width: 1; border.color: Theme.border
        }
        Text { text: parent.label; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall; Layout.fillWidth: true }
        Text { text: parent.value.toString(); color: Theme.textFaint; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
    }

    Section {
        title: "当前页"
        KeyValueRow { key: "页面"; value: root.current.title || "" }
        KeyValueRow { key: "文件"; value: (root.current.file || "").charAt(0).toUpperCase() + (root.current.file || "").slice(1) + "Page.qml"; mono: true }
    }
    Section {
        title: "主题"
        KeyValueRow { key: "名称"; value: Theme.engine.name + (Theme.engine.modified ? " · 已修改" : "") }
        KeyValueRow { key: "变体"; value: Theme.dark ? "暗色" : "亮色" }
        KeyValueRow { key: "密度"; value: Theme.density }
        KeyValueRow { key: "动效"; value: Theme.motion }
    }
    Section {
        title: "派生色"
        spacing: Theme.space2
        Swatch { label: "background"; value: Theme.background }
        Swatch { label: "sidebar"; value: Theme.sidebar }
        Swatch { label: "card"; value: Theme.card }
        Swatch { label: "elevated"; value: Theme.elevated }
        Swatch { label: "textSecondary"; value: Theme.textSecondary }
        Swatch { label: "textFaint"; value: Theme.textFaint }
        Swatch { label: "accent"; value: Theme.brand }
        Swatch { label: "divider"; value: Theme.divider }
    }
}
