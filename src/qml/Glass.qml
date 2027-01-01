// Glass: the sidebar material, a pane that lets the desktop through blurred, saturated and tinted (vibrancy),
// with a specular rim, an inner top highlight and a faint dark hairline outside, like macOS 26 glass.
// Tiers (tier reads which one is on):
//   "blur"      compositorBlur: the window leaves this region unpainted and the compositor (KWin through
//               HxBackdropBlur) blurs the desktop behind it; Glass adds the tint and the rim only.
//   "wallpaper" otherwise, with a wallpaper (HxWallpaper.path, or a demo image): HxGlassBackdrop paints the part
//               of the wallpaper under the pane, heavily blurred and saturated (cached, no per-frame work), then
//               the tint and the rim. Follows window moves (throttled) when wallpaperRect is empty (= the screen).
//   Theme.material "liquid" adds Liquid Glass over either tier: a LiquidGlass layer that refracts the wallpaper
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
    property string wallpaper: HxWallpaper.path
    property rect wallpaperRect: Qt.rect(0, 0, 0, 0) // window coordinates; empty = the window's screen
    property real saturation: 1.15
    property bool rim: true
    readonly property string tier: !Theme.translucentSidebar ? "opaque" : compositorBlur ? "blur"
                                 : wallpaper !== "" && backdrop.ready ? "wallpaper" : "opaque"
    readonly property Item backdropItem: backdrop
    readonly property real rl: roundLeft ? radius : 0
    readonly property real rr: roundRight ? radius : 0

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
        visible: Theme.material === "liquid" && root.tier !== "opaque"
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
            tintDark: "transparent"
            tintLight: "transparent"
        }
    }
    // tint: the material's colour over the backdrop (opaque in the opaque tier)
    Shape4 {
        anchors.fill: parent
        color: root.tier === "opaque" ? Theme.sidebarSolid : Theme.glassTint
    }
    // inner top highlight: light falling on the upper part of the pane
    Shape4 {
        anchors.fill: parent
        visible: root.tier !== "opaque" && root.rim
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.glassHighlight }
            GradientStop { position: 0.35; color: "transparent" }
        }
    }
    // rim: a base ring all round, brighter along the top edge and corners (specular)
    Shape4 {
        visible: root.rim
        anchors.fill: parent
        color: "transparent"
        border.width: Theme.hairline
        border.color: root.tier === "opaque" ? Theme.divider : Theme.glassRimSoft
    }
    Item {
        visible: root.rim && root.tier !== "opaque"
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.min(parent.height, Math.max(root.radius * 2, 24))
        clip: true
        Shape4 {
            width: root.width
            height: root.height
            color: "transparent"
            border.width: Theme.hairline
            border.color: Theme.glassRim
        }
    }
    // faint dark hairline just outside, so the pane reads against a light content plane
    Shape4 {
        visible: root.rim && root.floating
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
