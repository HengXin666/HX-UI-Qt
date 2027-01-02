// Spinner: indeterminate activity arc. Spins only while `running` and visible (no idle animation).
//   Spinner { running: busy; size: 16 }
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property int size: 16
    property color color: Theme.textSecondary
    property bool running: true
    implicitWidth: size
    implicitHeight: size

    Shape {
        id: arc
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // track
        ShapePath {
            strokeColor: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.16)
            strokeWidth: Math.max(1.5, root.size / 8)
            fillColor: "transparent"
            PathAngleArc {
                centerX: root.size / 2; centerY: root.size / 2
                radiusX: root.size / 2 - root.size / 12; radiusY: radiusX
                startAngle: 0; sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: root.color
            strokeWidth: Math.max(1.5, root.size / 8)
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.size / 2; centerY: root.size / 2
                radiusX: root.size / 2 - root.size / 12; radiusY: radiusX
                startAngle: -90; sweepAngle: 100
            }
        }
        RotationAnimator on rotation {
            from: 0; to: 360
            duration: Theme.reducedMotion ? 2400 : 900
            loops: Animation.Infinite
            running: root.running && root.visible
        }
    }
}
