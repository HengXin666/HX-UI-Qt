// ChartEffects: the effect layer every chart carries (X @Leviwoyun, @uixmat, @UXzadriel), each part switchable per
// chart (`effects.crosshair: false`) and for every chart through Theme (Theme.chartCrosshair, chartReveal,
// chartHoverGlow, chartParticles):
//  - crosshair: on hover a dot snaps onto the nearest mark and glides along the curve, with a hairline down to the
//    axis and the value in a pill above it (the price-capsule crosshair)
//  - reveal: when first shown a band of light sweeps across and the marks ink in behind it, a dot riding the head of
//    each line (the ink-line draw)
//  - glow: hovering wakes light in the marks near the pointer; it fades out on leave
//  - particles: when the data changes the marks scatter into particles and regroup as the new data
// The chart hands it the item holding its marks (`source`, a sibling filling the same area), the marks as plain
// geometry, and its data (a change runs the morph). Reveal / glow are a shader (GPU only; the software renderer
// draws the chart plainly). Nothing runs while idle; reduced motion lands on the end state (no sweep, no morph).
//   ChartEffects {
//       id: fx; anchors.fill: parent; source: lines; dataKey: root.series; snap: "curve"
//       marks: [{ x: 10, y: 40, v: 42, color: Theme.chart1, s: 0 }, ...]   // points, or rects with w / h (bars)
//       valueText: v => HxChartScale.format(v, "%")
//   }
//   ChartEffects { source: spark; marks: seriesMarks(cpu, spark.width, spark.height, 0, 100, Theme.chart2) }
// snap: curve (glide along each series, x-sorted marks sharing `s`) | x (nearest mark by x) | nearest | none.
// A mark's anchor is its top centre (ax / ay override it); skip: true marks only feed the particles. pin: a plot point held as if hovered (screenshots, tests).
import QtQuick

Item {
    id: fx
    property Item source: null
    property var marks: []
    property string snap: "curve"
    property var valueText: v => HxChartScale.format(v)
    property var dataKey
    property bool crosshair: Theme.chartCrosshair
    property bool reveal: Theme.chartReveal
    property bool glow: Theme.chartHoverGlow
    property bool particles: Theme.chartParticles
    property bool lines: snap === "curve" || snap === "x"
    property int particleCount: 420
    property point pin: Qt.point(-1, -1)
    property color light: Theme.dark ? Theme.ink : Theme.brand
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown
    readonly property bool pinned: pin.x >= 0
    readonly property point pointer: pinned ? pin : hover.point.position
    readonly property bool active: pinned || hover.hovered
    readonly property var point: crosshair && active ? snapAt(pointer.x, pointer.y) : null
    readonly property bool revealing: sweep.running
    readonly property bool morphing: morphAnim.running
    property real head: 1.2
    property real glowLevel: glow && active ? 1 : 0
    Behavior on glowLevel { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }
    readonly property bool lit: gpu && source !== null && (revealing || glowLevel > 0.001) && !morphing

    function anchorOf(m) { return { x: m.ax !== undefined ? m.ax : m.x + (m.w || 0) / 2, y: m.ay !== undefined ? m.ay : m.y, v: m.v, color: m.color, s: m.s || 0 }; }
    // marks grouped by series, sorted by x (curve snapping)
    readonly property var curves: {
        const by = {};
        for (const m of marks) { if (m.skip) continue; const k = m.s || 0; (by[k] = by[k] || []).push(anchorOf(m)); }
        return Object.keys(by).map(k => by[k].filter(a => isFinite(a.y)).sort((a, b) => a.x - b.x)).filter(c => c.length > 0);
    }
    function snapAt(px, py) {
        if (snap === "none" || marks.length === 0) return null;
        if (snap === "curve") {
            let best = null;
            for (const c of curves) {
                const x = Math.max(c[0].x, Math.min(c[c.length - 1].x, px));
                let i = 0;
                while (i < c.length - 2 && c[i + 1].x < x) ++i;
                const a = c[i], b = c[Math.min(i + 1, c.length - 1)], t = b.x > a.x ? (x - a.x) / (b.x - a.x) : 0;
                const p = { x: x, y: a.y + (b.y - a.y) * t, v: a.v + (b.v - a.v) * t, color: a.color };
                if (!best || Math.abs(p.y - py) < Math.abs(best.y - py)) best = p;
            }
            return best;
        }
        let best = null, bd = Infinity;
        for (const m of marks) {
            if (m.skip) continue;
            const a = anchorOf(m);
            if (!isFinite(a.x) || !isFinite(a.y)) continue;
            const d = snap === "x" ? Math.abs(a.x - px) * 1000 + Math.abs(a.y - py) : Math.hypot(a.x - px, a.y - py);
            if (d < bd) { bd = d; best = a; }
        }
        return best;
    }
    // marks for a plain series drawn into w × h between lo and hi (Sparkline, a custom line)
    function seriesMarks(values, w, h, lo, hi, color, s) {
        const n = values.length;
        return values.map((v, i) => ({ x: n > 1 ? w * i / (n - 1) : w / 2, y: h * (1 - (v - lo) / ((hi - lo) || 1)), v: v,
                                       color: color, s: s || 0 })).filter(m => isFinite(m.y));
    }

    // marks along an arc (PathAngleArc angles: degrees, 0 = 3 o'clock, clockwise) from radius r0 to r1: rings, gauges
    function arcMarks(cx, cy, r0, r1, start, sweep, v, color, s) {
        const out = [], n = Math.max(2, Math.ceil(Math.abs(sweep) / 4)), rings = Math.max(1, Math.round((r1 - r0) / 4));
        for (let i = 0; i <= n; ++i) {
            const a = (start + sweep * i / n) * Math.PI / 180;
            for (let k = 0; k < rings; ++k) {
                const r = r0 + (r1 - r0) * (k + 0.5) / rings;
                out.push({ x: cx + Math.cos(a) * r, y: cy + Math.sin(a) * r, v: v, color: color, s: s || 0, skip: k !== Math.floor(rings / 2) });
            }
        }
        return out;
    }
    // true when `next` is `prev` with samples appended or shifted in (a live series ticking): no morph for that
    function streamed(prev, next) {
        const group = ms => { const by = {}; for (const m of ms) if (!m.skip) (by[m.s || 0] = by[m.s || 0] || []).push(String(m.v)); return by; };
        const a = group(prev), b = group(next), keys = Object.keys(b);
        if (keys.length === 0 || keys.length !== Object.keys(a).length) return false;
        return keys.every(k => {
            const p = a[k] || [], n = b[k];
            for (let sh = 0; sh <= 3; ++sh) { // n = p minus `sh` oldest samples, then new ones
                const keep = p.slice(sh);
                if (keep.length >= 2 && keep.length * 2 > p.length && keep.length <= n.length && n.slice(0, keep.length).join() === keep.join()) return true;
            }
            return false;
        });
    }

    // ---- reveal: once, when first shown ----
    readonly property real band: 0.16
    function start() {
        if (!reveal || Theme.reducedMotion || !gpu) { head = 1 + band; return; }
        sweep.restart();
    }
    Component.onCompleted: { stable = marks; start(); }
    NumberAnimation {
        id: sweep
        target: fx; property: "head"; from: -fx.band; to: 1 + fx.band
        duration: Theme.durReveal + Theme.durSlow; easing.type: Easing.InOutSine
    }

    // ---- particles: a data change scatters the old marks and regroups them as the new ones ----
    property var stable: []
    property bool pending: false
    property real sourceOpacity: 1
    onMarksChanged: Qt.callLater(fx.settle)
    onDataKeyChanged: { pending = true; Qt.callLater(fx.settle); }
    function settle() {
        const go = pending && particles && !Theme.reducedMotion && stable.length > 0 && marks.length > 0
                   && width > 0 && visible && !revealing && !streamed(stable, marks);
        pending = false;
        if (go) {
            field.morph(stable, marks);
            morphAnim.restart();
        }
        stable = marks;
    }
    Binding { target: fx.source; property: "opacity"; value: fx.sourceOpacity; when: fx.morphing && fx.source !== null }
    SequentialAnimation {
        id: morphAnim
        PropertyAction { target: fx; property: "sourceOpacity"; value: 0 }
        PropertyAction { target: field; property: "opacity"; value: 1 }
        NumberAnimation { target: field; property: "progress"; from: 0; to: 1; duration: Theme.durReveal + Theme.durBase; easing.type: Easing.Linear }
        ParallelAnimation {
            NumberAnimation { target: field; property: "opacity"; to: 0; duration: Theme.durBase }
            NumberAnimation { target: fx; property: "sourceOpacity"; to: 1; duration: Theme.durBase }
        }
    }
    HxParticleField {
        id: field
        anchors.fill: parent
        visible: fx.morphing
        count: fx.particleCount
        spread: Math.max(12, Math.min(fx.width, fx.height) * 0.22)
    }

    // ---- light: the marks through the shader while sweeping or glowing (GPU) ----
    ShaderEffectSource {
        id: tex
        sourceItem: fx.lit ? fx.source : null
        hideSource: fx.lit
        live: fx.lit
        visible: false
        smooth: true
    }
    ShaderEffect {
        visible: fx.lit
        x: fx.source ? fx.source.x - fx.x : 0
        y: fx.source ? fx.source.y - fx.y : 0
        width: fx.source ? fx.source.width : 0
        height: fx.source ? fx.source.height : 0
        property variant source: tex
        property real head: fx.head
        property real band: fx.band
        property real revealing: fx.revealing ? 1 : 0
        property real glow: fx.glowLevel
        property real glowRadius: 0.32
        property real aspect: width / Math.max(1, height)
        property point pointer: Qt.point((fx.pointer.x + fx.x - x) / Math.max(1, width), (fx.pointer.y + fx.y - y) / Math.max(1, height))
        property color light: fx.light
        fragmentShader: "qrc:/qt/qml/HxUi/shaders/chartfx.frag.qsb"
    }

    // ---- crosshair: hairlines, the snapped dot and its value pill ----
    HoverHandler { id: hover; enabled: fx.crosshair || fx.glow }
    Item {
        id: cross
        anchors.fill: parent
        // the crosshair, or while the sweep runs a dot riding the head of the line (curve charts)
        readonly property var head: fx.revealing && fx.snap === "curve" && fx.gpu ? fx.snapAt(fx.head * fx.width, -1e6) : null
        readonly property var at: fx.point || head
        visible: at !== null && !fx.morphing
        readonly property real px: at ? at.x : 0
        readonly property real py: at ? at.y : 0
        Rectangle {
            visible: fx.lines && fx.point !== null
            x: Theme.snap(cross.px)
            width: Theme.hairline
            y: pill.y + pill.height
            height: Math.max(0, (fx.snap === "curve" ? parent.height : cross.py - 4.5) - y) // bars: down to the dot, not through the bar
            gradient: Gradient { // fades out toward the axis
                GradientStop { position: 0; color: Theme.borderStrong }
                GradientStop { position: 1; color: "transparent" }
            }
        }
        Rectangle {
            id: dot
            width: 9; height: 9; radius: 4.5
            x: cross.px - 4.5; y: cross.py - 4.5
            color: cross.at ? cross.at.color : Theme.brand
            border.width: 2
            border.color: Theme.card
            Behavior on x { enabled: cross.visible && fx.point !== null; NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: cross.visible && fx.point !== null; NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
        }
        Rectangle { // the value pill: at the top of the plot over the dot (axis charts), else beside the dot
            id: pill
            visible: fx.point !== null
            height: 18
            width: pillText.implicitWidth + 2 * Theme.space2
            radius: height / 2
            color: fx.point ? fx.point.color : Theme.brand
            x: fx.lines ? Math.max(0, Math.min(parent.width - width, dot.x + 4.5 - width / 2))
                        : (cross.px + 10 + width <= parent.width ? cross.px + 10 : cross.px - 10 - width)
            y: fx.lines ? Math.max(-height - 2, Math.min(dot.y - height - 8, 0)) : Math.max(0, Math.min(parent.height - height, dot.y + 4.5 - height / 2))
            Text {
                id: pillText
                anchors.centerIn: parent
                text: fx.point && fx.point.v !== undefined && isFinite(fx.point.v) ? fx.valueText(fx.point.v) : ""
                color: Theme.onSolid
                font.pixelSize: Theme.fontCaption
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
        }
    }
}
