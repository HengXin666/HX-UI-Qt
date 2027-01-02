// TransferRow: one download task in a list: file-type icon, name, state tag, progress (or its segment map), size
// done / total, speed and time left, and hover actions (pause / resume, open folder, more).
//   ListView { model: tasks; delegate: TransferRow {
//       id: row; required property var model; required property int index
//       width: ListView.view.width; name: model.name; totalBytes: model.total; doneBytes: model.done
//       speed: model.speed; status: model.status; selected: view.currentIndex === index
//       onPauseRequested: tasks.pause(index); onResumeRequested: tasks.resume(index)
//       onOpenFolderRequested: tasks.reveal(index); onMoreRequested: (x, y) => menu.popup(row, x, y) } }
// status: downloading | connecting | queued | paused | verifying | seeding | done | failed. totalBytes <= 0 is unknown
// (an indeterminate bar while downloading). eta defaults to (total - done) / speed; `detail` replaces the speed and
// time-left text (an error message for a failed task: `error`). segments / levels (SegmentMap's inputs) show the
// segment map in place of the bar. Click asks with its modifiers (clicked), double click / Enter = activated,
// right click / Menu key = moreRequested(x, y) in row coordinates. Space pauses or resumes. The actions show on
// hover, focus or selection and fade with Theme.durFast; a progress tick only moves bindings.
// Saying only what is known: `statusText` / `statusTone` replace the tag's words and colour (e.g. 解析中 or 等待服务器
// instead of the built-in 连接中 for status connecting), `sizeText` replaces the size line, and `indeterminateBar:
// false` leaves an empty track instead of the running indeterminate bar while the size is unknown (default true,
// as before). `extraActions` are the host's own buttons, shown before pause / folder / more with the same fade;
// `defaultActions: false` drops those three (the Space / Enter / menu keys still emit their signals).
//   TransferRow { status: "connecting"; statusText: qsTr("解析中"); indeterminateBar: false
//                 extraActions: [ IconButton { size: 28; iconName: "link"; focusPolicy: Qt.NoFocus; onClicked: copy() } ] }
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    property string name
    property real totalBytes: 0
    property real doneBytes: 0
    property real speed: 0
    property real upSpeed: 0
    property real eta: HxUtil.etaSeconds(doneBytes, totalBytes, speed)
    property string status: "downloading"
    property string detail: ""
    property string error: ""
    property string kind: HxUtil.fileKind(name)
    property string iconName: ""
    property var segments
    property var levels
    property bool selected: false
    property bool showActions: true
    property string statusText: "" // replaces the tag's words for this status
    property string statusTone: "" // replaces the tag's tone (Badge tones: muted, brand, info, success, warning, destructive)
    property string sizeText: ""   // replaces the "done / total · %" line
    property bool indeterminateBar: true // false: an empty track, not a running bar, while the size is unknown
    property bool defaultActions: true   // pause / resume, open folder, more
    property alias extraActions: extraRow.data
    readonly property bool hovered: hover.hovered
    readonly property real progress: totalBytes > 0 ? Math.min(1, doneBytes / totalBytes) : (status === "done" ? 1 : -1)
    readonly property bool live: status === "downloading" || status === "connecting" || status === "seeding" || status === "queued" || status === "verifying"
    readonly property bool resumable: status === "paused" || status === "failed"
    signal clicked(int modifiers)
    signal activated()
    signal pauseRequested()
    signal resumeRequested()
    signal openRequested()
    signal openFolderRequested()
    signal moreRequested(real x, real y)

    readonly property var stateInfo: ({
        downloading: { text: qsTr("下载中"), tone: "brand" }, connecting: { text: qsTr("连接中"), tone: "info" },
        queued: { text: qsTr("排队中"), tone: "muted" }, paused: { text: qsTr("已暂停"), tone: "warning" },
        verifying: { text: qsTr("校验中"), tone: "info" }, seeding: { text: qsTr("做种中"), tone: "success" },
        done: { text: qsTr("已完成"), tone: "success" }, failed: { text: qsTr("失败"), tone: "destructive" }
    })
    readonly property var baseTag: stateInfo[status] || { text: status, tone: "muted" }
    readonly property var tag: ({ text: statusText !== "" ? statusText : baseTag.text,
                                  tone: statusTone !== "" ? statusTone : baseTag.tone })
    readonly property var kindIcon: ({ video: "file-play", audio: "file-music", image: "file-image", archive: "file-archive",
        document: "file-text", code: "file-code", app: "app-window", disc: "disc", torrent: "magnet" })
    readonly property color kindTint: kind === "video" ? Theme.chart4 : kind === "audio" ? Theme.chart2
        : kind === "image" ? Theme.chart5 : kind === "archive" ? Theme.chart3 : kind === "app" || kind === "torrent" ? Theme.brand
        : Theme.mutedForeground

    function primary() {
        if (resumable) resumeRequested();
        else if (live) pauseRequested();
        else if (status === "done") openRequested();
    }

    implicitWidth: 560
    implicitHeight: 64
    activeFocusOnTab: true
    Accessible.role: Accessible.ListItem
    Accessible.name: name + ", " + tag.text + (progress >= 0 ? ", " + Math.round(progress * 100) + "%" : "")
    Accessible.selected: selected

    Keys.onSpacePressed: primary()
    Keys.onReturnPressed: activated()
    Keys.onEnterPressed: activated()
    Keys.onMenuPressed: moreRequested(width - Theme.space4, height)
    Keys.onPressed: e => { if (e.key === Qt.Key_F10 && (e.modifiers & Qt.ShiftModifier)) { moreRequested(width - Theme.space4, height); e.accepted = true; } }

    HoverHandler { id: hover }
    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusMd
        color: root.selected ? Theme.brandSoft : root.hovered ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: root.activeFocus; anchors.margins: -1; radius: Theme.radiusMd + 1 }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: m => root.forceActiveFocus(Qt.MouseFocusReason)
        onClicked: m => m.button === Qt.RightButton ? root.moreRequested(m.x, m.y) : root.clicked(m.modifiers)
        onDoubleClicked: m => { if (m.button === Qt.LeftButton) root.activated(); }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.space3
        anchors.rightMargin: Theme.space2
        spacing: Theme.space3

        Rectangle {
            implicitWidth: 34
            implicitHeight: 34
            radius: Theme.radiusSm
            color: Qt.rgba(root.kindTint.r, root.kindTint.g, root.kindTint.b, 0.14)
            Icon {
                anchors.centerIn: parent
                name: root.iconName !== "" ? root.iconName : (root.kindIcon[root.kind] || "file")
                size: 18
                color: root.kindTint
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2
                Text {
                    Layout.fillWidth: true
                    text: root.name
                    elide: Text.ElideMiddle
                    color: root.status === "failed" ? Theme.mutedForeground : Theme.foreground
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.Medium
                }
                Badge { objectName: "statusBadge"; text: root.tag.text; tone: root.tag.tone; dot: root.status === "downloading" || root.status === "seeding" }
            }
            Loader {
                Layout.fillWidth: true
                active: root.segments !== undefined || root.levels !== undefined
                visible: active
                sourceComponent: SegmentMap {
                    hoverEnabled: false
                    thickness: 5
                    segments: root.segments
                    levels: root.levels
                    total: root.totalBytes
                }
            }
            ProgressBar {
                objectName: "progressBar"
                Layout.fillWidth: true
                visible: root.segments === undefined && root.levels === undefined
                thickness: 4
                value: Math.max(0, root.progress)
                indeterminate: root.indeterminateBar && root.progress < 0 && (root.status === "downloading" || root.status === "connecting")
                tone: root.status === "paused" ? "warning" : root.status === "failed" ? "danger"
                    : root.status === "done" || root.status === "seeding" ? "success" : "brand"
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space3
                Text {
                    objectName: "sizeLabel"
                    text: root.sizeText !== "" ? root.sizeText : root.totalBytes > 0
                        ? (root.status === "done" || root.status === "seeding" ? HxUtil.formatBytes(root.totalBytes)
                           : HxUtil.formatBytes(root.doneBytes) + " / " + HxUtil.formatBytes(root.totalBytes) + " · " + Math.floor(root.progress * 100) + "%")
                        : HxUtil.formatBytes(root.doneBytes) + " / " + qsTr("未知大小")
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontCaption
                    font.features: { "tnum": 1 }
                }
                Item { Layout.fillWidth: true }
                Text {
                    Layout.maximumWidth: root.width * 0.5
                    visible: text.length > 0
                    text: root.status === "failed" ? (root.error || root.detail) : root.detail
                    elide: Text.ElideRight
                    color: root.status === "failed" ? Theme.destructive : Theme.mutedForeground
                    font.pixelSize: Theme.fontCaption
                }
                Row {
                    visible: root.detail === "" && root.status !== "failed" && (root.status === "downloading" || root.status === "seeding")
                    spacing: Theme.space3
                    Repeater {
                        model: [{ icon: "arrow-down", v: root.speed, tint: Theme.chart2, on: root.status === "downloading" },
                                { icon: "arrow-up", v: root.upSpeed, tint: Theme.chart1, on: root.upSpeed > 0 || root.status === "seeding" }]
                        delegate: Row {
                            required property var modelData
                            visible: modelData.on
                            spacing: 2
                            Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 12; color: modelData.tint }
                            Text {
                                text: HxUtil.formatSpeed(modelData.v)
                                color: Theme.foreground
                                font.pixelSize: Theme.fontCaption
                                font.features: { "tnum": 1 }
                            }
                        }
                    }
                    Text {
                        visible: root.status === "downloading"
                        text: qsTr("剩余 %1").arg(HxUtil.formatEta(root.eta))
                        color: Theme.mutedForeground
                        font.pixelSize: Theme.fontCaption
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }

        Row {
            id: actions
            visible: root.showActions
            Row { id: extraRow; spacing: 2 }
            spacing: 2
            readonly property bool shown: root.hovered || root.selected || root.activeFocus
            opacity: shown ? 1 : 0
            enabled: shown
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            IconButton {
                objectName: "primaryButton"
                size: 28
                visible: root.defaultActions && (root.live || root.resumable || root.status === "done")
                focusPolicy: Qt.NoFocus
                iconName: root.resumable ? (root.status === "failed" ? "rotate-ccw" : "play") : root.status === "done" ? "external-link" : "pause"
                tip: root.resumable ? (root.status === "failed" ? qsTr("重试") : qsTr("继续")) : root.status === "done" ? qsTr("打开") : qsTr("暂停")
                onClicked: root.primary()
            }
            IconButton {
                objectName: "folderButton"
                size: 28
                visible: root.defaultActions
                focusPolicy: Qt.NoFocus
                iconName: "folder-open"
                tip: qsTr("打开所在文件夹")
                onClicked: root.openFolderRequested()
            }
            IconButton {
                id: more
                objectName: "moreButton"
                size: 28
                visible: root.defaultActions
                focusPolicy: Qt.NoFocus
                iconName: "ellipsis"
                tip: qsTr("更多")
                onClicked: { const p = more.mapToItem(root, 0, more.height); root.moreRequested(p.x, p.y); }
            }
        }
    }
}
