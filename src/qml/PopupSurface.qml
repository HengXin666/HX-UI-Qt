// PopupSurface: the background of floating things (menus, tooltips, dialogs, toasts): the elevated fill, a
// hairline edge and a soft shadow. The shadow is a layer effect, rendered once and re-rendered only when the
// surface itself changes size or colour. The software scene graph cannot run layer effects (the surface would
// vanish), so there a few stacked translucent rings stand in for the blur.
//   background: PopupSurface { radius: Theme.radiusLg }
//   elevation: 0 flat | 1 menu, tooltip, toast | 2 dialog
// liquid: true lets Theme.material "liquid" turn it into a LiquidGlass pane refracting the window's content plane
// (LiquidSurface, with LiquidGlass's own shadow); frosted / solid keep the elevated fill.
// Material skins (Theme.skin quiet / multica) bring their popup edge and shadow (HX-UI quiet.css:51-54,
// multica.css:20-24), drawn as ShadowLayers instead of the layer effect; so does a window material
// (Theme.shellMaterial: HX-UI --hx-elevation-float, material.css:148-151; solid: no shadow, the strong edge).
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    property real elevation: 1
    property bool liquid: false
    readonly property bool liquidOn: liquid && glass.liquid
    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software
    radius: Theme.radiusLg
    color: liquidOn ? "transparent" : Theme.elevated
    border.width: liquidOn ? 0 : Theme.hairline
    border.color: Theme.shellMaterial === "solid" ? Theme.borderStrong : Theme.skinValue("popupEdge", Theme.dark ? Theme.borderStrong : Theme.border)
    // null: the layer effect's shadow; a list: these HX-UI layers (the skin's, else the window material's)
    readonly property var skinShadow: elevation > 0 && !liquidOn
        ? (Theme.skinShadow("popupShadow").length > 0 ? Theme.skinShadow("popupShadow")
           : Theme.shellMaterial !== "" ? Theme.shadowLayers(Theme.shell.elevationFloat) : null) : null
    layer.enabled: elevation > 0 && !software && !liquidOn && skinShadow === null
    ShadowLayers { anchors.fill: parent; radius: root.radius; layers: root.skinShadow || [] }
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Theme.shadow
        shadowBlur: root.elevation > 1 ? 1.0 : 0.55
        shadowVerticalOffset: root.elevation > 1 ? 12 : 4
        shadowOpacity: root.elevation > 1 ? 1 : 0.7
        blurMax: root.elevation > 1 ? 48 : 20
        autoPaddingEnabled: true
    }
    Repeater { // software fallback for the blurred shadow
        model: root.software && root.elevation > 0 && !root.liquidOn && root.skinShadow === null ? (root.elevation > 1 ? 6 : 3) : 0
        Rectangle {
            required property int index
            readonly property real spread: 1 + index * (root.elevation > 1 ? 3 : 2)
            z: -1
            x: -spread
            y: -spread + (root.elevation > 1 ? 6 : 2)
            width: root.width + 2 * spread
            height: root.height + 2 * spread
            radius: root.radius + spread
            color: Qt.rgba(Theme.shadow.r, Theme.shadow.g, Theme.shadow.b, Theme.shadow.a * (root.elevation > 1 ? 0.09 : 0.1))
        }
    }
    LiquidSurface {
        id: glass
        z: -1
        anchors.fill: parent
        visible: root.liquid
        radius: root.radius
        capsule: false
        shadow: root.elevation > 0
        panel: true
    }
}
