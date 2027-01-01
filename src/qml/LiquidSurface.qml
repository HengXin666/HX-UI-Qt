// LiquidSurface: the surface of an in-window control group that follows Theme.material. Under "liquid" it is a
// LiquidGlass capsule that refracts what is behind it (`backdrop`, else the window's content plane
// AppWindow.liquidBackdrop when the surface floats over it rather than inside it), with a soft luminous band along
// its top and an inner shadow at its lower rim; under "frosted" / "solid" it is the flat `color` fill with an
// optional `borderColor` hairline, exactly what the control drew before. Put it first, behind the control's content.
//   LiquidSurface { anchors.fill: parent; radius: Theme.radiusMd; color: Theme.hover }            // a segmented track
//   LiquidSurface { anchors.fill: parent; radius: 14; color: Theme.card; borderColor: Theme.border; backdrop: list }
// `capsule` (true) rounds the liquid surface to a pill; `shadow` casts LiquidGlass's soft shadow (floating things);
// `panel` lays Theme.glassPanel over the glass so text on a floating panel (palette, toast) stays legible.
import QtQuick
import QtQuick.Window

Item {
    id: root
    property real radius: 0
    property color color: "transparent"
    property color borderColor: "transparent"
    property Item backdrop: null
    property bool capsule: true
    property bool shadow: false
    property bool panel: false
    property real refraction: 10
    readonly property bool liquid: Theme.material === "liquid" && Theme.translucentSidebar
    readonly property real liquidRadius: capsule ? Math.min(width, height) / 2 : radius
    // the window's content plane, unless the surface sits inside it (a capture of its own ancestor would loop)
    readonly property Item planeBackdrop: {
        const w = Window.window;
        const plane = w && w.liquidBackdrop !== undefined ? w.liquidBackdrop : null;
        for (let p = root.parent; p && plane; p = p.parent)
            if (p === plane)
                return null;
        return plane;
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.liquid
        radius: root.radius
        color: root.color
        border.width: root.borderColor.a > 0 ? 1 : 0
        border.color: root.borderColor
    }
    LiquidGlass {
        anchors.fill: parent
        visible: root.liquid
        radius: root.liquidRadius
        backdrop: root.liquid ? (root.backdrop ? root.backdrop : root.planeBackdrop) : null
        shadow: root.shadow
        refraction: root.refraction
        bezel: Math.min(16, Math.min(root.width, root.height) / 2)
        blur: 0.35
    }
    Rectangle {
        anchors.fill: parent
        visible: root.liquid && root.panel
        radius: root.liquidRadius
        color: Theme.glassPanel
    }
    Rectangle { // the luminous band along the top
        anchors.fill: parent
        visible: root.liquid
        radius: root.liquidRadius
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.glassGlow }
            GradientStop { position: 0.5; color: "transparent" }
        }
    }
    Rectangle { // the inner shadow at the lower rim: the capsule's thickness
        anchors.fill: parent
        visible: root.liquid
        radius: root.liquidRadius
        gradient: Gradient {
            GradientStop { position: 0.6; color: "transparent" }
            GradientStop { position: 1; color: Theme.glassInnerShadow }
        }
    }
}
