// ScatterChart: x / y points in one or more series, with nice axes on both, an optional least-squares line per series
// with its R² in the legend (HxStats.linearRegression), and a tooltip for the point nearest the pointer (within 16 px)
// or the focused one (Left / Right step through the points of the first series). Points fade in once when shown.
//   ScatterChart {
//       series: [{ name: "选手", points: [{ x: 1200, y: 54.2, label: "Faker" }, ...] }]
//       xUnit: ""; yUnit: "%"; xName: "场均伤害"; yName: "胜率"; regression: true
//   }
// Points with a non-finite x or y are skipped. hovered is { series, index } (series -1: none); pointAt(x, y)
// returns the same for a plot-local position.
// effects (ChartEffects): crosshair snapping to the nearest point, sweep, hover glow, particle morph on new points.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var series: []
    property string xUnit: ""
    property string yUnit: ""
    property string xName: "x"
    property string yName: "y"
    property var xLabel: v => HxChartScale.format(v, root.xUnit)
    property var yLabel: v => HxChartScale.format(v, root.yUnit)
    property bool regression: false
    property int chartHeight: 200
    property real pointSize: 7
    property var hovered: ({ series: -1, index: -1 })
    property alias effects: fx
    spacing: Theme.space2
    activeFocusOnTab: true
    z: hovered.series >= 0 ? 1 : 0

    function ok(p) { return p && typeof p.x === "number" && typeof p.y === "number" && isFinite(p.x) && isFinite(p.y); }
    function colorOf(i) {
        const s = series[i];
        return s && s.color !== undefined ? s.color : Theme.chartPalette[i % Theme.chartPalette.length];
    }
    readonly property var all: series.reduce((a, s) => a.concat((s.points || []).filter(ok)), [])
    readonly property var xDom: HxChartScale.niceDomain(HxStats.min(all.map(p => p.x)), HxStats.max(all.map(p => p.x)), 5)
    readonly property var yDom: HxChartScale.niceDomain(HxStats.min(all.map(p => p.y)), HxStats.max(all.map(p => p.y)), 4)
    readonly property var fits: series.map(s => {
        const pts = (s.points || []).filter(ok);
        return HxStats.linearRegression(pts.map(p => p.x), pts.map(p => p.y));
    })
    function pointAt(x, y) {
        let best = { series: -1, index: -1 }, bd = 16 * 16;
        series.forEach((s, si) => (s.points || []).forEach((p, i) => {
            if (!ok(p)) return;
            const dx = frame.xPos(p.x) - x, dy = frame.pos(p.y) - y, d = dx * dx + dy * dy;
            if (d < bd) { bd = d; best = { series: si, index: i }; }
        }));
        return best;
    }
    readonly property var hp: hovered.series >= 0 && series[hovered.series] ? (series[hovered.series].points || [])[hovered.index] : undefined
    function step(d) {
        const pts = series.length ? (series[0].points || []) : [];
        if (!pts.length) return;
        let i = hovered.series === 0 ? hovered.index : (d > 0 ? -1 : pts.length);
        for (let k = 0; k < pts.length; ++k) { i = Math.max(0, Math.min(pts.length - 1, i + d)); if (ok(pts[i])) break; }
        hovered = { series: 0, index: i };
    }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onEscapePressed: hovered = { series: -1, index: -1 }
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hovered = { series: -1, index: -1 }

    ChartLegend {
        visible: root.series.length > 1 || root.regression
        Layout.fillWidth: true
        items: root.series.map((s, i) => ({
            name: s.name, color: root.colorOf(i),
            value: root.regression && isFinite(root.fits[i].r2) ? "R² " + root.fits[i].r2.toFixed(2) : undefined
        }))
    }
    ChartFrame {
        id: frame
        Layout.fillWidth: true
        Layout.preferredHeight: root.chartHeight
        min: root.yDom[0]
        max: root.yDom[1]
        ticks: HxChartScale.linearTicks(root.yDom[0], root.yDom[1], 4)
        label: root.yLabel
        xMin: root.xDom[0]
        xMax: root.xDom[1]
        xTicks: HxChartScale.linearTicks(root.xDom[0], root.xDom[1], 5)
            .map(t => ({ at: (t - root.xDom[0]) / ((root.xDom[1] - root.xDom[0]) || 1), text: root.xLabel(t) }))

        FocusRing { parent: frame; shown: root.activeFocus; radius: Theme.radiusSm }

        // regression lines, clipped to the plot
        Item {
            anchors.fill: parent
            clip: true
            visible: root.regression
            Repeater {
                model: root.regression ? root.series.length : 0
                delegate: Rectangle {
                    required property int index
                    readonly property var f: root.fits[index]
                    readonly property real x0: 0
                    readonly property real y0: frame.pos(f.slope * frame.xMin + f.intercept)
                    readonly property real y1: frame.pos(f.slope * frame.xMax + f.intercept)
                    visible: isFinite(f.slope)
                    x: 0
                    y: y0
                    width: Math.sqrt(frame.plot.width * frame.plot.width + (y1 - y0) * (y1 - y0))
                    height: 1.5
                    transformOrigin: Item.TopLeft
                    rotation: Math.atan2(y1 - y0, frame.plot.width) * 180 / Math.PI
                    antialiasing: true
                    color: root.colorOf(index)
                    opacity: 0.7 * frame.progress
                }
            }
        }
        Item { id: dots; anchors.fill: parent; Repeater {
            model: root.series.length
            delegate: Repeater {
                id: pts
                required property int index
                readonly property int si: index
                model: root.series[si].points || []
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool on: root.hovered.series === pts.si && root.hovered.index === index
                    visible: root.ok(modelData)
                    width: on ? root.pointSize + 4 : root.pointSize
                    height: width
                    radius: width / 2
                    x: frame.xPos(modelData.x) - width / 2
                    y: frame.pos(modelData.y) - height / 2
                    color: root.colorOf(pts.si)
                    opacity: (on ? 1 : 0.7) * frame.progress
                    border.width: on ? 2 : 0
                    border.color: Theme.card
                }
            }
        } }
        ChartEffects {
            id: fx
            anchors.fill: parent
            source: dots
            dataKey: root.series
            snap: "nearest"
            valueText: root.yLabel
            marks: root.series.reduce((out, s, si) => out.concat((s.points || []).filter(root.ok).map(p => ({
                x: frame.xPos(p.x) - root.pointSize / 2, y: frame.pos(p.y) - root.pointSize / 2, w: root.pointSize, h: root.pointSize,
                ay: frame.pos(p.y), v: p.y, color: root.colorOf(si), s: si }))), [])
        }
        ChartTooltip {
            readonly property real cx: root.hp ? frame.xPos(root.hp.x) : 0
            readonly property real cy: root.hp ? frame.pos(root.hp.y) : 0
            z: 5
            visible: root.hp !== undefined
            x: cx + 12 + width <= parent.width ? cx + 12 : Math.max(-frame.gutter, cx - 12 - width)
            y: Math.max(0, Math.min(parent.height - height, cy - height / 2))
            title: root.hp ? (root.hp.label || root.series[root.hovered.series].name || "") : ""
            rows: root.hp ? [{ name: root.xName, color: root.colorOf(root.hovered.series), value: root.xLabel(root.hp.x) },
                             { name: root.yName, color: "transparent", value: root.yLabel(root.hp.y) }] : []
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: m => root.hovered = root.pointAt(m.x, m.y)
            onExited: if (!root.activeFocus) root.hovered = { series: -1, index: -1 }
        }
    }
}
