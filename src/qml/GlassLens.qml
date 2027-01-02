// GlassLens: a glass lens that magnifies and refracts the part of `source` it sits over (shaders/lens.frag):
// content magnified about the centre, pulled inward at the rim, split R / G / B there (dispersion), over a glass
// tint with a thin specular rim. `source` is any item that is not an ancestor of the lens (usually a sibling: the
// row of labels a tab / segment lens slides over, the track under a slider knob, a sidebar's list). The captured
// rect follows the lens as it moves. Without a GPU scene graph (software renderer) or a source, a plain tinted
// capsule with a hairline rim stands in, so a control keeps its selection. Nothing animates by itself.
// `moving`: magnification, rim refraction and dispersion apply only while it is true (a control binds its slide); at rest the lens
// shows what is under it 1:1 at device resolution, so a label under a resting lens is one crisp copy.
//   GlassLens { source: labelsRow; x: spring.value; width: 80; height: 28; magnification: 1.2 }
//   GlassLens { source: track; width: 28; height: 28; radius: 14; magnification: 1.6; dispersion: 2 }
// Used by SegmentedControl, TabBar (lens: true), Slider and Sidebar's selection under Theme.lensFx.
import QtQuick
import QtQuick.Window

Item {
    id: root
    property Item source: null
    property real radius: Math.min(width, height) / 2
    property real magnification: 1.2
    property bool moving: true
    property real refraction: 6
    property real bezel: Math.min(10, Math.min(width, height) / 2)
    property real dispersion: Theme.prismFx ? 1.5 : 0
    property real specular: 0.8
    property real lightAngle: -60
    property color tint: Theme.pressed   // the glass body: the flat thumb's own fill
    property color rimColor: Theme.glassSpecular
    readonly property real dpr: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown
    readonly property bool sampling: source !== null && gpu && visible && width > 0 && height > 0
    // the part of the source under the lens, re-mapped whenever the lens or the source moves
    readonly property rect area: {
        if (!sampling)
            return Qt.rect(0, 0, 0, 0);
        void (x + y + width + height + source.x + source.y + (parent ? parent.x + parent.y : 0));
        const o = root.mapToItem(source, 0, 0);
        return Qt.rect(o.x, o.y, width, height);
    }

    ShaderEffectSource {
        id: capture
        sourceItem: root.sampling ? root.source : null
        sourceRect: root.area
        visible: false
        live: true
        smooth: true
        // device pixels: a logical-size capture is upscaled on a 1.5-2x screen and blurs the text under the lens
        textureSize: Qt.size(Math.ceil(root.width * root.dpr), Math.ceil(root.height * root.dpr))
    }
    ShaderEffect {
        anchors.fill: parent
        visible: root.gpu
        property var source: capture
        property size boxSize: Qt.size(width, height)
        property real radius: root.radius
        property real magnification: root.moving ? root.magnification : 1
        property real refraction: root.moving ? root.refraction : 0
        property real bezel: root.bezel
        property real dispersion: root.moving ? root.dispersion : 0
        property real specular: root.specular
        property real hasSource: root.sampling ? 1 : 0
        property point lightDir: Qt.point(Math.cos(root.lightAngle * Math.PI / 180), Math.sin(root.lightAngle * Math.PI / 180))
        property color tint: Qt.rgba(root.tint.r * root.tint.a, root.tint.g * root.tint.a, root.tint.b * root.tint.a, root.tint.a)
        property color specColor: root.rimColor
        fragmentShader: "qrc:/qt/qml/HxUi/shaders/lens.frag.qsb"
    }
    Rectangle { // software renderer: the tinted capsule and a hairline rim
        anchors.fill: parent
        visible: !root.gpu
        radius: root.radius
        color: root.tint
        border.width: Theme.hairline
        border.color: Theme.glassRim
    }
}
