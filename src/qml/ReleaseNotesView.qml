// ReleaseNotesView: 更新日志, one block per version (newest first) with its Release notes rendered from Markdown;
// the running build is marked 当前, newer ones 新. Grows with its content: put it in a Page or a Flickable.
//   HxReleaseNotes { id: notes; owner: "o"; repo: "App"; currentVersion: Qt.application.version; revisionTag: "r" }
//   ReleaseNotesView { notes: notes; limit: 10 }
// notes: an HxReleaseNotes (or any object with state, message, releases and refresh()). It is refreshed when the
// view first shows and the notes were never loaded. Links open in the browser.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    required property var notes
    property int limit: 0 // 0: every version
    property bool autoLoad: true
    Layout.fillWidth: true
    spacing: Theme.space4

    readonly property var shownReleases: notes ? (limit > 0 ? notes.releases.slice(0, limit) : notes.releases) : []
    readonly property bool loading: notes !== null && notes.state === "loading"

    Component.onCompleted: if (autoLoad && notes && notes.state === "idle") notes.refresh()

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2
        Text {
            Layout.fillWidth: true
            text: root.notes ? (root.notes.message || (root.shownReleases.length
                  ? qsTr("共 %1 个版本").arg(root.notes.releases.length) : "")) : ""
            color: root.notes && root.notes.state === "error" ? Theme.destructive : Theme.textFaint
            font.pixelSize: Theme.fontCaption
            elide: Text.ElideRight
        }
        IconButton {
            iconName: "refresh-cw"
            size: 28
            busy: root.loading
            tip: qsTr("重新获取")
            onClicked: if (!root.loading) root.notes.refresh()
        }
    }

    EmptyState {
        Layout.fillWidth: true
        visible: root.shownReleases.length === 0 && !root.loading
        iconName: root.notes && root.notes.state === "error" ? "cloud" : "file-text"
        title: root.notes && root.notes.state === "error" ? qsTr("暂时拿不到更新日志") : qsTr("还没有更新日志")
        text: root.notes && root.notes.state === "error" ? qsTr("检查网络后点右上角重新获取") : ""
    }

    Repeater {
        model: root.shownReleases
        ColumnLayout {
            id: block
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: Theme.space2

            Rectangle {
                visible: block.index > 0
                Layout.fillWidth: true
                Layout.bottomMargin: Theme.space2
                implicitHeight: 1
                color: Theme.border
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2
                Text {
                    text: block.modelData.version
                    color: Theme.foreground
                    font.pixelSize: Theme.fontBody + 2
                    font.weight: Font.DemiBold
                }
                Badge { visible: block.modelData.current; text: qsTr("当前"); tone: "brand" }
                Badge { visible: block.modelData.newer; text: qsTr("新"); tone: "success"; iconName: "sparkles" }
                Badge { visible: block.modelData.prerelease; text: qsTr("预览"); tone: "warning" }
                Text {
                    text: block.modelData.date
                    color: Theme.textFaint
                    font.pixelSize: Theme.fontCaption
                }
                Item { Layout.fillWidth: true }
                IconButton {
                    visible: block.modelData.url !== ""
                    iconName: "external-link"
                    size: 26
                    iconSize: 14
                    tip: qsTr("在 GitHub 打开")
                    onClicked: Qt.openUrlExternally(block.modelData.url)
                }
            }
            MarkdownLabel {
                Layout.fillWidth: true
                markdown: block.modelData.body.trim() !== "" ? block.modelData.body : qsTr("*这个版本没有写更新说明*")
            }
        }
    }
}
