// LiquidSurface: the surface of an in-window control group that follows Theme.material. Under "liquid" it is a
// LiquidGlass capsule that refracts what is behind it (`backdrop`, else the window's content plane
// AppWindow.liquidBackdrop when the surface floats over it rather than inside it): the lens and LiquidGlass's own soft
// specular, no added glow band or rim line (Codex-flat); under "frosted" / "solid" it is the flat `color` fill with
// an optional `borderColor` hairline. Put it first, behind the control's content. Title bars and tabs never use it.
//   LiquidSurface { anchors.fill: parent; radius: Theme.radiusMd; color: Theme.hover }            // a segmented track
//   LiquidSurface { anchors.fill: parent; radius: 14; color: Theme.card; borderColor: Theme.border; backdrop: list }
// `capsule` (true) rounds the liquid surface to a pill; `shadow` casts LiquidGlass's soft shadow (floating things);
// `panel` lays Theme.glassPanel over the glass so text on a floating panel (palette, toast) stays legible.
// `water: true` (opt-in) puts a WaterSurface on the surface: under the liquid material it bends the glass (blur,
// tint and all) by the water's slopes; otherwise a sheen over the flat fill. `beat` drops raindrops; drop(x, y, s) adds one.
//   LiquidSurface { anchors.fill: parent; radius: 18; water: true; beat: analyzer.beatPulse }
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
    property bool water: false
    property real beat: 0
    readonly property Item waterSurface: waterLoader.item
    function drop(x, y, strength) { if (waterLoader.item) waterLoader.item.drop(x, y, strength); }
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
        id: lens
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
    Loader {
        id: waterLoader
        anchors.fill: parent
        active: root.water
        sourceComponent: WaterSurface {
            radius: root.liquid ? root.liquidRadius : root.radius
            beat: root.beat
            backdrop: root.liquid ? lens : null // the water bends the glass itself (its blur and tint included)
        }
    }
}
