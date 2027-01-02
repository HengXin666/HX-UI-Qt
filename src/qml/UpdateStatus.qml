// UpdateStatus: the settings row for an HxUpdater (Studio's UpdateStatus): current version and state,
// download progress, and the one button the state calls for: 检查更新 / 下载并安装 / 立即重启 / 重试.
//   UpdateStatus { updater: myUpdater; showPrefs: true }
// showPrefs adds the 自动检查 / 自动安装 switches bound to the updater's preferences.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    required property var updater
    property string currentVersion: updater ? updater.currentVersion : ""
    property bool showPrefs: false
    Layout.fillWidth: true
    spacing: Theme.space2

    readonly property string st: updater ? updater.state : "idle"
    readonly property var action: st === "available" ? { t: qsTr("下载并安装"), i: "download", f: () => updater.install() }
        : st === "ready" ? { t: qsTr("立即重启"), i: "rotate-ccw", f: () => updater.restart() }
        : st === "error" && updater.latest !== "" ? { t: qsTr("重试"), i: "refresh-cw", f: () => updater.install() }
        : st === "checking" || st === "downloading" || st === "unsupported" ? null
        : { t: qsTr("检查更新"), i: "refresh-cw", f: () => updater.check() }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space3
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            RowLayout {
                spacing: Theme.space2
                Text { text: qsTr("当前版本 ") + root.currentVersion; color: Theme.foreground; font.pixelSize: Theme.fontBody }
                Badge {
                    visible: root.st === "available" || root.st === "ready"
                    text: root.updater ? root.updater.latest : ""
                    tone: "brand"
                    iconName: "arrow-up"
                }
                Spinner { visible: root.st === "checking"; size: 13; running: visible }
            }
            Text {
                Layout.fillWidth: true
                text: root.updater ? root.updater.message : ""
                visible: text.length > 0
                wrapMode: Text.Wrap
                color: root.st === "error" ? Theme.destructive
                     : root.st === "available" || root.st === "ready" ? Theme.brand : Theme.textFaint
                font.pixelSize: Theme.fontCaption
            }
        }
        Text {
            visible: root.updater && root.updater.notesUrl !== "" && (root.st === "available" || root.st === "ready")
            text: qsTr("更新说明")
            color: notesArea.containsMouse ? Theme.brand : Theme.mutedForeground
            font.pixelSize: Theme.fontSmall
            font.underline: notesArea.containsMouse
            Ripple { id: notesRip; anchors.fill: parent; anchors.margins: -3; radius: Theme.radiusSm }
            MouseArea { id: notesArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPressed: m => notesRip.press(m.x + 3, m.y + 3); onReleased: notesRip.release(); onCanceled: notesRip.release(); onClicked: Qt.openUrlExternally(root.updater.notesUrl) }
        }
        Button {
            visible: root.action !== null
            size: "sm"
            variant: root.st === "available" || root.st === "ready" ? "default" : "secondary"
            iconName: root.action ? root.action.i : ""
            text: root.action ? root.action.t : ""
            onClicked: root.action.f()
        }
    }
    ProgressBar {
        visible: root.st === "downloading"
        Layout.fillWidth: true
        value: root.updater ? root.updater.progress : 0
    }
    RowLayout {
        visible: root.showPrefs && root.updater && root.updater.supported
        Layout.fillWidth: true
        Layout.topMargin: Theme.space1
        spacing: Theme.space4
        Text { text: qsTr("启动时自动检查"); color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall }
        ToggleSwitch { checked: root.updater ? root.updater.autoCheck : false; onToggled: root.updater.autoCheck = checked }
        Text { text: qsTr("自动安装"); color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall; Layout.leftMargin: Theme.space2 }
        ToggleSwitch { checked: root.updater ? root.updater.autoInstall : false; onToggled: root.updater.autoInstall = checked }
        Item { Layout.fillWidth: true }
    }
}
