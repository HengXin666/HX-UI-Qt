// Glass: the sidebar material, a pane that lets the desktop through blurred, saturated and tinted (vibrancy).
// Theme.material decides its look: "frosted" is flat Apple vibrancy (blurred backdrop + tint, no rim, outline or
// highlight line); "liquid" is a much lighter tint with a soft luminous band along the top and leading edge, an
// inner glow, and a soft inner shadow at the trailing and bottom rim that gives the pane thickness (gradients,
// no 1 px lines, so it reads the same in the software renderer); the opaque tier keeps a quiet rim.
// Tiers (tier reads which one is on):
//   "blur"      compositorBlur: the window leaves this region unpainted and the compositor (KWin through
//               HxBackdropBlur) blurs the desktop behind it; Glass adds the tint and the rim only.
//   "wallpaper" otherwise, with a wallpaper (HxWallpaper.path, or a demo image): HxGlassBackdrop paints the part
//               of the wallpaper under the pane, heavily blurred and saturated (cached, no per-frame work), then
//               the tint and the rim. Follows window moves (throttled) when wallpaperRect is empty (= the screen).
//   Theme.material "liquid" (floating panes only) adds Liquid Glass over either tier: a LiquidGlass layer that refracts the wallpaper
//               backdrop near the rim (wallpaper tier) or draws only its specular rim (blur tier: KWin blurs).
//   "opaque"    no wallpaper, or Theme.translucentSidebar off (reduced transparency, high contrast): solid
//               Theme.sidebarSolid with a quiet rim.
//   Glass { anchors.fill: parent; radius: 14; floating: true }                  // inset pane with a soft shadow
//   Glass { anchors.fill: parent; radius: 12; roundRight: false }               // full-height column
//   Glass { compositorBlur: win.vibrancy; wallpaper: "qrc:/demo.png"; wallpaperRect: Qt.rect(0, 0, w, h) }
// Tier "blur" and "wallpaper" adapted from the tiering in liquid-glass-linux (MIT) and qtacrylicmaterial (MIT).
import QtQuick
import QtQuick.Effects

Item {
    id: root
    property real radius: Theme.radius2xl
    property bool roundLeft: true
    property bool roundRight: true
    property bool floating: false // casts a soft shadow onto the content plane and draws the full rim
    property bool compositorBlur: false
    property bool interacting: false // a window move / resize: KWin may drop its blur, so the blur tier turns solid
    property string wallpaper: HxWallpaper.path
    property rect wallpaperRect: Qt.rect(0, 0, 0, 0) // window coordinates; empty = the window's screen
    property real saturation: 1.15
    property bool rim: true
    readonly property string tier: !Theme.translucentSidebar ? "opaque" : compositorBlur ? "blur"
                                 : wallpaper !== "" && backdrop.ready ? "wallpaper" : "opaque"
    readonly property Item backdropItem: backdrop
    readonly property real rl: roundLeft ? radius : 0
    readonly property real rr: roundRight ? radius : 0
    // liquid: the glow bands, inner shadow and lensing belong to a floating pane; a full-height column stays flat (the
    // compositor's real blur shows through; painted bands over it read as a fake gradient and a raised card)
    readonly property bool liquid: Theme.material === "liquid" && tier !== "opaque" && floating
    readonly property bool flat: tier !== "opaque" && !liquid // frosted vibrancy: tint only

    component Shape4: Rectangle {
        topLeftRadius: root.rl
        bottomLeftRadius: root.rl
        topRightRadius: root.rr
        bottomRightRadius: root.rr
        antialiasing: true
    }

    // soft shadow onto the content plane (floating only); its source is never shown
    Shape4 {
        id: shadowShape
        anchors.fill: parent
        color: Theme.glassShadow
        visible: false
        layer.enabled: root.floating
    }
    MultiEffect {
        anchors.fill: parent
        visible: root.floating
        source: shadowShape
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: Theme.glassShadow
        shadowBlur: 0.8
        shadowVerticalOffset: 4
        blurMax: 32
        opacity: Theme.dark ? 1 : 0.9
    }

    HxGlassBackdrop {
        id: backdrop
        anchors.fill: parent
        visible: root.tier === "wallpaper"
        source: Theme.translucentSidebar && !root.compositorBlur ? root.wallpaper : ""
        sceneRect: root.wallpaperRect
        radius: root.radius
        roundLeft: root.roundLeft
        roundRight: root.roundRight
        saturation: root.saturation
    }
    // liquid: lensing of the backdrop and a specular rim (square sides are pushed out of the clip)
    Item {
        anchors.fill: parent
        clip: !root.roundLeft || !root.roundRight
        visible: root.liquid
        LiquidGlass {
            x: root.roundLeft ? 0 : -root.radius
            width: parent.width + (root.roundLeft ? 0 : root.radius) + (root.roundRight ? 0 : root.radius)
            height: parent.height
            radius: root.radius
            backdrop: root.tier === "wallpaper" && parent.visible ? root.backdropItem : null
            shadow: false
            fallback: false
            refraction: 18
            bezel: 22
            blur: 0
            specular: 0.35 // the glow bands below carry the light; no bright 1 px line
            tintDark: "transparent"
            tintLight: "transparent"
        }
    }
    // tint: the material's colour over the backdrop (opaque in the opaque tier)
    Shape4 {
        anchors.fill: parent
        color: root.tier === "opaque" || (root.interacting && root.tier === "blur") ? Theme.sidebarSolid : Theme.glassTint
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
    }
    // liquid: luminous band along the top and the leading edge, an inner glow, and the inner shadow at the rim
    Shape4 {
        visible: root.liquid
        width: parent.width
        height: Math.min(parent.height * 0.24, 180)
        bottomLeftRadius: 0
        bottomRightRadius: 0
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.glassGlow }
            GradientStop { position: 0.45; color: Qt.rgba(Theme.glassGlow.r, Theme.glassGlow.g, Theme.glassGlow.b, Theme.glassGlow.a * 0.35) }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    Shape4 {
        visible: root.liquid
        width: Math.min(parent.width * 0.18, 40)
        height: parent.height
        topRightRadius: 0
        bottomRightRadius: 0
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.glassGlow }
            GradientStop { position: 1; color: "transparent" }
        }
    }
    Shape4 { // inner glow: the whole pane a touch lighter towards its middle-top
        visible: root.liquid
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.glassHighlight }
            GradientStop { position: 0.6; color: "transparent" }
        }
    }
    Shape4 {
        visible: root.liquid
        anchors.right: parent.right
        width: Math.min(parent.width * 0.08, 16)
        height: parent.height
        topLeftRadius: 0
        bottomLeftRadius: 0
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Theme.glassInnerShadow }
        }
    }
    Shape4 {
        visible: root.liquid
        anchors.bottom: parent.bottom
        width: parent.width
        height: Math.min(parent.height * 0.06, 22)
        topLeftRadius: 0
        topRightRadius: 0
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Theme.glassInnerShadow }
        }
    }
    // rim: the opaque tier's quiet ring (no rim on translucent glass)
    Shape4 {
        visible: root.rim && root.tier === "opaque"
        anchors.fill: parent
        color: "transparent"
        border.width: Theme.hairline
        border.color: Theme.divider
    }
    // faint dark hairline just outside, so the pane reads against a light content plane
    Shape4 {
        visible: root.rim && root.floating && root.tier === "opaque"
        anchors.fill: parent
        anchors.margins: -Theme.hairline
        color: "transparent"
        border.width: Theme.hairline
        border.color: Theme.glassEdge
        topLeftRadius: root.rl + Theme.hairline
        bottomLeftRadius: root.rl + Theme.hairline
        topRightRadius: root.rr + Theme.hairline
        bottomRightRadius: root.rr + Theme.hairline
    }
}
