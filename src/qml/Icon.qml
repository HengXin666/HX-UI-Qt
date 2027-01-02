// Icon: one Lucide icon from the bundled set, tinted. Lucide draws 24x24 strokes (width 2, round caps);
// the whole drawing scales with `size`, so a 16 px icon keeps Lucide's proportions.
//   Icon { name: "settings"; size: 18; color: Theme.mutedForeground }
// Beside text: centre the drawing on the text's visual centre (cap height), not its line box, snapped to pixels.
//   Row / RowLayout sibling: Icon { alignText: label }   (the box stays where the layout puts it, the drawing shifts)
//   other parents:           Icon { textFont: label.font; y: topFor(baselineYInMyParent) }
// Names: Icons.names (Lucide names plus a few aliases such as close, restore, warning).
// On a GPU scene graph the icon is a Shape (curve renderer). On the software scene graph (offscreen shots,
// QT_QUICK_BACKEND=software) it is a Canvas instead: there a Shape draws through a QSGRenderNode, and for a render
// node lying wholly outside an ancestor's `clip` Qt (6.8, QSGSoftwareRenderableNode::renderNode) does not skip it
// but hands it an empty clip region, which the Shape's software renderer reads as "no clip", so it painted over
// other content (icons of rows scrolled out of a list). A Canvas is an ordinary image node, clipped like any other
// item; it repaints only when the name, size, colour or stroke change.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string name
    property int size: 16
    property color color: Theme.foreground
    property real strokeWidth: 2 // in the 24 px grid, as Lucide's stroke-width
    readonly property string pathData: Icons.path(name)
    // a Text sibling (same parent) whose visual centre the drawing lines up with
    property Item alignText: null
    // the font of the text this icon sits beside (topFor / capCentre read its cap height)
    property font textFont: alignText ? alignText.font : Qt.application.font
    // distance from that text's baseline up to its visual centre: half its cap height, unrounded (HxUtil.capHeight;
    // FontMetrics' tightBoundingRect("H") is rounded out to whole pixels and put icons up to 0.6 px high)
    readonly property real capCentre: HxUtil.capHeight(textFont) / 2
    // drawn size snapped to whole device pixels (crisp strokes at 1.25 / 1.6 / 1.7), centred in `size`
    readonly property real drawSize: Math.max(1, Math.round(size * Theme.pixelRatio)) / Theme.pixelRatio
    // top (parent coordinates) that puts the icon's centre on the visual centre of text whose baseline is at baselineY
    function topFor(baselineY) { return Theme.snap(baselineY - capCentre - size / 2); }
    // vertical shift of the drawing inside the box: onto alignText's visual centre, top snapped to device pixels
    // (a text in another parent: shift: topFor(baselineYInMyParent) - y)
    property real shift: alignText === null || alignText.parent !== parent ? 0
        : topFor(alignText.y + alignText.baselineOffset) - y
    // true while drawn by the Canvas fallback (software scene graph)
    readonly property bool softwareFallback: GraphicsInfo.api === GraphicsInfo.Software

    implicitWidth: size
    implicitHeight: size

    // one Shape per path, made again when the name changes: the curve renderer does not redraw a changed
    // PathSvg in a delegate a ListView reuses (a reused row kept the icon of the row it came from)
    Repeater {
        model: root.pathData !== "" && !root.softwareFallback ? [root.pathData] : []
        Shape {
            required property string modelData
            x: (root.size - root.drawSize) / 2
            y: x + root.shift
            width: 24
            height: 24
            scale: root.drawSize / 24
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

    Loader {
        active: root.softwareFallback && root.pathData !== ""
        x: (root.size - root.drawSize) / 2
        y: x + root.shift
        width: root.drawSize
        height: root.drawSize
        sourceComponent: Canvas {
            id: canvas
            objectName: "iconCanvas"
            renderTarget: Canvas.Image
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.clearRect(0, 0, width, height);
                ctx.scale(width / 24, height / 24);
                ctx.strokeStyle = root.color;
                ctx.lineWidth = root.strokeWidth;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.path = root.pathData;
                ctx.stroke();
            }
            Connections {
                target: root
                function onPathDataChanged() { canvas.requestPaint(); }
                function onColorChanged() { canvas.requestPaint(); }
                function onStrokeWidthChanged() { canvas.requestPaint(); }
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }
    }
}
