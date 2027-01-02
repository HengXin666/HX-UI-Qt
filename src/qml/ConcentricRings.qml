// ConcentricRings: concentric activity rings (X @Leviwoyun, Apple's activity rings): one round-capped arc per value
// over a faint track, outermost first. Values 0..1 (more than 1 keeps going round). A change springs the arc to
// its new length (Theme.durSlow); bound to an analyzer the rings follow bass / mid / treble live instead.
//   ConcentricRings { values: [0.82, 0.56, 0.34]; labels: ["活动", "锻炼", "站立"] }
//   ConcentricRings { analyzer: an; width: 120; height: 120 }                 // bass / mid / treble, live
//   ConcentricRings { values: [0.88, 0.7, 0.5]; text: "88%"; caption: "今日" }   // a figure in the middle
// thickness: ring width (default a tenth of the size); gap: space between rings. Nothing animates while idle.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property HxAudioAnalyzer analyzer: null
    property var values: analyzer ? [analyzer.bass, analyzer.mid, analyzer.treble] : []
    property var labels: []
    property string text: ""
    property string caption: ""
    property var colors: [Theme.brand, Theme.chart2, Theme.chart3, Theme.chart4, Theme.chart5]
    readonly property real side: Math.min(width, height)
    property real thickness: Math.max(4, side / 10)
    property real gap: Math.max(2, thickness / 4)
    implicitWidth: 120
    implicitHeight: 120

    Repeater {
        model: root.values.length
        delegate: Shape {
            id: ring
            required property int index
            readonly property real r: root.side / 2 - root.thickness / 2 - index * (root.thickness + root.gap)
            readonly property color tint: root.colors[index % root.colors.length]
            property real value: Math.max(0, Number(root.values[index]) || 0)
            Behavior on value {
                enabled: root.analyzer === null
                NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeSpring }
            }
            anchors.fill: parent
            visible: r > root.thickness / 2
            preferredRendererType: Shape.CurveRenderer
            ShapePath { // the track
                strokeColor: Qt.rgba(ring.tint.r, ring.tint.g, ring.tint.b, Theme.dark ? 0.18 : 0.14)
                strokeWidth: root.thickness
                fillColor: "transparent"
                capStyle: ShapePath.FlatCap
                PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: ring.tint
                strokeWidth: root.thickness
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: root.width / 2; centerY: root.height / 2; radiusX: ring.r; radiusY: ring.r
                    startAngle: -90
                    sweepAngle: Math.max(0.01, Math.min(359.99, ring.value * 360))
                }
            }
            Accessible.role: Accessible.ProgressBar
            Accessible.name: (root.labels[index] || "") + " " + Math.round(ring.value * 100) + "%"
        }
    }
    Column {
        anchors.centerIn: parent
        visible: root.text !== ""
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.text
            color: Theme.textPrimary
            font.pixelSize: Math.max(Theme.fontSmall, Math.round(root.side * 0.13))
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.caption !== ""
            text: root.caption
            color: Theme.textSecondary
            font.pixelSize: Theme.fontCaption
        }
    }
}
