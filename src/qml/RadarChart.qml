// RadarChart: several series compared over the same axes (a player's stats, a device's scores), as filled polygons
// on hairline rings. Hover near an axis (or Left / Right when focused) highlights it and shows every series' value
// there. Polygons grow out from the centre once when shown.
//   RadarChart {
//       axes: ["输出", "生存", "发育", "视野", "团战", "推进"]
//       series: [{ name: "Faker", values: [92, 70, 85, 66, 88, 74] }, { name: "平均", values: [...] }]
//       maxValue: 100; size: 220
//   }
// maxValue 0 = a nice max from the data. A NaN value sits at the centre and reads "—". hoverIndex is the axis.
// effects (ChartEffects): a dot + value pill snapping to the nearest vertex, sweep, hover glow, particle morph.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

ColumnLayout {
    id: root
    property var axes: []
    property var series: []
    property real maxValue: 0
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property int size: 220
    property int rings: 4
    property int hoverIndex: -1
    property real progress: 0
    property alias effects: fx
    spacing: Theme.space2
    activeFocusOnTab: true
    z: hoverIndex >= 0 ? 1 : 0

    function val(s, a) { const v = ((series[s] || {}).values || [])[a]; return typeof v === "number" && isFinite(v) ? v : NaN; }
    readonly property real scaleTop: {
        if (maxValue > 0) return maxValue;
        let m = 0;
        series.forEach((_, s) => axes.forEach((_, a) => { const v = val(s, a); if (isFinite(v)) m = Math.max(m, v); }));
        return HxChartScale.niceDomain(0, m || 1, rings)[1];
    }
    readonly property real radius: size / 2 - 4
    function angle(a) { return -Math.PI / 2 + 2 * Math.PI * a / Math.max(1, axes.length); }
    function pt(a, t) { return Qt.point(size / 2 + Math.cos(angle(a)) * radius * t, size / 2 + Math.sin(angle(a)) * radius * t); }
    function poly(s) {
        const out = axes.map((_, a) => { const v = val(s, a); return pt(a, isFinite(v) ? Math.max(0, Math.min(1, v / scaleTop)) * progress : 0); });
        return out.length ? out.concat([out[0]]) : [];
    }
    function colorOf(i) {
        const s = series[i];
        return s && s.color !== undefined ? s.color : Theme.chartPalette[i % Theme.chartPalette.length];
    }
    function axisAt(x, y) {
        const dx = x - size / 2, dy = y - size / 2;
        if (!axes.length || dx * dx + dy * dy > (radius + 24) * (radius + 24)) return -1;
        const t = (Math.atan2(dy, dx) + Math.PI / 2 + 2 * Math.PI) % (2 * Math.PI);
        return Math.round(t / (2 * Math.PI / axes.length)) % axes.length;
    }
    Keys.onLeftPressed: hoverIndex = axes.length ? (hoverIndex - 1 + axes.length) % axes.length : -1
    Keys.onRightPressed: hoverIndex = axes.length ? (hoverIndex + 1) % axes.length : -1
    Keys.onEscapePressed: hoverIndex = -1
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hoverIndex = -1
    Component.onCompleted: grow.start()
    NumberAnimation { id: grow; target: root; property: "progress"; from: 0; to: 1; duration: Theme.durBase; easing.type: Easing.OutCubic }

    ChartLegend {
        visible: root.series.length > 1
        Layout.fillWidth: true
        items: root.series.map((s, i) => ({ name: s.name, color: root.colorOf(i) }))
    }
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: root.size + 2 * fm.height
        FontMetrics { id: fm; font.pixelSize: Theme.fontCaption }
        Item {
            id: disc
            width: root.size
            height: root.size
            anchors.centerIn: parent
            FocusRing { shown: root.activeFocus; radius: Theme.radiusMd }
            // rings
            Repeater {
                model: root.rings
                delegate: Shape {
                    id: ring
                    required property int index
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.divider
                        strokeWidth: 1
                        fillColor: "transparent"
                        PathPolyline {
                            path: root.axes.map((_, a) => root.pt(a, (ring.index + 1) / root.rings))
                                .concat(root.axes.length ? [root.pt(0, (ring.index + 1) / root.rings)] : [])
                        }
                    }
                }
            }
            Repeater {
                model: root.axes.length
                delegate: Rectangle {
                    required property int index
                    x: root.size / 2
                    y: root.size / 2
                    width: root.radius
                    height: 1
                    transformOrigin: Item.TopLeft
                    rotation: root.angle(index) * 180 / Math.PI
                    color: root.hoverIndex === index ? Theme.borderStrong : Theme.divider
                }
            }
            Item { id: polys; anchors.fill: parent; Repeater {
                model: root.series.length
                delegate: Shape {
                    id: sh
                    required property int index
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: root.colorOf(sh.index)
                        strokeWidth: 1.5
                        joinStyle: ShapePath.RoundJoin
                        readonly property color c: root.colorOf(sh.index)
                        fillColor: Qt.rgba(c.r, c.g, c.b, root.series.length > 1 ? 0.12 : 0.18)
                        PathPolyline { path: root.poly(sh.index) }
                    }
                }
            } }
            ChartEffects { // each series' vertices (snap targets) and points along its edges (particles)
                id: fx
                anchors.fill: parent
                source: polys
                dataKey: root.series
                snap: "nearest"
                lines: false
                valueText: root.label
                marks: root.series.reduce((out, _, s) => {
                    const n = root.axes.length, c = root.colorOf(s);
                    const t = a => { const v = root.val(s, a); return isFinite(v) ? Math.max(0, Math.min(1, v / root.scaleTop)) : 0; };
                    for (let a = 0; a < n; ++a) {
                        const p = root.pt(a, t(a)), q = root.pt((a + 1) % n, t((a + 1) % n));
                        out.push({ x: p.x, y: p.y, v: root.val(s, a), color: c, s: s });
                        for (let k = 1; k < 6; ++k) out.push({ x: p.x + (q.x - p.x) * k / 6, y: p.y + (q.y - p.y) * k / 6, color: c, s: s, skip: true });
                    }
                    return out;
                }, [])
            }
            Repeater {
                model: root.axes
                delegate: Text {
                    required property var modelData
                    required property int index
                    readonly property point p: root.pt(index, 1)
                    readonly property real c: Math.cos(root.angle(index))
                    readonly property real s: Math.sin(root.angle(index))
                    x: p.x - width / 2 + c * (width / 2 + 6)
                    y: p.y - height / 2 + s * (height / 2 + 4)
                    text: String(modelData)
                    color: root.hoverIndex === index ? Theme.textPrimary : Theme.textSecondary
                    font.pixelSize: Theme.fontCaption
                }
            }
            ChartTooltip {
                z: 5
                visible: root.hoverIndex >= 0 && root.hoverIndex < root.axes.length
                readonly property point p: root.pt(Math.max(0, root.hoverIndex), 0.6)
                x: Math.max(-disc.x, Math.min(disc.width + disc.x - width, p.x - width / 2))
                y: Math.max(0, Math.min(disc.height - height, p.y - height / 2))
                title: visible ? String(root.axes[root.hoverIndex]) : ""
                rows: visible ? root.series.map((s, i) => ({ name: s.name || "", color: root.colorOf(i),
                    value: isFinite(root.val(i, root.hoverIndex)) ? root.label(root.val(i, root.hoverIndex)) : "—" })) : []
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                anchors.margins: -24
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onPositionChanged: m => root.hoverIndex = root.axisAt(m.x - 24, m.y - 24)
                onExited: if (!root.activeFocus) root.hoverIndex = -1
            }
        }
    }
}
