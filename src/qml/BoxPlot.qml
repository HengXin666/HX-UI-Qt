// BoxPlot: the spread of several groups side by side: a box from the first to the third quartile with the median
// line, whiskers to the furthest values inside 1.5·IQR (Tukey) and the values beyond as outlier dots
// (HxStats.boxStats). Hover or Left / Right (when focused) show a group's five numbers. Boxes grow once when shown.
//   BoxPlot { groups: [{ name: "香港", values: pingsHk }, { name: "东京", values: pingsTyo }]; unit: "ms" }
// NaN values are skipped; a group with none shows nothing. hoverIndex is the group; indexAt(x) maps x to one.
// effects (ChartEffects): crosshair on the nearest median, sweep, hover glow, particle morph when the groups change.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var groups: []
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property color color: Theme.chart1
    property int chartHeight: 180
    property int hoverIndex: -1
    property alias effects: fx
    spacing: Theme.space2
    activeFocusOnTab: true
    z: hoverIndex >= 0 ? 1 : 0

    readonly property var stats: groups.map(g => HxStats.boxStats((g.values || []).map(v => typeof v === "number" ? v : NaN)))
    readonly property var domain: {
        const all = [];
        for (const s of stats) if (s.min !== undefined) all.push(s.min, s.max);
        return all.length ? HxChartScale.niceDomain(Math.min(...all), Math.max(...all), 4) : [0, 1];
    }
    function indexAt(x) {
        if (!groups.length || x < 0 || x >= frame.plot.width) return -1;
        return Math.floor(x / (frame.plot.width / groups.length));
    }
    readonly property bool hovering: hoverIndex >= 0 && hoverIndex < groups.length && stats[hoverIndex].q1 !== undefined
    function step(d) { hoverIndex = Math.max(0, Math.min(groups.length - 1, hoverIndex < 0 ? 0 : hoverIndex + d)); }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onEscapePressed: hoverIndex = -1
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hoverIndex = -1

    ChartFrame {
        id: frame
        Layout.fillWidth: true
        Layout.preferredHeight: root.chartHeight
        min: root.domain[0]
        max: root.domain[1]
        ticks: HxChartScale.linearTicks(root.domain[0], root.domain[1], 4)
        label: root.label
        categories: root.groups.map(g => g.name || "")

        FocusRing { parent: frame; shown: root.activeFocus; radius: Theme.radiusSm }

        Item { id: boxes; anchors.fill: parent; Repeater {
            model: root.groups.length
            delegate: Item {
                id: g
                required property int index
                readonly property var s: root.stats[index] || ({})
                readonly property bool ok: s.q1 !== undefined
                readonly property var b: frame.band(index)
                readonly property real bw: Math.min(44, b.size * 0.5)
                readonly property real cx: b.start + b.size / 2
                readonly property real mid: ok ? frame.pos(s.median) : 0
                // grow from the median outward
                function yOf(v) { return mid + (frame.pos(v) - mid) * frame.progress; }
                anchors.fill: parent
                visible: ok
                opacity: !root.hovering || root.hoverIndex === index ? 1 : 0.5
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                Rectangle { x: Theme.snap(g.cx); y: g.ok ? g.yOf(g.s.hi) : 0; width: 1; height: g.ok ? g.yOf(g.s.q3) - y : 0; color: Theme.textSecondary }
                Rectangle { x: Theme.snap(g.cx); y: g.ok ? g.yOf(g.s.q1) : 0; width: 1; height: g.ok ? g.yOf(g.s.lo) - y : 0; color: Theme.textSecondary }
                Rectangle { x: g.cx - g.bw / 4; y: g.ok ? Theme.snap(g.yOf(g.s.hi)) : 0; width: g.bw / 2; height: 1; color: Theme.textSecondary }
                Rectangle { x: g.cx - g.bw / 4; y: g.ok ? Theme.snap(g.yOf(g.s.lo)) : 0; width: g.bw / 2; height: 1; color: Theme.textSecondary }
                Rectangle {
                    x: g.cx - g.bw / 2
                    y: g.ok ? g.yOf(g.s.q3) : 0
                    width: g.bw
                    height: g.ok ? Math.max(1, g.yOf(g.s.q1) - y) : 0
                    radius: Theme.radiusSm
                    color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.22)
                    border.width: 1
                    border.color: root.color
                }
                Rectangle { x: g.cx - g.bw / 2; y: Theme.snap(g.mid) - 1; width: g.bw; height: 2; color: root.color }
                Repeater {
                    model: g.ok ? g.s.outliers : []
                    delegate: Rectangle {
                        required property real modelData
                        width: 5; height: 5; radius: 2.5
                        x: g.cx - 2.5
                        y: g.yOf(modelData) - 2.5
                        color: "transparent"
                        border.width: 1
                        border.color: root.color
                        opacity: frame.progress
                    }
                }
            }
        } }
        ChartEffects { // the box (Q1..Q3) and the whiskers as marks; the crosshair snaps to the median
            id: fx
            anchors.fill: parent
            source: boxes
            dataKey: root.groups
            snap: "x"
            valueText: root.label
            marks: root.stats.reduce((out, s, i) => {
                if (s.q1 === undefined) return out;
                const b = frame.band(i), bw = Math.min(44, b.size * 0.5), cx = b.start + b.size / 2;
                return out.concat([{ x: cx - bw / 2, y: frame.pos(s.q3), w: bw, h: Math.max(1, frame.pos(s.q1) - frame.pos(s.q3)), ay: frame.pos(s.median), v: s.median, color: root.color },
                                   { x: cx, y: frame.pos(s.hi), w: 0, h: frame.pos(s.q3) - frame.pos(s.hi), v: s.hi, color: root.color, skip: true },
                                   { x: cx, y: frame.pos(s.q1), w: 0, h: frame.pos(s.lo) - frame.pos(s.q1), v: s.lo, color: root.color, skip: true }]);
            }, [])
        }
        ChartTooltip {
            readonly property var b: frame.band(Math.max(0, root.hoverIndex))
            readonly property real cx: b.start + b.size / 2 + Math.min(44, b.size * 0.5) / 2 + Theme.space2
            readonly property var s: root.hovering ? root.stats[root.hoverIndex] : ({})
            z: 5
            visible: root.hovering
            x: cx + width <= parent.width ? cx : Math.max(-frame.gutter, b.start + b.size / 2 - Math.min(44, b.size * 0.5) / 2 - Theme.space2 - width)
            y: Math.max(0, (parent.height - height) / 2)
            title: root.hovering ? String(root.groups[root.hoverIndex].name || "") : ""
            rows: root.hovering ? [
                { name: "最大", color: "transparent", value: root.label(s.max) },
                { name: "Q3", color: "transparent", value: root.label(s.q3) },
                { name: "中位数", color: root.color, value: root.label(s.median) },
                { name: "Q1", color: "transparent", value: root.label(s.q1) },
                { name: "最小", color: "transparent", value: root.label(s.min) },
                { name: "离群", color: "transparent", value: String(s.outliers.length) }] : []
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: m => root.hoverIndex = root.indexAt(m.x)
            onExited: if (!root.activeFocus) root.hoverIndex = -1
        }
    }
}
