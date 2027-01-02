// BarChart: categories × series as grouped or stacked bars, vertical or horizontal, with rounded outer ends, a nice
// value axis, legend and a tooltip per category (hover, or Left / Right / Home / End when focused). Bars grow from
// the baseline once when shown.
//   BarChart {
//       categories: ["周一", "周二", "周三"]
//       series: [{ name: "下载", values: [12, 30, 18] }, { name: "上传", values: [4, 9, 6], color: Theme.chart3 }]
//       stacked: false; horizontal: false; unit: "bytes"
//   }
// legendSpace (default true): a hidden legend (one series) keeps its row, so charts side by side share their plot top
// and baseline; false collapses it.
// A missing or NaN value draws no bar and reads "—". Negative values grow down (vertical) / left (horizontal).
// hoverIndex is the hovered category (-1 none); indexAt(x, y) maps a plot-local point to a category.
// effects (ChartEffects): crosshair snapping to the nearest bar's end with a value pill, light sweep, hover glow,
// particle morph when the data changes (effects.crosshair: false ... to turn one off).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var categories: []
    property var series: []
    property bool stacked: false
    property bool horizontal: false
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property int chartHeight: 180
    property bool legend: series.length > 1
    // a hidden legend still keeps its row, so charts side by side share their plot top and baseline
    property bool legendSpace: true
    property real barRadius: Theme.radiusSm
    // fraction of each category band left empty between groups
    property real gap: 0.3
    property int hoverIndex: -1
    property alias effects: fx
    spacing: Theme.space2
    activeFocusOnTab: true
    z: hoverIndex >= 0 ? 1 : 0

    function val(s, c) {
        const v = (series[s] && series[s].values || [])[c];
        return typeof v === "number" && isFinite(v) ? v : NaN;
    }
    function colorOf(i) {
        const s = series[i];
        return s && s.color !== undefined ? s.color : Theme.chartPalette[i % Theme.chartPalette.length];
    }
    // [start, end] of bar (s, c) in value units: from 0, or on top of the series before it when stacked
    function span(s, c) {
        const v = val(s, c);
        if (!isFinite(v)) return [0, 0];
        if (!stacked) return [0, v];
        let base = 0;
        for (let k = 0; k < s; ++k) {
            const u = val(k, c);
            if (isFinite(u) && (u >= 0) === (v >= 0)) base += u;
        }
        return [base, base + v];
    }
    readonly property var domain: {
        let lo = 0, hi = 0;
        for (let c = 0; c < categories.length; ++c)
            for (let s = 0; s < series.length; ++s) {
                const sp = span(s, c);
                lo = Math.min(lo, sp[0], sp[1]);
                hi = Math.max(hi, sp[0], sp[1]);
            }
        return HxChartScale.niceDomain(lo, hi === lo ? lo + 1 : hi, 4, HxChartScale.unitBase(root.unit));
    }
    function indexAt(x, y) {
        const len = horizontal ? frame.plot.height : frame.plot.width, p = horizontal ? y : x;
        if (categories.length === 0 || p < 0 || p >= len) return -1;
        return Math.floor(p / (len / categories.length));
    }
    readonly property bool hovering: hoverIndex >= 0 && hoverIndex < categories.length
    function step(d) { hoverIndex = Math.max(0, Math.min(categories.length - 1, hoverIndex < 0 ? 0 : hoverIndex + d)); }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Home) { hoverIndex = 0; e.accepted = true; }
        else if (e.key === Qt.Key_End) { hoverIndex = categories.length - 1; e.accepted = true; }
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
        items: root.series.map((s, i) => ({ name: s.name, color: root.colorOf(i) }))
    }
    ChartFrame {
        id: frame
        Layout.fillWidth: true
        Layout.preferredHeight: root.chartHeight
        horizontal: root.horizontal
        min: root.domain[0]
        max: root.domain[1]
        ticks: HxChartScale.linearTicks(root.domain[0], root.domain[1], 4, HxChartScale.unitBase(root.unit))
        label: root.label
        categories: root.categories

        FocusRing { parent: frame; shown: root.activeFocus; radius: Theme.radiusSm }

        // hovered band
        Rectangle {
            visible: root.hovering
            readonly property var b: frame.band(Math.max(0, root.hoverIndex))
            x: root.horizontal ? 0 : b.start
            y: root.horizontal ? b.start : 0
            width: root.horizontal ? parent.width : b.size
            height: root.horizontal ? b.size : parent.height
            color: Theme.hover
            radius: Theme.radiusSm
        }
        Item { id: bars; anchors.fill: parent; Repeater {
            model: root.categories.length * root.series.length
            delegate: Rectangle {
                required property int index
                readonly property int c: Math.floor(index / Math.max(1, root.series.length))
                readonly property int s: index % Math.max(1, root.series.length)
                readonly property var b: frame.band(c)
                readonly property real inner: b.size * (1 - root.gap)
                readonly property real thick: root.stacked ? inner : inner / root.series.length
                readonly property real along: b.start + b.size * root.gap / 2 + (root.stacked ? 0 : thick * s)
                readonly property var sp: root.span(s, c)
                // grow from the baseline: both ends scale toward 0 with the enter progress
                readonly property real p0: frame.pos(sp[0] * frame.progress)
                readonly property real p1: frame.pos(sp[1] * frame.progress)
                readonly property bool neg: sp[1] < sp[0]
                // only the outer end of the top segment of a stack is rounded
                readonly property bool outer: !root.stacked || root.series.every((_, k) => k <= s || !isFinite(root.val(k, c))
                    || (root.val(k, c) >= 0) !== !neg)
                readonly property real r: outer ? Math.min(root.barRadius, thick / 2, Math.abs(p1 - p0)) : 0
                visible: isFinite(root.val(s, c)) && Math.abs(p1 - p0) > 0.5
                x: root.horizontal ? Math.min(p0, p1) : along + (root.stacked ? 0 : 1)
                y: root.horizontal ? along + (root.stacked ? 0 : 1) : Math.min(p0, p1)
                width: root.horizontal ? Math.abs(p1 - p0) : Math.max(1, thick - (root.stacked ? 0 : 2))
                height: root.horizontal ? Math.max(1, thick - (root.stacked ? 0 : 2)) : Math.abs(p1 - p0)
                color: root.colorOf(s)
                opacity: !root.hovering || root.hoverIndex === c ? 1 : 0.55
                topLeftRadius: root.horizontal ? (neg ? r : 0) : (neg ? 0 : r)
                topRightRadius: root.horizontal ? (neg ? 0 : r) : (neg ? 0 : r)
                bottomLeftRadius: root.horizontal ? (neg ? r : 0) : (neg ? r : 0)
                bottomRightRadius: root.horizontal ? (neg ? 0 : r) : (neg ? r : 0)
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            }
        } }
        ChartEffects {
            id: fx
            anchors.fill: parent
            source: bars
            dataKey: [root.series, root.categories]
            snap: root.horizontal ? "nearest" : "x"
            valueText: root.label
            marks: {
                const out = [], n = Math.max(1, root.series.length);
                root.categories.forEach((_, c) => root.series.forEach((_, s) => {
                    const sp = root.span(s, c), b = frame.band(c), inner = b.size * (1 - root.gap);
                    const thick = root.stacked ? inner : inner / n, along = b.start + b.size * root.gap / 2 + (root.stacked ? 0 : thick * s);
                    const p0 = frame.pos(sp[0]), p1 = frame.pos(sp[1]);
                    if (!isFinite(root.val(s, c)) || Math.abs(p1 - p0) < 0.5) return;
                    out.push(root.horizontal ? { x: Math.min(p0, p1), y: along, w: Math.abs(p1 - p0), h: thick, ax: Math.max(p0, p1), ay: along + thick / 2, v: root.val(s, c), color: root.colorOf(s) }
                                             : { x: along, y: Math.min(p0, p1), w: thick, h: Math.abs(p1 - p0), v: root.val(s, c), color: root.colorOf(s) });
                }));
                return out;
            }
        }
        ChartTooltip {
            readonly property var b: frame.band(Math.max(0, root.hoverIndex))
            readonly property real cx: root.horizontal ? parent.width / 2 : b.start + b.size
            z: 5
            x: root.horizontal ? Math.max(0, parent.width - width) : cx + width <= parent.width ? cx : Math.max(-frame.gutter, b.start - width)
            y: root.horizontal ? Math.min(parent.height - height, b.start + b.size) : Math.max(0, (parent.height - height) / 2)
            visible: root.hovering
            title: root.hovering ? String(root.categories[root.hoverIndex]) : ""
            rows: root.hovering ? root.series.map((s, i) => {
                const v = root.val(i, root.hoverIndex);
                return { name: s.name || "", color: root.colorOf(i), value: isFinite(v) ? root.label(v) : "—" };
            }) : []
            total: root.hovering && root.stacked && root.series.length > 1
                ? root.label(root.series.reduce((a, _, i) => a + (isFinite(root.val(i, root.hoverIndex)) ? root.val(i, root.hoverIndex) : 0), 0)) : ""
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: m => root.hoverIndex = root.indexAt(m.x, m.y)
            onExited: if (!root.activeFocus) root.hoverIndex = -1
        }
    }
}
