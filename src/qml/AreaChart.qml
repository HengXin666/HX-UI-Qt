// AreaChart: one or more smooth series over the same window, with a y axis of nice ticks, an x axis, hover
// values (crosshair, a dot per series, a tooltip card) and a legend with each series' latest value.
// Each series is a Sparkline (C++, repaints only when its values or the scale change). Restrained by default: thin
// 1.5 px lines, a faint fill under the first series only, hairline grid; a series without a colour takes
// Theme.chart1, the second one Theme.textSecondary (one hue plus ink).
//   AreaChart {
//       series: [{ name: "上传", values: up, color: Theme.chart1 }, { name: "下载", values: down, color: Theme.chart2 }]
//       capacity: 60; maxValue: 0; label: v => HxUtil.formatBytes(v) + "/s"; yTickBase: 1024
//   }
// stacked: each series is drawn on top of the ones before it (series[0] at the bottom), so the top edge is the
// total; values of different lengths are aligned at their newest sample.
// x positions are slots 0 .. count-1, oldest first, newest at the right edge; xLabel(index, count) names one,
// by default as time ago (sampleSeconds per slot) or, with timestamps (ms, one per sample), as hh:mm:ss.
// hoverIndex is the hovered slot (-1 none); set it to pin the tooltip. When focused, Left / Right move it.
// Gaps: a value that is NaN, null or undefined was not recorded. The line and area break there, the tooltip
// shows "—" for it, and the legend shows the latest recorded value (stacked: a gap in any band is a gap above it).
// effects (ChartEffects): the crosshair (hairline, dot gliding along the nearest line, value pill; it also shows the
// keyboard's slot), sweep, hover glow, a particle morph when the data is swapped (a live series ticking never morphs).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var series: []
    property int capacity: 0
    property real maxValue: 0
    property int gridLines: 3
    property bool legend: true
    property var label: v => Math.round(v).toString()
    property int chartHeight: 120
    property bool stacked: false
    // stacked: what lies under the chart (a Card by default); each band is laid on it so bands do not mix
    property color stackBase: Theme.card
    property bool axes: true
    property bool hoverEnabled: true
    // y ticks; empty = nice ticks from the data (yTickBase 1024 keeps byte steps nice in KB / MB)
    property var yTicks: []
    property real yTickBase: 10
    property var timestamps: []
    property real sampleSeconds: 1
    property var xLabel: (index, count) => {
        const age = count - 1 - index;
        if (root.timestamps.length) {
            const i = root.timestamps.length - 1 - age;
            return i >= 0 ? Qt.formatTime(new Date(root.timestamps[i]), "hh:mm:ss") : "";
        }
        const s = Math.round(age * root.sampleSeconds);
        return s === 0 ? "现在" : s < 120 ? s + "s" : s < 7200 ? Math.round(s / 60) + "m" : Math.round(s / 3600) + "h";
    }
    property int hoverIndex: -1
    property alias effects: fx
    spacing: Theme.space2
    activeFocusOnTab: hoverEnabled
    z: hoverIndex >= 0 ? 1 : 0

    readonly property int longest: series.reduce((m, s) => Math.max(m, (s.values || []).length), 0)
    readonly property int slots: Math.max(capacity, longest, 2)
    // the values each Sparkline draws: as given, or running sums when stacked
    readonly property var drawn: {
        const real = v => typeof v === "number" && isFinite(v);
        if (!stacked) return series.map(s => (s.values || []).map(v => real(v) ? v : NaN));
        const out = [];
        let acc = [];
        for (const s of series) {
            const v = s.values || [];
            const n = Math.max(v.length, acc.length);
            const sum = [];
            for (let i = 0; i < n; ++i) {
                const ia = i - (n - acc.length), ib = i - (n - v.length);
                const a = ia < 0 ? 0 : acc[ia], b = ib < 0 ? 0 : v[ib];
                sum.push(real(a) && real(b) ? a + b : NaN);
            }
            out.push(sum);
            acc = sum;
        }
        return out;
    }
    readonly property real dataTop: {
        let m = maxValue;
        for (const d of drawn)
            for (const v of d)
                if (isFinite(v))
                    m = Math.max(m, v);
        return m;
    }
    readonly property var ticks: yTicks.length ? yTicks : HxUtil.niceTicks(dataTop * 1.04, 5, yTickBase)
    readonly property real scaleTop: axes ? ticks[ticks.length - 1] : dataTop * 1.12 || 1
    // the scale the plot draws at: glides to scaleTop so a new peak does not jump the lines
    property real shownTop: scaleTop
    Behavior on shownTop { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }

    readonly property int hoverAge: hoverIndex < 0 ? -1 : slots - 1 - hoverIndex
    readonly property bool hovering: hoverAge >= 0 && hoverAge < longest
    // the value `age` slots before the newest; undefined outside the series or in a gap
    function at(values, age) {
        const i = (values || []).length - 1 - age;
        const v = i >= 0 ? values[i] : undefined;
        return typeof v === "number" && isFinite(v) ? v : undefined;
    }
    function colorOf(i) {
        const s = series[i];
        return s && s.color !== undefined ? s.color : i === 0 ? Theme.chart1 : i === 1 ? Theme.textSecondary : Theme.chartPalette[i % 5];
    }
    function latest(values) {
        for (let i = (values || []).length - 1; i >= 0; --i)
            if (typeof values[i] === "number" && isFinite(values[i]))
                return values[i];
        return undefined;
    }
    function step(d) {
        const first = slots - longest;
        hoverIndex = Math.max(first, Math.min(slots - 1, hoverIndex < 0 ? slots - 1 : hoverIndex + d));
    }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onEscapePressed: hoverIndex = -1
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hoverIndex = -1

    RowLayout {
        visible: root.legend && root.series.length > 0
        spacing: Theme.space4
        Repeater {
            model: root.series
            delegate: RowLayout {
                required property var modelData
                required property int index
                spacing: 6
                Rectangle { implicitWidth: 10; implicitHeight: 2; radius: 1; color: root.colorOf(index) }
                Text { text: modelData.name || ""; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
                Text {
                    readonly property var last: root.latest(modelData.values)
                    visible: last !== undefined
                    text: last !== undefined ? root.label(last) : ""
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontSmall
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
    Item {
        id: chart
        Layout.fillWidth: true
        Layout.preferredHeight: root.chartHeight + (root.axes ? fm.height + Theme.space1 : 0)
        FontMetrics { id: fm; font.pixelSize: Theme.fontCaption; font.features: { "tnum": 1 } }
        readonly property real gutter: root.axes
            ? Math.ceil(root.ticks.reduce((m, t) => Math.max(m, fm.advanceWidth(root.label(t))), 0)) + Theme.space2 : 0

        FocusRing { shown: root.activeFocus; radius: Theme.radiusSm }

        // y labels, right-aligned in the gutter, centred on their grid line
        Repeater {
            model: root.axes ? root.ticks : []
            delegate: Text {
                required property real modelData
                width: chart.gutter - Theme.space2
                y: plot.y + plot.yOf(modelData) - height / 2
                visible: modelData <= root.shownTop * 1.0001
                horizontalAlignment: Text.AlignRight
                text: root.label(modelData)
                color: Theme.textFaint
                font: fm.font
            }
        }
        // x labels under the plot, kept inside it at the edges
        Repeater {
            model: root.axes ? HxUtil.niceTicks(root.slots - 1, 5, 10).filter(a => a <= root.slots - 1) : []
            delegate: Text {
                required property real modelData
                x: plot.x + Math.max(0, Math.min(plot.width - width, plot.xOfAge(modelData) - width / 2))
                y: plot.y + plot.height + Theme.space1
                text: root.xLabel(root.slots - 1 - modelData, root.slots)
                color: Theme.textFaint
                font: fm.font
            }
        }

        Item {
            id: plot
            x: chart.gutter
            y: root.axes ? Math.ceil(fm.height / 2) : 0
            width: chart.width - x
            height: root.chartHeight - y
            readonly property real dx: width / (root.slots - 1)
            function xOfAge(a) { return width - dx * a; }
            function yOf(v) { return height * (1 - v / root.shownTop); }

            Repeater {
                model: root.axes ? root.ticks : root.gridLines
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: plot.width
                    height: Theme.hairline
                    y: root.axes ? Theme.snap(plot.yOf(modelData)) : Theme.snap(plot.height * index / root.gridLines)
                    visible: !root.axes || modelData <= root.shownTop * 1.0001
                    color: root.axes && modelData === 0 ? Theme.border : Theme.divider
                }
            }
            Text {
                visible: !root.axes
                text: root.label(root.scaleTop)
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption - 1
                anchors.right: parent.right
                y: 3
            }
            Item { id: lines; anchors.fill: parent; Repeater {
                model: root.series
                delegate: Sparkline {
                    required property var modelData
                    required property int index
                    // the line's inner padding sits outside the plot, so values map onto the axis exactly
                    anchors.fill: parent
                    anchors.topMargin: -(lineWidth + 1)
                    anchors.bottomMargin: -(lineWidth + 1)
                    // stacked: the total (last series) is painted first, each lower layer over it
                    z: root.stacked ? root.series.length - index : 0
                    values: root.drawn[index] || []
                    color: root.colorOf(index)
                    lineWidth: 1.5
                    capacity: root.slots
                    exactScale: true
                    maxValue: root.shownTop
                    fillOpacity: root.stacked ? 0.28 : index === 0 ? 0.12 : 0
                    fillBase: root.stacked ? root.stackBase : "transparent"
                    showLastPoint: !root.hovering
                }
            } }
            ChartEffects {
                id: fx
                z: 10
                anchors.fill: parent
                source: lines
                dataKey: root.series
                valueText: root.label
                // the keyboard's slot (no pointer): the crosshair sits on the first series there
                pin: root.hovering && !mouse.containsMouse ? Qt.point(plot.xOfAge(root.hoverAge), plot.yOf(root.at(root.drawn[0], root.hoverAge) || 0)) : Qt.point(-1, -1)
                marks: root.drawn.reduce((out, v, i) => out.concat(v.map((x, k) => ({ x: plot.xOfAge(v.length - 1 - k), y: plot.yOf(x), v: x,
                    color: root.colorOf(i), s: i })).filter(m => isFinite(m.v)).reduce((o, m) => root.stacked || i === 0 ? o.concat([m, { x: m.x, y: m.y,
                    w: 0, h: plot.height - m.y, s: i, skip: true, color: Qt.alpha(m.color, 0.3) }]) : o.concat([m]), [])), [])
            }
            ChartTooltip {
                id: tip
                z: 12
                readonly property real cx: plot.xOfAge(Math.max(0, root.hoverAge))
                x: cx + Theme.space3 + width <= plot.width ? cx + Theme.space3 : Math.max(-chart.gutter, cx - Theme.space3 - width)
                y: Math.max(0, Math.min(plot.height - height, (plot.height - height) / 2))
                opacity: root.hovering ? 1 : 0
                visible: opacity > 0
                Behavior on x { enabled: tip.opacity > 0; NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                title: root.hovering ? root.xLabel(root.hoverIndex, root.slots) : ""
                rows: root.hovering ? root.series.map(s => {
                    const v = root.at(s.values, root.hoverAge);
                    return { name: s.name, color: root.colorOf(root.series.indexOf(s)), value: v === undefined ? "—" : root.label(v) };
                }) : []
                total: root.hovering && root.stacked ? root.label(root.at(root.drawn[root.drawn.length - 1], root.hoverAge) || 0) : ""
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                enabled: root.hoverEnabled
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onPositionChanged: m => {
                    const age = Math.round((plot.width - m.x) / plot.dx);
                    root.hoverIndex = Math.max(root.slots - root.longest, Math.min(root.slots - 1, root.slots - 1 - age));
                }
                onExited: if (!root.activeFocus) root.hoverIndex = -1
            }
        }
    }
}
