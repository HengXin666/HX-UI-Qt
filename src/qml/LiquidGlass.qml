// LiquidGlass: Apple's Liquid Glass material (macOS 26 / iOS 26) for floating controls: a rounded rect or pill
// that lenses the content behind it. Over `backdrop` (an item under the pane, not containing it) a ShaderEffect
// (shaders/liquidglass.frag) blurs, refracts near the rim (displacement by the rounded-rect SDF), adds a faint
// chromatic fringe, tints by the backdrop's luminance (light over dark content, dark over light) and draws a thin
// specular rim lit from lightAngle, with a soft shadow under the pane. Without a backdrop only the tint and the rim
// are drawn (over a compositor-blurred sidebar). Theme.material "solid" (or reduced transparency) falls back to an
// opaque Theme.elevated pane; the software renderer (no shaders) a plain tinted pane. Children sit on the glass. Nothing animates: the backdrop re-renders only when it
// changes (a moving lens re-samples as it moves).
//   LiquidGlass {
//       backdrop: photo                 // a sibling (or any item) drawn under the pane
//       width: 280; height: 44          // radius defaults to a pill (height / 2)
//       refraction: 14; blur: 0.5; specular: 1; lightAngle: -60
//       Row { anchors.centerIn: parent; IconButton { iconName: "bold" } ... }
//   }
import QtQuick
import QtQuick.Effects

Item {
    id: root
    property Item backdrop: null
    property real radius: Math.min(width, height) / 2
    property real refraction: 14        // px the rim pulls the content inward
    property real bezel: Math.min(24, Math.min(width, height) / 2) // px width of the lensing band
    property real blur: 0.5             // 0 sharp .. 1 heavily frosted
    property real dispersion: 0.3       // chromatic fringe in the band, 0-1 (scaled down in the shader)
    property real specular: 1           // rim highlight, 0-1
    property real rimWidth: 1.5
    property real lightAngle: -60       // degrees, 0 = from the right, -90 = from the top
    property color tintDark: Theme.glassLensTint        // over dark content
    property color tintLight: Theme.glassLensTintLight  // over light content
    property bool shadow: true
    property bool fallback: true        // draw the solid / software stand-in (Glass, which has its own, turns it off)
    readonly property bool solid: !Theme.translucentSidebar // material "solid" or reduced transparency
    // the software scene graph has no ShaderEffect: a plain tinted pane with a light rim stands in
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown
    readonly property bool sampling: backdrop !== null && !solid && gpu
    default property alias content: holder.data

    // soft shadow under the pane (static; its source is never shown)
    Rectangle {
        id: shadowShape
        anchors.fill: parent
        radius: root.radius
        color: Theme.glassShadow
        visible: false
        layer.enabled: root.shadow
    }
    MultiEffect {
        anchors.fill: parent
        visible: root.shadow
        source: shadowShape
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: Theme.glassShadow
        shadowBlur: 0.7
        shadowVerticalOffset: 6
        blurMax: 32
        opacity: Theme.dark ? 0.9 : 0.6
    }

    // the part of the backdrop under the pane; re-captured when x/y/size or the backdrop change
    readonly property rect area: {
        if (!sampling)
            return Qt.rect(0, 0, 0, 0);
        void (x + y + width + height + backdrop.x + backdrop.y + (parent ? parent.x + parent.y : 0));
        const o = root.mapToItem(backdrop, 0, 0);
        return Qt.rect(o.x, o.y, width, height);
    }
    ShaderEffectSource {
        id: capture
        sourceItem: root.sampling ? root.backdrop : null
        sourceRect: root.area
        visible: false
        live: true
        recursive: false
        mipmap: true
        smooth: true
    }

    ShaderEffect {
        anchors.fill: parent
        visible: !root.solid && root.gpu
        property var source: capture
        property size boxSize: Qt.size(width, height)
        property real radius: root.radius
        property real refraction: root.refraction
        property real bezel: root.bezel
        property real blurLod: root.blur * 4
        property real dispersion: root.dispersion
        property real rimWidth: root.rimWidth
        property real specular: root.specular
        property real hasSource: root.sampling ? 1 : 0
        property point lightDir: Qt.point(Math.cos(root.lightAngle * Math.PI / 180), Math.sin(root.lightAngle * Math.PI / 180))
        property color tintDark: root.tintDark
        property color tintLight: root.tintLight
        property color specColor: Theme.glassSpecular
        fragmentShader: "qrc:/qt/qml/HxUi/shaders/liquidglass.frag.qsb"
    }
    // solid fallback: an opaque raised pane with a quiet border (software renderer: the glass tint and rim)
    Rectangle {
        anchors.fill: parent
        visible: (root.solid || !root.gpu) && root.fallback
        radius: root.radius
        color: root.solid ? Theme.elevated : Theme.glassTint
        border.width: Theme.hairline
        border.color: root.solid ? Theme.border : Theme.glassRim
    }
    Item { id: holder; anchors.fill: parent }
}
