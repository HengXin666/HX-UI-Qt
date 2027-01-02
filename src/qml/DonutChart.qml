// DonutChart: parts of a whole as ring segments (hole: 0 = a pie), with a centre label (total by default), a legend
// with each share, and a hovered / focused slice that slides out a few pixels with a tooltip. Left / Right move the
// focus between slices. The ring sweeps in once when shown.
//   DonutChart {
//       slices: [{ name: "视频", value: 42.1 }, { name: "游戏", value: 18.4, color: Theme.chart3 }]
//       unit: "bytes"; centerCaption: "已用"; hole: 0.62
//   }
// Zero, negative and NaN values take no space (the legend still lists them). hoverIndex is the highlighted slice;
// indexAt(x, y) maps a point in the chart to a slice (-1 in the hole or outside).
// effects (ChartEffects): a dot + value pill snapping onto the ring, sweep, hover glow, particle morph on new slices.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

RowLayout {
    id: root
    property var slices: []
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property real hole: 0.62
    property string centerText: label(total)
    property string centerCaption: "合计"
    property int size: 160
    property bool legend: true
    property int hoverIndex: -1
    property real progress: 0
    property alias effects: fx
    spacing: Theme.space5
    activeFocusOnTab: true

    function valueOf(i) { const v = slices[i] ? slices[i].value : NaN; return typeof v === "number" && isFinite(v) && v > 0 ? v : 0; }
    readonly property real total: slices.reduce((a, _, i) => a + valueOf(i), 0)
    // start angle (degrees clockwise from 12 o'clock) and sweep of each slice
    readonly property var angles: {
        let a = 0;
        return slices.map((_, i) => { const s = total > 0 ? valueOf(i) / total * 360 : 0; const r = { start: a, sweep: s }; a += s; return r; });
    }
    function colorOf(i) {
        const s = slices[i];
        return s && s.color !== undefined ? s.color : Theme.chartPalette[i % Theme.chartPalette.length];
    }
    function share(i) { return total > 0 ? HxChartScale.format(valueOf(i) / total, "ratio") : "—"; }
    function indexAt(x, y) {
        const r = root.size / 2, dx = x - r, dy = y - r, d = Math.sqrt(dx * dx + dy * dy);
        if (d > r || d < r * hole - 1 || total <= 0) return -1;
        const deg = (Math.atan2(dx, -dy) * 180 / Math.PI + 360) % 360;
        return angles.findIndex(a => a.sweep > 0 && deg >= a.start && deg < a.start + a.sweep);
    }
    function step(d) {
        const n = slices.length;
        if (!n) return;
        let i = hoverIndex < 0 ? (d > 0 ? -1 : n) : hoverIndex;
        for (let k = 0; k < n; ++k) { i = (i + d + n) % n; if (valueOf(i) > 0) break; }
        hoverIndex = i;
    }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onEscapePressed: hoverIndex = -1
    onActiveFocusChanged: if (!activeFocus && !mouse.containsMouse) hoverIndex = -1

    Component.onCompleted: sweepIn.start()
    NumberAnimation { id: sweepIn; target: root; property: "progress"; from: 0; to: 1; duration: Theme.durBase; easing.type: Easing.OutCubic }

    Item {
        id: disc
        z: root.hoverIndex >= 0 ? 1 : 0
        Layout.preferredWidth: root.size
        Layout.preferredHeight: root.size
        FocusRing { shown: root.activeFocus; radius: root.size / 2 }

        Rectangle {
            visible: root.total <= 0
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: root.size / 2 * (1 - root.hole)
            border.color: Theme.divider
        }
        Item { id: ring; anchors.fill: parent; Repeater {
            model: root.slices.length
            delegate: Shape {
                id: slice
                required property int index
                readonly property var a: root.angles[index] || { start: 0, sweep: 0 }
                readonly property real mid: (a.start + a.sweep / 2 - 90) * Math.PI / 180
                property real out: root.hoverIndex === index ? 4 : 0
                readonly property real outer: root.size / 2 - 4
                readonly property real inner: outer * root.hole
                // a stroke as wide as the ring along its middle circle draws the segment (a pie when inner = 0)
                readonly property real thick: outer - inner
                anchors.fill: parent
                visible: a.sweep > 0
                preferredRendererType: Shape.CurveRenderer
                transform: Translate { x: Math.cos(slice.mid) * slice.out; y: Math.sin(slice.mid) * slice.out }
                Behavior on out { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
                ShapePath {
                    strokeColor: root.colorOf(slice.index)
                    strokeWidth: slice.thick
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap
                    PathAngleArc {
                        centerX: root.size / 2; centerY: root.size / 2
                        radiusX: slice.inner + slice.thick / 2; radiusY: radiusX
                        // a hairline gap between segments, in the card colour, reads cleaner than touching slices
                        startAngle: (slice.a.start * root.progress) - 90 + (root.slices.length > 1 ? 0.6 : 0)
                        sweepAngle: Math.max(0.1, slice.a.sweep * root.progress - (root.slices.length > 1 ? 1.2 : 0))
                    }
                }
            }
        } }
        ChartEffects {
            id: fx
            anchors.fill: parent
            source: ring
            dataKey: root.slices
            snap: "nearest"
            valueText: root.label
            marks: root.slices.reduce((out, s, i) => {
                const a = root.angles[i], outer = root.size / 2 - 4;
                return a && a.sweep > 0 ? out.concat(fx.arcMarks(root.size / 2, root.size / 2, outer * root.hole, outer, a.start - 90, a.sweep,
                                                                 root.valueOf(i), root.colorOf(i), i)) : out;
            }, [])
        }
        Column {
            anchors.centerIn: parent
            visible: root.hole > 0.4
            width: root.size * root.hole * 0.9
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.hoverIndex >= 0 ? root.share(root.hoverIndex) : root.centerText
                color: Theme.textPrimary
                font.pixelSize: Theme.fontTitle
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: Theme.fontSmall
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.hoverIndex >= 0 ? (root.slices[root.hoverIndex].name || "") : root.centerCaption
                color: Theme.textSecondary
                font.pixelSize: Theme.fontCaption
            }
        }
        ChartTooltip {
            z: 5
            visible: root.hoverIndex >= 0 && root.hole <= 0.4
            x: parent.width + Theme.space2
            y: (parent.height - height) / 2
            title: visible ? root.share(root.hoverIndex) : ""
            rows: visible ? [{ name: root.slices[root.hoverIndex].name || "", color: root.colorOf(root.hoverIndex), value: root.label(root.valueOf(root.hoverIndex)) }] : []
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
    Column {
        visible: root.legend
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: Theme.space2
        Repeater {
            model: root.slices
            delegate: RowLayout {
                required property var modelData
                required property int index
                width: parent.width
                spacing: Theme.space2
                opacity: root.hoverIndex < 0 || root.hoverIndex === index ? 1 : 0.5
                Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: root.colorOf(index) }
                Text { Layout.fillWidth: true; text: modelData.name || ""; elide: Text.ElideRight; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
                Text { text: root.label(root.valueOf(index)); color: Theme.textPrimary; font.pixelSize: Theme.fontSmall; font.features: { "tnum": 1 } }
                Text {
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                    text: root.share(index)
                    color: Theme.textFaint
                    font.pixelSize: Theme.fontSmall
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
