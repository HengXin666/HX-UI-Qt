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

    // one Shape per path, made again when the name changes: the curve renderer does not redraw a changed
    // PathSvg in a delegate a ListView reuses (a reused row kept the icon of the row it came from)
    Repeater {
        model: root.pathData !== "" ? [root.pathData] : []
        Shape {
            required property string modelData
            width: 24
            height: 24
            scale: root.size / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: root.color
                strokeWidth: root.strokeWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: modelData }
            }
        }
    }
}
