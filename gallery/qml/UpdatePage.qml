// 自动更新: UpdateBanner in its states, 更新日志 and 版本对比 over a demo release list (HxReleaseNotes reading a
// bundled JSON), and UpdateStatus bound to a real HxUpdater (not an AppImage here, so "unsupported") and stand-ins.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property int notesTab: 0
    title: "自动更新"
    subtitle: "检查、下载、校验并替换。"
    function showCompare() { notesTab = 1; }

    HxUpdater {
        id: real
        owner: "BileCig518"
        repo: "HX-UI-Qt"
        currentVersion: HxUtil.version
        assetPattern: "hxui-gallery-{version}-{arch}.AppImage"
        urlEnv: "HXUI_GALLERY_UPDATE_URL"
    }
    component StatusRow: UpdateStatus { Layout.fillWidth: true; Layout.topMargin: Theme.space3; Layout.bottomMargin: Theme.space3 }
    component FakeUpdater: QtObject {
        property string state
        property string message
        property string latest: "0.2.0"
        property string notesUrl: "https://github.com/BileCig518/HX-UI-Qt/releases"
        property real progress: 0
        property bool supported: true
        property bool autoCheck: true
        property bool autoInstall: false
        property string currentVersion: HxUtil.version
        function check() {}
        function install() {}
        function restart() {}
    }
    HxReleaseNotes {
        id: demoNotes
        owner: "example"
        repo: "App"
        currentVersion: "0.1.0-r18"
        revisionTag: "r"
        releaseUrl: "qrc:/qt/qml/Gallery/assets/releases-demo.json"
    }

    Demo {
        name: "UpdateBanner"
        note: "窗口顶部的提示条: 有新版 / 下载进度 / 重启生效, 失败可重试; 点 x 稍后再说, 不会自己重启"
        spacing: Theme.space3
        UpdateBanner { updater: FakeUpdater { state: "available"; latest: "0.1.0-r21"; currentVersion: "0.1.0-r18" } }
        UpdateBanner { updater: FakeUpdater { state: "downloading"; latest: "0.1.0-r21"; progress: 0.46 } }
        UpdateBanner { updater: FakeUpdater { state: "ready"; latest: "0.1.0-r21" } }
        UpdateBanner {
            updater: FakeUpdater { state: "error"; latest: "0.1.0-r21"; message: "校验不符, 已丢弃下载, 旧版本没动" }
        }
    }
    Staged {
        stage: 1
        Demo {
            name: "ReleaseNotesView / ReleaseCompareView"
            note: "HxReleaseNotes 读 Release 列表 (此处为内置演示, 当前 0.1.0-r18); 对比默认 当前 → 最新, 区间内的改动按类型合并, 同一 PR 只出现一次"
            SegmentedControl {
                size: "sm"
                currentIndex: page.notesTab
                model: [{ text: "更新日志", icon: "file-text" }, { text: "版本对比", icon: "list" }]
                onActivated: i => page.notesTab = i
            }
            ReleaseNotesView { visible: page.notesTab === 0; notes: demoNotes; limit: 3 }
            // made when its tab is first chosen
            Loader {
                Layout.fillWidth: true
                active: page.notesTab === 1
                visible: active
                sourceComponent: ReleaseCompareView { notes: demoNotes }
            }
        }
    }
    Staged {
        stage: 2
        Demo {
            name: "UpdateStatus"
            note: "设置页里的一行: 按状态给出 检查更新 / 下载并安装 / 立即重启"
            InsetGroup {
                StatusRow { updater: real }
                Divider {}
                StatusRow { showPrefs: true; updater: FakeUpdater { state: "available"; message: "发现新版本 0.2.0" } }
                Divider {}
                StatusRow { updater: FakeUpdater { state: "downloading"; message: "正在下载 0.2.0"; progress: 0.46 } }
                Divider {}
                StatusRow { updater: FakeUpdater { state: "ready"; message: "已更新到 0.2.0, 重启后生效" } }
                Divider {}
                StatusRow { updater: FakeUpdater { state: "error"; latest: "0.2.0"; message: "校验不符, 已丢弃下载: 期望 3f2a…, 实际 9c41…" } }
            }
        }
    }
    Staged {
        stage: 3
        Demo {
            name: "接入"
            note: "宿主程序里的写法"
            CodeEditor {
                Layout.fillWidth: true
                implicitHeight: 190
                readOnly: true
                text: "HxUpdater {\n    id: updater\n    owner: \"BileCig518\"; repo: \"HXLoLi-Studio\"\n    currentVersion: Qt.application.version\n    assetPattern: \"HXLoLi_Studio-{version}-{arch}.AppImage\"\n    urlEnv: \"HXLOLI_STUDIO_UPDATE_URL\"\n    settingsGroup: \"update\"\n    Component.onCompleted: checkOnStartup()\n}\nUpdateStatus { updater: updater; showPrefs: true }"
            }
        }
    }
}
