// Icon: one Lucide icon from the bundled set, tinted. Lucide draws 24x24 strokes (width 2, round caps);
// the whole drawing scales with `size`, so a 16 px icon keeps Lucide's proportions.
//   Icon { name: "settings"; size: 18; color: Theme.mutedForeground }
// Names: Icons.names (Lucide names plus a few aliases such as close, restore, warning).
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string name
    property int size: 16
    property color color: Theme.foreground
    property real strokeWidth: 2 // in the 24 px grid, as Lucide's stroke-width
    readonly property string pathData: Icons.path(name)

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        visible: root.pathData !== ""
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.pathData }
        }
    }
}
