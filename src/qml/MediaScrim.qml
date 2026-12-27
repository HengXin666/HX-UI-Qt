// MediaScrim: the soft gradient that keeps controls readable over video, dark in both themes. It fades from
// Theme.mediaScrim at `edge` to clear, on an eased curve so no band shows where it ends.
//   MediaScrim { edge: Qt.BottomEdge; anchors.bottom: parent.bottom; width: parent.width; height: 160 }
//   MediaScrim { edge: Qt.TopEdge; strength: 0.6; anchors.top: parent.top; width: parent.width; height: 96 }
// strength scales the darkest stop (1 = Theme.mediaScrim). Draws nothing else and takes no input.
import QtQuick

Rectangle {
    id: root
    property int edge: Qt.BottomEdge // Qt.BottomEdge or Qt.TopEdge
    property real strength: 1
    readonly property color base: Theme.mediaScrim
    function stop(k) { return Qt.rgba(base.r, base.g, base.b, base.a * strength * k); }

    implicitHeight: 160
    // no `color: "transparent"` here: Qt Quick then skips the Rectangle, gradient and all
    gradient: Gradient {
        // ease-out alpha ramp, mirrored for the top edge
        GradientStop { position: 0.0; color: root.edge === Qt.TopEdge ? root.stop(1) : root.stop(0) }
        GradientStop { position: 0.3; color: root.edge === Qt.TopEdge ? root.stop(0.62) : root.stop(0.08) }
        GradientStop { position: 0.55; color: root.edge === Qt.TopEdge ? root.stop(0.3) : root.stop(0.3) }
        GradientStop { position: 0.7; color: root.edge === Qt.TopEdge ? root.stop(0.08) : root.stop(0.62) }
        GradientStop { position: 1.0; color: root.edge === Qt.TopEdge ? root.stop(0) : root.stop(1) }
    }
}
