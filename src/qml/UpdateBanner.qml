// UpdateBanner: the strip at the top of a window for an HxUpdater: 有新版 (看更新日志, 下载更新), 下载进度,
// 已下载 重启后生效 (立即重启), 下载失败 (重试). Hidden in every other state, and after 稍后 until the version or
// state changes; it never restarts by itself.
//   UpdateBanner { updater: updater; onNotesRequested: openSettings("更新") }
// Place it above the content (a ColumnLayout row, or anchored to the top); it takes no height while hidden.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    required property var updater
    property bool showNotes: true // the 更新日志 button (emits notesRequested)
    property string dismissedKey: ""
    signal notesRequested()

    readonly property string st: updater ? updater.state : "idle"
    readonly property string version: updater ? updater.latest : ""
    readonly property string key: st + "/" + version
    readonly property bool relevant: st === "available" || st === "downloading" || st === "ready"
                                     || (st === "error" && version !== "")
    readonly property bool shown: relevant && key !== dismissedKey
    readonly property color toneColor: st === "error" ? Theme.destructive : st === "ready" ? Theme.success : Theme.brand

    Layout.fillWidth: true
    implicitWidth: 520
    implicitHeight: shown ? row.implicitHeight + 2 * Theme.space2 : 0
    visible: implicitHeight > 0.5
    opacity: shown ? 1 : 0
    clip: true
    color: Qt.rgba(toneColor.r, toneColor.g, toneColor.b, Theme.dark ? 0.14 : 0.1)
    Behavior on implicitHeight { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
    Behavior on color { ColorAnimation { duration: Theme.durBase } }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, 0.3)
    }

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.space4
        anchors.rightMargin: Theme.space2
        spacing: Theme.space3

        Icon {
            name: root.st === "error" ? "circle-x" : root.st === "ready" ? "circle-check"
                : root.st === "downloading" ? "download" : "rocket"
            size: 16
            color: root.toneColor
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                color: Theme.foreground
                font.pixelSize: Theme.fontBody
                font.weight: Font.Medium
                text: root.st === "available" ? qsTr("发现新版本 %1").arg(root.version)
                    : root.st === "downloading" ? qsTr("正在下载 %1 · %2%").arg(root.version)
                                                  .arg(Math.round((root.updater ? root.updater.progress : 0) * 100))
                    : root.st === "ready" ? qsTr("%1 已下载并校验, 重启后生效").arg(root.version)
                    : qsTr("更新到 %1 失败").arg(root.version)
            }
            Text {
                Layout.fillWidth: true
                visible: text !== "" && root.st !== "downloading"
                elide: Text.ElideRight
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontCaption
                text: root.st === "error" ? (root.updater ? root.updater.message : "")
                    : root.st === "ready" ? qsTr("旧版本会保留, 可以回退; 你的文件和设置不受影响")
                    : root.updater && root.updater.currentVersion ? qsTr("当前 %1").arg(root.updater.currentVersion) : ""
            }
            ProgressBar {
                Layout.fillWidth: true
                Layout.maximumWidth: 360
                visible: root.st === "downloading"
                value: root.updater ? root.updater.progress : 0
            }
        }
        Button {
            visible: root.showNotes && root.st !== "downloading"
            kind: "ghost"
            size: "sm"
            iconName: "file-text"
            text: qsTr("更新日志")
            onClicked: root.notesRequested()
        }
        Button {
            visible: root.st === "available" || root.st === "error" || root.st === "ready"
            kind: root.st === "error" ? "secondary" : "primary"
            size: "sm"
            iconName: root.st === "ready" ? "rotate-ccw" : root.st === "error" ? "refresh-cw" : "download"
            text: root.st === "ready" ? qsTr("立即重启") : root.st === "error" ? qsTr("重试") : qsTr("下载更新")
            onClicked: root.st === "ready" ? root.updater.restart() : root.updater.install()
        }
        IconButton {
            iconName: "x"
            size: 28
            tip: root.st === "downloading" ? qsTr("在后台下载") : qsTr("稍后")
            onClicked: root.dismissedKey = root.key
        }
    }
}
