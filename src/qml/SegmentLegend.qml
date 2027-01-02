// SegmentLegend: one legend for the SegmentMaps of a view (a task's overview and its segment list can share it).
//   SegmentLegend { segments: task.segments }   // byte ranges: 已下载 / 正在写入 / (较慢) / (失败) / 未下载 / 部分写入
//   SegmentLegend { pieces: true }              // torrent pieces: 已有 / 部分 / 缺少
// The swatches use SegmentMap's default colours (set doneColor … pendingColor when the map's are changed). With
// `adaptive` (default) 较慢 and 失败 show only while a segment is in that state; `adaptive: false` lists them always.
// The 部分写入 swatch (`partial`, default on) explains the lighter cells: a cell covers a short byte range, and where
// a segment starts or stops inside it only part of it is written, so it is tinted between pending and done.
import QtQuick

Flow {
    id: root
    property bool pieces: false
    property var segments: []
    property bool adaptive: true
    property bool partial: true
    property string partialText: pieces ? qsTr("部分") : qsTr("部分写入")
    property color pendingColor: Theme.border
    property color doneColor: Theme.brand
    property color activeColor: Theme.success
    property color slowColor: Theme.warning
    property color failedColor: Theme.destructive
    readonly property bool hasSlow: (segments || []).some(s => s.state === "slow")
    readonly property bool hasFailed: (segments || []).some(s => s.state === "failed")
    // what is shown: [{ color, text, part }]
    readonly property var items: pieces
        ? [{ color: doneColor, text: qsTr("已有") }]
          .concat(partial ? [{ color: doneColor, part: true, text: partialText }] : [])
          .concat([{ color: pendingColor, text: qsTr("缺少") }])
        : [{ color: doneColor, text: qsTr("已下载") }, { color: activeColor, text: qsTr("正在写入") }]
          .concat(!adaptive || hasSlow ? [{ color: slowColor, text: qsTr("较慢") }] : [])
          .concat(!adaptive || hasFailed ? [{ color: failedColor, text: qsTr("失败") }] : [])
          .concat([{ color: pendingColor, text: qsTr("未下载") }])
          .concat(partial ? [{ color: doneColor, part: true, text: partialText }] : [])
    spacing: Theme.space3

    Repeater {
        model: root.items
        delegate: Row {
            id: entry
            required property var modelData
            spacing: Theme.space1
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 8; height: 8; radius: 2
                color: entry.modelData.part ? root.pendingColor : entry.modelData.color
                Rectangle {
                    anchors.fill: parent
                    visible: entry.modelData.part === true
                    radius: 2
                    color: entry.modelData.color
                    opacity: 0.5
                }
            }
            Text {
                text: entry.modelData.text
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontSmall
            }
        }
    }
}
