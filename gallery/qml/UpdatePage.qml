// 自动更新: UpdateStatus bound to a real HxUpdater (not an AppImage here, so "unsupported") and to two
// stand-ins showing the other states.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    title: "自动更新"
    subtitle: "HxUpdater: 查 GitHub 最新 Release, 下载 AppImage 与 SHA256SUMS, 校验后原地替换, 提示重启. 来自 HXLoLi Studio 的更新器."

    HxUpdater {
        id: real
        owner: "HengXin666"
        repo: "HX-UI-Qt"
        currentVersion: HxUtil.version
        assetPattern: "hxui-gallery-{version}-{arch}.AppImage"
        urlEnv: "HXUI_GALLERY_UPDATE_URL"
    }
    component FakeUpdater: QtObject {
        property string state
        property string message
        property string latest: "0.2.0"
        property string notesUrl: "https://github.com/HengXin666/HX-UI-Qt/releases"
        property real progress: 0
        property bool supported: true
        property bool autoCheck: true
        property bool autoInstall: false
        property string currentVersion: HxUtil.version
        function check() {}
        function install() {}
        function restart() {}
    }

    Section {
        name: "UpdateStatus"
        note: "设置页里的一行: 按状态给出 检查更新 / 下载并安装 / 立即重启"
        spacing: Theme.space5
        UpdateStatus { updater: real }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
        UpdateStatus {
            showPrefs: true
            updater: FakeUpdater { state: "available"; message: "发现新版本 0.2.0" }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
        UpdateStatus { updater: FakeUpdater { state: "downloading"; message: "正在下载 0.2.0"; progress: 0.46 } }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
        UpdateStatus { updater: FakeUpdater { state: "ready"; message: "已更新到 0.2.0, 重启后生效" } }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }
        UpdateStatus { updater: FakeUpdater { state: "error"; latest: "0.2.0"; message: "校验不符, 已丢弃下载: 期望 3f2a…, 实际 9c41…" } }
    }

    Section {
        name: "接入"
        note: "宿主程序里的写法"
        CodeEditor {
            Layout.fillWidth: true
            implicitHeight: 190
            readOnly: true
            text: "HxUpdater {\n    id: updater\n    owner: \"HengXin666\"; repo: \"HXLoLi-Studio\"\n    currentVersion: Qt.application.version\n    assetPattern: \"HXLoLi_Studio-{version}-{arch}.AppImage\"\n    urlEnv: \"HXLOLI_STUDIO_UPDATE_URL\"\n    settingsGroup: \"update\"\n    Component.onCompleted: checkOnStartup()\n}\nUpdateStatus { updater: updater; showPrefs: true }"
        }
    }
}
