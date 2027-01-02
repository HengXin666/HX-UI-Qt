// ReleaseCompareView: 版本对比. Pick two versions; every change after the older one up to the newer one is merged
// into one list by kind (新功能, 修复, 性能, 其他), each PR once. Defaults to 当前版本 → 最新.
//   ReleaseCompareView { notes: notes }                 // notes: an HxReleaseNotes
//   ReleaseCompareView { notes: notes; from: "0.1.0-r12"; to: "0.1.0-r21" }
// Grows with its content: put it in a Page or a Flickable. Links open in the browser.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    required property var notes
    property string currentVersion: notes ? notes.currentVersion : ""
    property string from: "" // empty: the current version
    property string to: ""   // empty: the newest
    property bool autoLoad: true
    Layout.fillWidth: true
    spacing: Theme.space3

    readonly property var versions: notes ? notes.versions : []
    readonly property string fromVersion: from !== "" ? from
        : currentVersion !== "" ? currentVersion : versions.length ? versions[versions.length - 1] : ""
    readonly property string toVersion: to !== "" ? to : notes ? notes.latest : ""
    // reading notes.releases makes these follow a refresh
    readonly property var range: notes && notes.releases && fromVersion && toVersion ? notes.between(fromVersion, toVersion) : []
    readonly property string merged: notes && notes.releases && fromVersion && toVersion ? notes.summary(fromVersion, toVersion) : ""

    function reset() { from = ""; to = ""; }
    function swap() { const f = fromVersion; from = toVersion; to = f; }

    Component.onCompleted: if (autoLoad && notes && notes.state === "idle") notes.refresh()

    component VersionPicker: Button {
        id: picker
        property string value
        signal picked(string version)
        variant: "secondary"
        size: "sm"
        iconName: "chevron-down"
        text: value === "" ? qsTr("选择版本") : value + (value === root.currentVersion ? qsTr(" (当前)") : "")
        onClicked: menu.popup(picker, 0, picker.height + 4)
        Menu {
            id: menu
            model: {
                const list = root.versions.slice();
                if (root.currentVersion !== "" && list.indexOf(root.currentVersion) < 0)
                    list.push(root.currentVersion);
                return list.map(v => ({ id: v, text: v + (v === root.currentVersion ? qsTr(" (当前)") : ""),
                                        checkable: true, checked: v === picker.value }));
            }
            onTriggered: id => picker.picked(id)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2
        Text { text: qsTr("从"); color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall }
        VersionPicker { value: root.fromVersion; onPicked: v => root.from = v }
        Icon { name: "arrow-right"; size: 14; color: Theme.mutedForeground }
        Text { text: qsTr("到"); color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall }
        VersionPicker { value: root.toVersion; onPicked: v => root.to = v }
        IconButton { iconName: "arrow-up-down"; size: 28; tip: qsTr("交换"); onClicked: root.swap() }
        Item { Layout.fillWidth: true }
        Button {
            visible: root.from !== "" || root.to !== ""
            variant: "ghost"
            size: "sm"
            text: qsTr("当前 → 最新")
            onClicked: root.reset()
        }
    }

    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textFaint
        font.pixelSize: Theme.fontCaption
        text: !root.notes || root.notes.state === "loading" && root.versions.length === 0 ? qsTr("正在获取更新日志…")
            : root.range.length === 0 ? (root.fromVersion === root.toVersion ? qsTr("两边是同一个版本")
                                         : qsTr("这两个版本之间没有发布"))
            : qsTr("%1 个版本: %2").arg(root.range.length)
                  .arg(root.range.length > 6 ? root.range[root.range.length - 1].version + " … " + root.range[0].version
                                             : root.range.map(r => r.version).reverse().join(", "))
    }

    Rectangle {
        Layout.fillWidth: true
        visible: root.range.length > 0
        implicitHeight: body.implicitHeight + 2 * Theme.space4
        radius: Theme.radiusLg
        color: Theme.muted
        MarkdownLabel {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.space4
            markdown: root.merged !== "" ? root.merged : qsTr("*这些版本没有写更新说明*")
        }
    }
}
