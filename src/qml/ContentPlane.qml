// ContentPlane: an AppWindow's opaque content plane (Theme.background) filling a rounded rect, with an optional
// rounded hole where a floating glass pane lets the compositor's blur through (even-odd fill, one Shape).
//   ContentPlane { anchors.fill: parent; radius: 12; hole: Qt.rect(10, 10, 260, 700); holeRadius: 16 }
// AppWindow uses it for Sidebar.floating with vibrancy; without a hole it is a plain rounded fill.
import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property real radius: 0
    property rect hole: Qt.rect(0, 0, 0, 0)
    property real holeRadius: 0
    function rr(x, y, w, h, r) {
        r = Math.max(0, Math.min(r, w / 2, h / 2));
        return "M" + (x + r) + "," + y + " H" + (x + w - r) + " A" + r + "," + r + " 0 0 1 " + (x + w) + "," + (y + r)
             + " V" + (y + h - r) + " A" + r + "," + r + " 0 0 1 " + (x + w - r) + "," + (y + h) + " H" + (x + r)
             + " A" + r + "," + r + " 0 0 1 " + x + "," + (y + h - r) + " V" + (y + r) + " A" + r + "," + r + " 0 0 1 " + (x + r) + "," + y + " Z ";
    }
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillRule: ShapePath.OddEvenFill
        strokeWidth: -1
        strokeColor: "transparent"
        fillColor: Theme.background
        PathSvg {
            path: root.rr(0, 0, root.width, root.height, root.radius)
                  + (root.hole.width > 0 ? root.rr(root.hole.x, root.hole.y, root.hole.width, root.hole.height, root.holeRadius) : "")
        }
    }
}
