// ResizeEdges: the eight edge and corner grips of a frameless window, each starting a system resize. AppWindow
// uses it; a host's own frameless window can too. grip: how far the side and bottom grips reach in; topGrip: the top.
//   ResizeEdges { anchors.fill: parent; window: win; grip: 20; topGrip: 18; enabled: !maximized
//                 onResizeStarted: blur.interacting = true }
import QtQuick

Item {
    id: root
    property var window: null
    property int grip: 6
    property int topGrip: grip
    signal resizeStarted()
    visible: enabled

    component Edge: MouseArea {
        property int edges
        acceptedButtons: Qt.LeftButton
        onPressed: { root.resizeStarted(); if (root.window) root.window.startSystemResize(edges); }
    }
    readonly property int g: grip
    Edge { edges: Qt.LeftEdge; x: 0; y: root.g; width: root.g; height: root.height - 2 * root.g; cursorShape: Qt.SizeHorCursor }
    Edge { edges: Qt.RightEdge; x: root.width - root.g; y: root.g; width: root.g; height: root.height - 2 * root.g; cursorShape: Qt.SizeHorCursor }
    Edge { edges: Qt.TopEdge; x: root.g; y: 0; width: root.width - 2 * root.g; height: root.topGrip; cursorShape: Qt.SizeVerCursor }
    Edge { edges: Qt.BottomEdge; x: root.g; y: root.height - root.g; width: root.width - 2 * root.g; height: root.g; cursorShape: Qt.SizeVerCursor }
    Edge { edges: Qt.LeftEdge | Qt.TopEdge; width: root.g; height: root.g; cursorShape: Qt.SizeFDiagCursor }
    Edge { edges: Qt.RightEdge | Qt.BottomEdge; x: root.width - root.g; y: root.height - root.g; width: root.g; height: root.g; cursorShape: Qt.SizeFDiagCursor }
    Edge { edges: Qt.RightEdge | Qt.TopEdge; x: root.width - root.g; width: root.g; height: root.g; cursorShape: Qt.SizeBDiagCursor }
    Edge { edges: Qt.LeftEdge | Qt.BottomEdge; y: root.height - root.g; width: root.g; height: root.g; cursorShape: Qt.SizeBDiagCursor }
}
