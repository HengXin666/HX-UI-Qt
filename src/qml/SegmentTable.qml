// SegmentTable: one row per download segment (connection): # / 起始 / 已下载 / 长度 / 速度 / 状态.
//   SegmentTable { segments: task.segments; highlight: map.hoverIndex }   // [{ begin, end, done, state, speed }]
//   SegmentMap { id: map; segments: task.segments; total: task.size; highlight: table.hoverRow }
// begin / end are byte offsets (end < 0: unknown length), done the bytes written from begin (clamped to the
// length), speed bytes/s. 已下载 is the segment's own bytes and share; 状态 is coloured text (not a pill, so it
// does not read as a button) from `stateNames`, in SegmentMap's state colours. `highlight` lights a row (from the
// map's hoverIndex); `hoverRow` (read-only) is the row under the pointer, -1 for none, for the map's highlight.
// Every row is laid out (no inner scroll): put it in a Flickable or Page to scroll a long table with the view.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var segments: []
    property int highlight: -1
    readonly property int hoverRow: priv.hoverRow
    property var label: v => HxUtil.formatBytes(v)
    property var speedLabel: v => HxUtil.formatSpeed(v)
    property var stateNames: ({ pending: qsTr("等待"), active: qsTr("下载中"), slow: qsTr("较慢"),
                                done: qsTr("已完成"), failed: qsTr("失败") })
    // the fixed column widths: #, 已下载, 长度, 速度, 状态 (起始 takes the rest)
    property int indexWidth: 32
    property int doneWidth: 150
    property int lengthWidth: 80
    property int speedWidth: 88
    property int stateWidth: 56
    property int rowHeight: 28
    spacing: 0

    function stateColor(s) {
        return s === "active" ? Theme.success : s === "slow" ? Theme.warning : s === "failed" ? Theme.destructive
             : s === "done" ? Theme.mutedForeground : Theme.textFaint;
    }
    function segLength(s) { return s.end > s.begin ? s.end - s.begin : (s.end < 0 ? -1 : 0); }
    function segDone(s) {
        const len = segLength(s), d = Math.max(0, s.done || 0);
        return len >= 0 ? Math.min(len, d) : d;
    }

    QtObject { id: priv; property int hoverRow: -1 }
    onSegmentsChanged: if (priv.hoverRow >= (segments ? segments.length : 0)) priv.hoverRow = -1

    component Cell: Text {
        property bool head: false
        color: head ? Theme.textFaint : Theme.foreground
        font.pixelSize: Theme.fontCaption
        font.weight: head ? Font.DemiBold : Font.Normal
        font.features: { "tnum": 1 }
        elide: Text.ElideRight
    }

    RowLayout {
        objectName: "header"
        Layout.fillWidth: true
        Layout.preferredHeight: root.rowHeight - 2
        spacing: Theme.space3
        Cell { head: true; Layout.preferredWidth: root.indexWidth; text: "#"; leftPadding: Theme.space2 }
        Cell { head: true; Layout.fillWidth: true; Layout.minimumWidth: 70; text: qsTr("起始") }
        Cell { head: true; Layout.preferredWidth: root.doneWidth; text: qsTr("已下载"); horizontalAlignment: Text.AlignRight }
        Cell { head: true; Layout.preferredWidth: root.lengthWidth; text: qsTr("长度"); horizontalAlignment: Text.AlignRight }
        Cell { head: true; Layout.preferredWidth: root.speedWidth; text: qsTr("速度"); horizontalAlignment: Text.AlignRight }
        Cell { head: true; Layout.preferredWidth: root.stateWidth; text: qsTr("状态"); rightPadding: Theme.space2 }
    }
    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.border }

    Repeater {
        model: root.segments
        delegate: Item {
            id: segRow
            required property var modelData
            required property int index
            readonly property real len: root.segLength(modelData)
            readonly property real got: root.segDone(modelData)
            readonly property real speed: modelData.speed || 0
            readonly property bool lit: root.highlight === index || hover.hovered
            objectName: "segmentRow" + index
            Layout.fillWidth: true
            Layout.preferredHeight: root.rowHeight
            Accessible.role: Accessible.Row
            Accessible.name: (index + 1) + " " + stateCell.text + " " + doneCell.text

            HoverHandler {
                id: hover
                onHoveredChanged: {
                    if (hovered) priv.hoverRow = segRow.index;
                    else if (priv.hoverRow === segRow.index) priv.hoverRow = -1;
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusSm
                color: Theme.hover
                border.width: root.highlight === segRow.index ? 1 : 0
                border.color: Theme.borderStrong
                opacity: segRow.lit ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            }
            RowLayout {
                anchors.fill: parent
                spacing: Theme.space3
                Cell { Layout.preferredWidth: root.indexWidth; leftPadding: Theme.space2; text: String(segRow.index + 1)
                       color: Theme.textFaint; font.family: Theme.fontMono }
                Cell { Layout.fillWidth: true; Layout.minimumWidth: 70; color: Theme.mutedForeground
                       text: root.label(Math.max(0, segRow.modelData.begin)) }
                Cell { id: doneCell; Layout.preferredWidth: root.doneWidth; horizontalAlignment: Text.AlignRight
                       text: root.label(segRow.got) + (segRow.len > 0 ? "  " + Math.floor(Math.min(1, segRow.got / segRow.len) * 100) + "%" : "") }
                Cell { Layout.preferredWidth: root.lengthWidth; horizontalAlignment: Text.AlignRight; color: Theme.mutedForeground
                       text: segRow.len >= 0 ? root.label(segRow.len) : qsTr("未知") }
                Cell { Layout.preferredWidth: root.speedWidth; horizontalAlignment: Text.AlignRight
                       text: segRow.speed > 0 ? root.speedLabel(segRow.speed) : "—"
                       color: segRow.speed > 0 ? Theme.foreground : Theme.textFaint }
                Cell { id: stateCell; objectName: "stateCell"; Layout.preferredWidth: root.stateWidth; rightPadding: Theme.space2
                       text: root.stateNames[segRow.modelData.state] || String(segRow.modelData.state || "")
                       color: root.stateColor(segRow.modelData.state) }
            }
        }
    }
}
