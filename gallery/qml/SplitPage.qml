// 分栏: SplitPane side by side and stacked, the layout of a file manager (tree | list, list over preview,
// two lists in dual-pane mode). The page keeps each ratio, as an app keeps it in its settings.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property real outer: 0.3
    property real inner: 0.62
    property real dual: 0.5

    title: "分栏"
    subtitle: "SplitPane: 拖分隔条调比例, 双击还原, 最小尺寸; Tab 聚焦分隔条后方向键调 (Shift 4 倍), Home / End 到边, Enter 还原"

    component Pane: Rectangle {
        property string name
        property string iconName: "folder"
        radius: Theme.radiusSm
        color: Theme.muted
        clip: true
        Column {
            anchors.centerIn: parent
            spacing: 4
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: parent.parent.iconName; size: 18; color: Theme.mutedForeground }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.name; color: Theme.foreground; font.pixelSize: Theme.fontBody }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Math.round(parent.parent.width) + " × " + Math.round(parent.parent.height)
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
                font.features: { "tnum": 1 }
            }
        }
    }

    Section {
        name: "SplitPane"
        note: "嵌套: 左右分 (文件夹 | 右边), 右边再上下分 (列表 / 预览); 比例绑在页面属性上, onRatioEdited 写回, 绑定不断"
        actions: [ Button { size: "sm"; kind: "ghost"; iconName: "rotate-ccw"; text: "还原"; onClicked: { page.outer = 0.3; page.inner = 0.62; } } ]
        SplitPane {
            Layout.fillWidth: true
            Layout.preferredHeight: 300
            ratio: page.outer
            defaultRatio: 0.3
            firstMinimum: 140
            secondMinimum: 260
            onRatioEdited: r => page.outer = r
            Pane { name: "文件夹"; iconName: "folder-tree" }
            SplitPane {
                orientation: Qt.Vertical
                ratio: page.inner
                defaultRatio: 0.62
                firstMinimum: 80
                secondMinimum: 60
                onRatioEdited: r => page.inner = r
                Pane { name: "文件列表"; iconName: "list" }
                Pane { name: "预览"; iconName: "image" }
            }
        }
        RowLayout {
            spacing: Theme.space4
            KeyValueRow { key: "左右 ratio"; value: page.outer.toFixed(3); mono: true }
            KeyValueRow { key: "上下 ratio"; value: page.inner.toFixed(3); mono: true }
        }
    }

    Section {
        name: "双栏 (live: false)"
        note: "拖动时只画一条引导线, 松手才排一次版, 给重的面板 (十万行列表) 用"
        SplitPane {
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            live: false
            ratio: page.dual
            onRatioEdited: r => page.dual = r
            Pane { name: "~/Downloads"; iconName: "download" }
            Pane { name: "/run/media/hx/T7"; iconName: "hard-drive" }
        }
    }
}
