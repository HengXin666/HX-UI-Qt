// SegmentMap: the cells of a download: one bar of its segments (rows 1) or a grid of a torrent's pieces (rows > 1).
//   SegmentMap { segments: task.segments; total: task.size }   // [{ begin, end, done, state }], bytes
//   SegmentMap { levels: torrent.pieces; rows: 6; cellSize: 9; legend: true }   // QByteArray or [0..255] per piece
// segments: byte ranges over `total`, done = bytes written from begin, state active | slow | failed | done | pending;
// the cell at an active / slow segment's write position shows that state. levels: 255 have, 0 missing, between
// partial (tinted); more pieces than cells are averaged into a cell. The cells are painted in C++ (SegmentCells):
// one repaint per change, nothing per frame, so thousands of pieces are cheap. Bar: cells of about `cellSize` wide
// stretched to the width, `thickness` tall, seamless (gap 0; set a gap for separate cells); grid: `rows` rows of
// `cellSize` squares (stretched to the width).
// Hover names the cell under the pointer (its range via `label`, default bytes; pieces for levels). The colours
// default to Theme (done brand, active success, slow warning, failed destructive, pending border).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var levels
    property var segments
    property real total: 0
    property int rows: 1
    property real cellSize: rows > 1 ? 9 : 6
    property real gap: rows > 1 ? 2 : 0
    property int thickness: 8
    property bool legend: false
    property bool hoverEnabled: true
    property var label: v => HxUtil.formatBytes(v)
    property color pendingColor: Theme.border
    property color doneColor: Theme.brand
    property color activeColor: Theme.success
    property color slowColor: Theme.warning
    property color failedColor: Theme.destructive
    readonly property real progress: cells.progress
    readonly property int cellCount: cells.cellCount
    readonly property int columns: cells.columns
    readonly property bool byPieces: levels !== undefined && levels !== null
    // the cell under the pointer: { index, state, level, begin, end }, index -1 for none
    readonly property var hoverCell: hover.hovered ? cells.cellAt(hover.point.position.x, hover.point.position.y) : ({ index: -1 })
    spacing: Theme.space2

    readonly property var stateNames: ({ done: "已完成", active: "下载中", slow: "较慢", failed: "失败", pending: "未下载" })
    function stateColor(s) {
        return s === "done" ? doneColor : s === "active" ? activeColor : s === "slow" ? slowColor
             : s === "failed" ? failedColor : pendingColor;
    }

    onLevelsChanged: if (byPieces) cells.levels = levels
    onSegmentsChanged: if (segments) cells.segments = segments
    Component.onCompleted: { if (byPieces) cells.levels = levels; else if (segments) cells.segments = segments; }

    Accessible.role: Accessible.Indicator
    Accessible.name: Math.round(progress * 100) + "%"

    SegmentCells {
        id: cells
        Layout.fillWidth: true
        implicitWidth: 240
        implicitHeight: root.rows > 1 ? root.rows * root.cellSize + (root.rows - 1) * root.gap : root.thickness
        total: root.total
        rows: root.rows
        cellSize: root.cellSize
        gap: root.gap
        cellRadius: root.rows > 1 ? 2 : 1.5
        pendingColor: root.pendingColor
        doneColor: root.doneColor
        activeColor: root.activeColor
        slowColor: root.slowColor
        failedColor: root.failedColor

        HoverHandler { id: hover; enabled: root.hoverEnabled }
        // the hovered cell's outline; follows the pointer, so it is shown only while hovering
        Rectangle {
            readonly property int cols: Math.max(1, cells.columns)
            readonly property real cw: (cells.width - cells.gap * (cols - 1)) / cols
            readonly property real ch: (cells.height - cells.gap * (root.rows - 1)) / root.rows
            visible: root.hoverCell.index >= 0 && root.rows > 1
            x: (root.hoverCell.index % cols) * (cw + cells.gap) - 1
            y: Math.floor(root.hoverCell.index / cols) * (ch + cells.gap) - 1
            width: cw + 2
            height: ch + 2
            radius: 3
            color: "transparent"
            border.width: 1
            border.color: Theme.foreground
        }
        Tooltip {
            shown: root.hoverCell.index >= 0
            readonly property var c: root.hoverCell
            text: c.index < 0 ? "" : root.byPieces
                ? "分块 " + (c.begin + 1) + (c.end - c.begin > 1 ? "–" + c.end : "") + " · " + Math.round(c.level * 100) + "%"
                : root.label(c.begin) + " – " + root.label(c.end) + " · " + root.stateNames[c.state] + " " + Math.round(c.level * 100) + "%"
        }
    }

    Flow {
        Layout.fillWidth: true
        visible: root.legend
        spacing: Theme.space3
        Repeater {
            model: root.legend ? (root.byPieces ? ["done", "pending"] : ["done", "active", "slow", "failed", "pending"]) : []
            delegate: Row {
                required property string modelData
                spacing: Theme.space1
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 8; radius: 2
                    color: root.stateColor(modelData)
                }
                Text {
                    text: root.byPieces && modelData === "done" ? "已有" : root.stateNames[modelData]
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontSmall
                }
            }
        }
    }
}
