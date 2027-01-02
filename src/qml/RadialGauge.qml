// RadialGauge: one value against a range as a ring (a full circle, or an open gauge arc with `sweep` < 360), with the
// value in the centre and a caption under it. The ring eases to a new value (Theme.durBase; reduced motion jumps)
// and sweeps in from empty once when shown. Optional `thresholds` colour the ring by level.
//   RadialGauge { value: 72; unit: "%"; caption: "CPU"; size: 120 }
//   RadialGauge { value: 61; maxValue: 100; sweep: 240; thresholds: [{ at: 70, color: Theme.warning }, { at: 90, color: Theme.danger }] }
// A NaN value shows an empty track and "—".
// effects (ChartEffects): a dot + value pill on the ring, sweep, hover glow, a particle morph when the value changes.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property real value: 0
    property real minValue: 0
    property real maxValue: 100
    property string unit: ""
    property var label: v => HxChartScale.format(v, root.unit)
    property string caption: ""
    property int size: 120
    property real thickness: Math.max(6, size * 0.09)
    property real sweep: 360
    property color color: Theme.chart1
    property var thresholds: []
    property alias effects: fx
    implicitWidth: size
    implicitHeight: size

    readonly property bool valid: isFinite(value)
    readonly property real fraction: valid ? Math.max(0, Math.min(1, (value - minValue) / ((maxValue - minValue) || 1))) : 0
    readonly property color ringColor: {
        let c = color;
        for (const t of thresholds) if (valid && value >= t.at) c = t.color;
        return c;
    }
    property real shown: 0
    Behavior on shown { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
    Component.onCompleted: shown = Qt.binding(() => root.fraction)
    Accessible.role: Accessible.ProgressBar
    Accessible.name: caption + " " + (valid ? label(value) : "—")

    Shape {
        id: gauge
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        readonly property real r: (root.size - root.thickness) / 2
        ShapePath {
            strokeColor: Theme.divider
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: root.sweep < 360 ? ShapePath.RoundCap : ShapePath.FlatCap
            PathAngleArc {
                centerX: root.size / 2; centerY: root.size / 2
                radiusX: (root.size - root.thickness) / 2; radiusY: radiusX
                startAngle: -90 - root.sweep / 2 + (root.sweep < 360 ? 0 : 180)
                sweepAngle: root.sweep
            }
        }
        ShapePath {
            strokeColor: root.shown > 0.001 ? root.ringColor : "transparent"
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.size / 2; centerY: root.size / 2
                radiusX: (root.size - root.thickness) / 2; radiusY: radiusX
                startAngle: -90 - root.sweep / 2 + (root.sweep < 360 ? 0 : 180)
                sweepAngle: Math.max(0.01, root.sweep * root.shown)
            }
        }
    }
    ChartEffects { // the value arc as marks
        id: fx
        anchors.fill: parent
        source: gauge
        dataKey: root.value
        snap: "nearest"
        valueText: root.label
        marks: root.valid && root.fraction > 0 ? fx.arcMarks(root.size / 2, root.size / 2, (root.size - root.thickness) / 2 - root.thickness / 2,
            (root.size + root.thickness) / 2 - root.thickness / 2, -90 - root.sweep / 2 + (root.sweep < 360 ? 0 : 180), root.sweep * root.fraction,
            root.value, root.ringColor) : []
    }
    Column {
        anchors.centerIn: parent
        width: root.size - 2 * root.thickness - Theme.space2
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.valid ? root.label(root.value) : "—"
            color: Theme.textPrimary
            font.pixelSize: Math.max(Theme.fontBody, Math.round(root.size * 0.18))
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Theme.fontSmall
        }
        Text {
            width: parent.width
            visible: root.caption.length > 0
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.caption
            color: Theme.textSecondary
            font.pixelSize: Theme.fontCaption
        }
    }
}
