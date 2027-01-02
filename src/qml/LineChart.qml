// LineChart: several series over shared x slots, with a nice y axis, hairline grid, legend, crosshair + tooltip on
// hover and keyboard (Left / Right / Home / End / Esc when focused). Each series is a Sparkline (C++, repaints
// only on change). Grows from the baseline once when shown.
//   LineChart {
//       series: [{ name: "CPU", values: cpu }, { name: "GPU", values: gpu, color: Theme.chart3 }]
//       labels: ["周一", "周二", ...]          // x label per slot (optional); or timestamps: [ms, ...]
//       curve: "smooth"                        // smooth | linear | step
//       area: true; unit: "%"                  // unit → HxChartScale.format (or set label: v => ...)
//   }
// legendSpace (default true): a hidden legend (one series) keeps its row, so a LineChart and a BarChart side by side
// share their plot top and baseline; false collapses it.
// Values of different lengths are aligned at their newest sample; NaN / null is a gap. yMin / yMax pin the scale
// (NaN = from the data: 0 when every value is >= 0, else a nice lower bound). hoverIndex pins the tooltip.
// effects (ChartEffects): the crosshair glides along the nearest line with a value pill, a light sweep inks the
// lines in, hover glow, a particle morph when the series change; e.g. effects.particles: false.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var series: []
    property var labels: []
    property var timestamps: []
    property string curve: "smooth"
    property bool area: false
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property real yMin: NaN
    property real yMax: NaN
    property int capacity: 0
    property int chartHeight: 160
    property bool legend: series.length > 1
    // a hidden legend still keeps its row, so charts side by side share their plot top and baseline
    property bool legendSpace: true
    property bool axes: true
    property int hoverIndex: -1
    property var hidden: []
    property alias effects: fx
    spacing: Theme.space2
    activeFocusOnTab: true
    z: hoverIndex >= 0 ? 1 : 0

    function clean(v) { return (v || []).map(x => typeof x === "number" && isFinite(x) ? x : NaN); }
    readonly property var drawn: series.map(s => clean(s.values))
    readonly property int longest: drawn.reduce((m, v) => Math.max(m, v.length), 0)
    readonly property int slots: Math.max(capacity, longest, 2)
    readonly property var ext: {
        let lo = Infinity, hi = -Infinity;
        drawn.forEach((v, i) => { if (hidden.indexOf(i) < 0) for (const x of v) if (isFinite(x)) { lo = Math.min(lo, x); hi = Math.max(hi, x); } });
        return lo > hi ? [0, 1] : [lo, hi];
    }
    readonly property var domain: {
        const lo = isFinite(yMin) ? yMin : ext[0] >= 0 ? 0 : ext[0];
        const hi = isFinite(yMax) ? yMax : ext[1];
        const d = HxChartScale.niceDomain(lo, hi, 4, HxChartScale.unitBase(root.unit));
        return [isFinite(yMin) ? yMin : d[0], isFinite(yMax) ? yMax : d[1]];
    }
    function colorOf(i) {
        const s = series[i];
        return s && s.color !== undefined ? s.color : Theme.chartPalette[i % Theme.chartPalette.length];
    }
    function xText(slot) {
        const age = slots - 1 - slot;
        const li = labels.length - 1 - age, ti = timestamps.length - 1 - age;
        if (li >= 0 && li < labels.length) return String(labels[li]);
        if (ti >= 0 && ti < timestamps.length) return Qt.formatTime(new Date(timestamps[ti]), "hh:mm:ss");
        return String(slot + 1);
    }
    function valueAt(i, slot) {
        const v = drawn[i] || [], k = v.length - (slots - slot);
        return k >= 0 && k < v.length && isFinite(v[k]) ? v[k] : undefined;
    }
    // the slot under plot-local x; -1 outside or when there is no data
    function indexAt(x) {
        if (longest === 0 || x < 0 || x > frame.plot.width) return -1;
        const s = Math.round(x / (frame.plot.width / (slots - 1)));
        return Math.max(slots - longest, Math.min(slots - 1, s));
    }
    function slotX(s) { return frame.plot.width * s / (slots - 1); }
    readonly property bool hovering: hoverIndex >= slots - longest && hoverIndex < slots && longest > 0
    function step(d) { hoverIndex = Math.max(slots - longest, Math.min(slots - 1, hoverIndex < 0 ? slots - 1 : hoverIndex + d)); }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Home) { hoverIndex = slots - longest; e.accepted = true; }
        else if (e.key === Qt.Key_End) { hoverIndex = slots - 1; e.accepted = true; }
    }
    Keys.onEscapePressed: hoverIndex = -1
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hoverIndex = -1

    ChartLegend {
        readonly property bool shown: root.legend && root.series.length > 0
        visible: shown || root.legendSpace
        opacity: shown ? 1 : 0
        enabled: shown
        Layout.fillWidth: true
        Layout.minimumHeight: rowHeight
        shape: "line"
        interactive: shown
        hidden: root.hidden
        items: root.series.map((s, i) => ({ name: s.name, color: root.colorOf(i) }))
        onToggled: i => root.hidden = root.hidden.indexOf(i) >= 0 ? root.hidden.filter(h => h !== i) : root.hidden.concat([i])
    }
    ChartFrame {
        id: frame
        Layout.fillWidth: true
        Layout.preferredHeight: root.chartHeight
        axes: root.axes
        min: root.domain[0]
        max: root.domain[1]
        ticks: HxChartScale.linearTicks(root.domain[0], root.domain[1], 4, HxChartScale.unitBase(root.unit))
        label: root.label
        xTicks: HxChartScale.linearTicks(0, root.slots - 1, 5).filter(s => s === Math.round(s))
            .map(s => ({ at: s / (root.slots - 1), text: root.xText(s) }))

        FocusRing { parent: frame; shown: root.activeFocus; radius: Theme.radiusSm }

        Item {
            id: lines
            anchors.fill: parent
            transform: Scale { origin.y: lines.height; yScale: frame.progress }
            Repeater {
                model: root.series
                delegate: Sparkline {
                    required property int index
                    anchors.fill: parent
                    anchors.topMargin: -(lineWidth + 1)
                    anchors.bottomMargin: -(lineWidth + 1)
                    visible: root.hidden.indexOf(index) < 0
                    values: root.drawn[index] || []
                    color: root.colorOf(index)
                    lineWidth: 1.5
                    capacity: root.slots
                    exactScale: true
                    minValue: root.domain[0]
                    maxValue: root.domain[1]
                    smooth: root.curve === "smooth"
                    step: root.curve === "step"
                    fillOpacity: root.area ? (root.series.length > 1 ? 0.08 : 0.14) : 0
                    showLastPoint: !root.hovering && root.series.length === 1
                }
            }
        }
        ChartEffects {
            id: fx
            anchors.fill: parent
            source: lines
            dataKey: root.series
            valueText: root.label
            // each sample; with an area also a hairline down to the baseline (the fill, for the particles only)
            marks: root.drawn.reduce((out, v, i) => root.hidden.indexOf(i) >= 0 ? out : out.concat(v.map((x, k) => ({
                x: root.slotX(root.slots - v.length + k), y: frame.pos(x), v: x, color: root.colorOf(i), s: i })).filter(m => isFinite(m.v))
                .reduce((o, m) => root.area ? o.concat([m, { x: m.x, y: m.y, w: 0, h: frame.plot.height - m.y, s: i, skip: true,
                    color: Qt.alpha(m.color, 0.3) }]) : o.concat([m]), [])), [])
        }
        Rectangle { // the slot crosshair (keyboard, or when the effects' crosshair is off)
            visible: root.hovering && !(fx.crosshair && fx.active)
            x: Theme.snap(root.slotX(root.hoverIndex))
            width: Theme.hairline
            height: parent.height
            color: Theme.borderStrong
        }
        Repeater {
            model: root.hovering && !(fx.crosshair && fx.active) ? root.series : []
            delegate: Rectangle {
                required property int index
                readonly property var v: root.valueAt(index, root.hoverIndex)
                visible: v !== undefined && root.hidden.indexOf(index) < 0
                width: 9; height: 9; radius: 4.5
                x: root.slotX(root.hoverIndex) - 4.5
                y: frame.pos(v || 0) - 4.5
                color: root.colorOf(index)
                border.width: 2
                border.color: Theme.card
            }
        }
        ChartTooltip {
            readonly property real cx: root.slotX(Math.max(0, root.hoverIndex))
            z: 5
            x: cx + Theme.space3 + width <= parent.width ? cx + Theme.space3 : Math.max(-frame.gutter, cx - Theme.space3 - width)
            y: Math.max(0, (parent.height - height) / 2)
            visible: root.hovering
            title: root.hovering ? root.xText(root.hoverIndex) : ""
            rows: root.hovering ? root.series.map((s, i) => {
                const v = root.valueAt(i, root.hoverIndex);
                return { name: s.name, color: root.colorOf(i), value: v === undefined ? "—" : root.label(v) };
            }).filter((r, i) => root.hidden.indexOf(i) < 0) : []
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
