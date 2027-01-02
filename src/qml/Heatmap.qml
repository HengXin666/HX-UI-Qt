// Heatmap: values as cells shaded from faint to the accent, as a matrix (rows × columns with labels) or a
// calendar-style contribution grid (one column per week, Monday at the top, the newest day at the bottom right).
// Hover or arrow keys (when focused) show a cell's value; a small scale legend sits underneath.
//   Heatmap { mode: "matrix"; rows: ["周一", ...]; columns: ["0时", ...]; values: [[3, 0, 5, ...], ...]; unit: "" }
//   Heatmap { mode: "calendar"; days: counts; endDate: new Date(); unit: "" }   // days: oldest first, one per day
// NaN / null cells are empty (drawn as the faint track). maxValue 0 = the data max. cellAt(x, y) → { row, col }.
// effects (ChartEffects): a dot + value pill snapping to the nearest cell, sweep, hover glow, particle morph.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string mode: "matrix"
    property var rows: []
    property var columns: []
    property var values: []
    property var days: []
    property date endDate: new Date()
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property color color: Theme.chart1
    property real maxValue: 0
    property int cell: mode === "calendar" ? 11 : 0
    property int gap: mode === "calendar" ? 3 : 2
    property int chartHeight: 180
    property var hovered: ({ row: -1, col: -1 })
    property alias effects: fx
    spacing: Theme.space2
    activeFocusOnTab: true
    z: hovered.row >= 0 ? 1 : 0

    readonly property bool cal: mode === "calendar"
    // calendar: how many blank cells precede the first day so the last day lands on its weekday row (Mon = 0)
    readonly property int endRow: (endDate.getDay() + 6) % 7
    readonly property int lead: cal ? (7 - ((days.length - 1 - endRow) % 7 + 7) % 7) % 7 : 0
    readonly property int nRows: cal ? 7 : rows.length
    readonly property int nCols: cal ? Math.ceil((days.length + lead) / 7) : columns.length
    function at(r, c) {
        let v;
        if (cal) { const i = c * 7 + r - lead; v = i >= 0 && i < days.length ? days[i] : undefined; }
        else v = (values[r] || [])[c];
        return typeof v === "number" && isFinite(v) ? v : NaN;
    }
    function dateOf(r, c) {
        const d = new Date(endDate);
        d.setDate(d.getDate() - (days.length - 1 - (c * 7 + r - lead)));
        return d;
    }
    function inRange(r, c) { if (!cal) return true; const i = c * 7 + r - lead; return i >= 0 && i < days.length; }
    readonly property real peak: {
        if (maxValue > 0) return maxValue;
        let m = 0;
        for (let r = 0; r < nRows; ++r) for (let c = 0; c < nCols; ++c) { const v = at(r, c); if (isFinite(v)) m = Math.max(m, v); }
        return m || 1;
    }
    // five steps like a contribution graph: empty track, then four strengths of the colour
    function shade(v) {
        if (!isFinite(v) || v <= 0) return Theme.divider;
        const t = Math.min(1, v / peak);
        return Qt.rgba(color.r, color.g, color.b, 0.25 + 0.75 * Math.ceil(t * 4) / 4);
    }
    readonly property real cellSize: cell > 0 ? cell
        : Math.max(6, Math.min((grid.width - gap * (nCols - 1)) / Math.max(1, nCols), (chartHeight - gap * (nRows - 1)) / Math.max(1, nRows)))
    function cellAt(x, y) {
        const s = cellSize + gap, c = Math.floor(x / s), r = Math.floor(y / s);
        if (x < 0 || y < 0 || c >= nCols || r >= nRows || x - c * s > cellSize || y - r * s > cellSize || !inRange(r, c)) return { row: -1, col: -1 };
        return { row: r, col: c };
    }
    function move(dr, dc) {
        let r = hovered.row < 0 ? 0 : hovered.row + dr, c = hovered.col < 0 ? 0 : hovered.col + dc;
        r = Math.max(0, Math.min(nRows - 1, r)); c = Math.max(0, Math.min(nCols - 1, c));
        if (inRange(r, c)) hovered = { row: r, col: c };
    }
    Keys.onLeftPressed: move(0, -1)
    Keys.onRightPressed: move(0, 1)
    Keys.onUpPressed: move(-1, 0)
    Keys.onDownPressed: move(1, 0)
    Keys.onEscapePressed: hovered = { row: -1, col: -1 }
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hovered = { row: -1, col: -1 }

    FontMetrics { id: fm; font.pixelSize: Theme.fontCaption }
    readonly property var rowNames: cal ? ["一", "", "三", "", "五", "", ""] : rows
    readonly property real gutter: Math.ceil(rowNames.reduce((m, n) => Math.max(m, fm.advanceWidth(String(n))), 0)) + Theme.space2

    Item {
        Layout.fillWidth: true
        implicitHeight: (root.cellSize + root.gap) * root.nRows - root.gap + (root.cal ? 0 : fm.height + Theme.space1)
        FocusRing { shown: root.activeFocus; radius: Theme.radiusSm }
        Repeater {
            model: root.rowNames
            delegate: Text {
                required property var modelData
                required property int index
                width: root.gutter - Theme.space2
                horizontalAlignment: Text.AlignRight
                y: index * (root.cellSize + root.gap) + (root.cellSize - height) / 2
                text: String(modelData)
                color: Theme.textFaint
                font: fm.font
            }
        }
        Item {
            id: grid
            x: root.gutter
            width: parent.width - x
            height: (root.cellSize + root.gap) * root.nRows
            Item { id: cells; anchors.fill: parent; Repeater {
                model: root.nRows * root.nCols
                delegate: Rectangle {
                    required property int index
                    readonly property int r: index % Math.max(1, root.nRows)
                    readonly property int c: Math.floor(index / Math.max(1, root.nRows))
                    readonly property bool on: root.hovered.row === r && root.hovered.col === c
                    visible: root.inRange(r, c)
                    x: c * (root.cellSize + root.gap)
                    y: r * (root.cellSize + root.gap)
                    width: root.cellSize
                    height: root.cellSize
                    radius: Math.min(Theme.radiusSm, root.cellSize / 4)
                    color: root.shade(root.at(r, c))
                    border.width: on ? 1.5 : 0
                    border.color: Theme.textPrimary
                }
            } }
            ChartEffects { // each cell a mark; the crosshair snaps to the nearest cell's centre
                id: fx
                anchors.fill: parent
                source: cells
                dataKey: root.cal ? root.days : root.values
                snap: "nearest"
                lines: false
                valueText: root.label
                marks: {
                    const out = [], s = root.cellSize + root.gap;
                    for (let c = 0; c < root.nCols; ++c) for (let r = 0; r < root.nRows; ++r) {
                        if (!root.inRange(r, c)) continue;
                        const v = root.at(r, c);
                        out.push({ x: c * s, y: r * s, w: root.cellSize, h: root.cellSize, ay: r * s + root.cellSize / 2, v: v, color: root.shade(v) });
                    }
                    return out;
                }
            }
            Repeater {
                model: root.cal ? [] : root.columns
                delegate: Text {
                    required property var modelData
                    required property int index
                    x: index * (root.cellSize + root.gap) + (root.cellSize - width) / 2
                    y: root.nRows * (root.cellSize + root.gap) - root.gap + Theme.space1
                    visible: root.cellSize >= width || index % Math.ceil(width / root.cellSize + 0.5) === 0
                    text: String(modelData)
                    color: Theme.textFaint
                    font: fm.font
                }
            }
            ChartTooltip {
                readonly property real cx: (root.hovered.col + 1) * (root.cellSize + root.gap)
                z: 5
                visible: root.hovered.row >= 0
                x: cx + width <= grid.width ? cx : Math.max(-root.gutter, cx - root.cellSize - root.gap * 2 - width)
                y: Math.max(0, Math.min(grid.height - height, root.hovered.row * (root.cellSize + root.gap) - height / 2))
                title: !visible ? "" : root.cal ? Qt.formatDate(root.dateOf(root.hovered.row, root.hovered.col), "yyyy年M月d日 dddd")
                                                : root.rows[root.hovered.row] + " · " + root.columns[root.hovered.col]
                rows: visible ? [{ name: "数值", color: root.shade(root.at(root.hovered.row, root.hovered.col)),
                                   value: isFinite(root.at(root.hovered.row, root.hovered.col)) ? root.label(root.at(root.hovered.row, root.hovered.col)) : "—" }] : []
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onPositionChanged: m => root.hovered = root.cellAt(m.x, m.y)
                onExited: if (!root.activeFocus) root.hovered = { row: -1, col: -1 }
            }
        }
    }
    Row {
        Layout.alignment: Qt.AlignRight
        spacing: 3
        Text { text: "少"; color: Theme.textFaint; font: fm.font; anchors.verticalCenter: parent.verticalCenter }
        Repeater {
            model: [0, 0.25, 0.5, 0.75, 1]
            delegate: Rectangle {
                required property real modelData
                width: 10; height: 10; radius: 2
                color: root.shade(modelData * root.peak)
            }
        }
        Text { text: "多"; color: Theme.textFaint; font: fm.font; anchors.verticalCenter: parent.verticalCenter }
    }
}
