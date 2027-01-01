// Histogram: the distribution of raw values as touching bars over nice bin edges (Freedman–Diaconis bin count by
// default, HxStats.histogram), with a count axis, optional mean / median markers and a tooltip per bin (hover, or
// Left / Right when focused). Bars grow from the baseline once when shown.
//   Histogram { values: pings; unit: "ms"; bins: 0; markers: true }
// NaN values are skipped. hoverIndex is the hovered bin; indexAt(x) maps a plot-local x to a bin.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var values: []
    property int bins: 0
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property color color: Theme.chart1
    property bool markers: true
    property int chartHeight: 160
    property int hoverIndex: -1
    spacing: Theme.space2
    activeFocusOnTab: true
    z: hoverIndex >= 0 ? 1 : 0

    readonly property var clean: (values || []).map(v => typeof v === "number" ? v : NaN)
    readonly property var hist: HxStats.histogram(clean, bins)
    readonly property real lo: hist.length ? hist[0].x0 : 0
    readonly property real hi: hist.length ? hist[hist.length - 1].x1 : 1
    readonly property real peak: hist.reduce((m, b) => Math.max(m, b.count), 0)
    readonly property var domain: HxChartScale.niceDomain(0, Math.max(1, peak), 4)
    readonly property real mean: HxStats.mean(clean)
    readonly property real median: HxStats.median(clean)
    function indexAt(x) {
        if (!hist.length || x < 0 || x > frame.plot.width) return -1;
        return Math.min(hist.length - 1, Math.floor(x / (frame.plot.width / hist.length)));
    }
    readonly property bool hovering: hoverIndex >= 0 && hoverIndex < hist.length
    function step(d) { hoverIndex = Math.max(0, Math.min(hist.length - 1, hoverIndex < 0 ? 0 : hoverIndex + d)); }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onEscapePressed: hoverIndex = -1
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hoverIndex = -1

    ChartLegend {
        visible: root.markers && isFinite(root.mean)
        Layout.fillWidth: true
        shape: "line"
        items: [{ name: "平均", color: Theme.textPrimary, value: root.label(root.mean) },
                { name: "中位数", color: Theme.textSecondary, value: root.label(root.median) }]
    }
    ChartFrame {
        id: frame
        Layout.fillWidth: true
        Layout.preferredHeight: root.chartHeight
        min: root.domain[0]
        max: root.domain[1]
        ticks: HxChartScale.linearTicks(root.domain[0], root.domain[1], 4)
        label: v => HxChartScale.format(v, "si")
        xMin: root.lo
        xMax: root.hi
        xTicks: HxChartScale.linearTicks(root.lo, root.hi, 6).map(t => ({ at: (t - root.lo) / ((root.hi - root.lo) || 1), text: root.label(t) }))

        FocusRing { parent: frame; shown: root.activeFocus; radius: Theme.radiusSm }

        Repeater {
            model: root.hist
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property real w: frame.plot.width / root.hist.length
                x: index * w + 0.5
                width: Math.max(1, w - 1)
                y: frame.pos(modelData.count * frame.progress)
                height: frame.plot.height - y
                visible: modelData.count > 0
                topLeftRadius: Math.min(2, width / 2)
                topRightRadius: topLeftRadius
                color: root.color
                opacity: !root.hovering || root.hoverIndex === index ? 0.9 : 0.45
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            }
        }
        Repeater {
            model: root.markers && isFinite(root.mean) ? [{ v: root.mean, c: Theme.textPrimary }, { v: root.median, c: Theme.textSecondary }] : []
            delegate: Rectangle {
                required property var modelData
                x: Theme.snap(frame.xPos(modelData.v))
                width: 1
                height: frame.plot.height
                color: modelData.c
                opacity: 0.8
            }
        }
        ChartTooltip {
            readonly property real w: frame.plot.width / Math.max(1, root.hist.length)
            readonly property real cx: (Math.max(0, root.hoverIndex) + 1) * w
            z: 5
            x: cx + width <= parent.width ? cx : Math.max(-frame.gutter, cx - w - width)
            y: 0
            visible: root.hovering
            title: root.hovering ? root.label(root.hist[root.hoverIndex].x0) + " – " + root.label(root.hist[root.hoverIndex].x1) : ""
            rows: root.hovering ? [{ name: "次数", color: root.color, value: String(root.hist[root.hoverIndex].count) },
                                   { name: "占比", color: "transparent",
                                     value: HxChartScale.format(root.hist[root.hoverIndex].count / Math.max(1, HxStats.count(root.clean)), "ratio") }] : []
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
