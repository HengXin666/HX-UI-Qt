// ShellSheet: the content sheet of an AppWindow under a window material (Theme.shellMaterial; HX-UI 2.31
// data-material, src/styles/material.css:113-135): a rounded plane on the shell floor (Theme.canvas) with the material's
// radius, hairline edge (a top highlight too for glass / relief), shadow and alpha. AppWindow places it under its
// title bar, content and workbench, and a ShellSheet.Rim of the same rect over them: it trims whatever the content
// paints past the rounded corners with the floor colour and draws the edge on top. A host's own shell can do the same.
//   ShellSheet { id: sheet; x: 0; y: 0; width: 600; height: 400; edge: false }
//   ShellSheet.Rim { x: sheet.x; y: sheet.y; width: sheet.width; height: sheet.height; z: 2 }
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    property var material: Theme.shell
    property string materialName: Theme.shellMaterial
    property bool edge: true // false when a Rim draws the edge over the content
    radius: material.sheetRadius
    color: Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, Theme.background.a * material.sheetAlpha)
    border.width: edge ? material.hairline : 0
    border.color: edgeColor(materialName)
    // --hx-sheet-edge: --hx-border-strong for solid, --border for paper, --hx-border-subtle for the rest (material.css:21, 38, 47, 63, 76)
    function edgeColor(name) { return name === "solid" ? Theme.borderStrong : name === "paper" ? Theme.border : Theme.divider }
    ShadowLayers { anchors.fill: parent; radius: root.radius; layers: Theme.shadowLayers(root.material.sheetShadow) }
    Rectangle { // glass / relief: inset 0 1px 0 oklch(1 0 0 / 0.06 | 0.07) (material.css:47, 63)
        visible: root.materialName === "glass" || root.materialName === "relief"
        x: root.radius
        y: root.material.hairline
        height: 1
        width: Math.max(0, root.width - 2 * root.radius)
        color: Qt.rgba(1, 1, 1, root.materialName === "relief" ? 0.07 : 0.06)
    }

    component Rim: Shape {
        id: rim
        property real radius: Theme.shell.sheetRadius
        property color floor: Theme.canvas
        property real hairline: Theme.shell.hairline
        property color edge: Theme.shellMaterial === "solid" ? Theme.borderStrong : Theme.shellMaterial === "paper" ? Theme.border : Theme.divider
        function rr(x, y, w, h, r) {
            r = Math.max(0, Math.min(r, w / 2, h / 2));
            return "M" + (x + r) + "," + y + " H" + (x + w - r) + " A" + r + "," + r + " 0 0 1 " + (x + w) + "," + (y + r)
                 + " V" + (y + h - r) + " A" + r + "," + r + " 0 0 1 " + (x + w - r) + "," + (y + h) + " H" + (x + r)
                 + " A" + r + "," + r + " 0 0 1 " + x + "," + (y + h - r) + " V" + (y + r) + " A" + r + "," + r + " 0 0 1 " + (x + r) + "," + y + " Z ";
        }
        preferredRendererType: Shape.CurveRenderer
        ShapePath { // the corner slivers outside the rounded rect, in the floor's colour
            fillRule: ShapePath.OddEvenFill
            strokeWidth: -1
            strokeColor: "transparent"
            fillColor: rim.floor
            PathSvg { path: rim.rr(0, 0, rim.width, rim.height, 0) + rim.rr(0, 0, rim.width, rim.height, rim.radius) }
        }
        ShapePath { // the edge, half a hairline inside
            strokeWidth: rim.hairline
            strokeColor: rim.edge
            fillColor: "transparent"
            PathSvg { path: rim.rr(rim.hairline / 2, rim.hairline / 2, rim.width - rim.hairline, rim.height - rim.hairline, rim.radius - rim.hairline / 2) }
        }
    }
}
