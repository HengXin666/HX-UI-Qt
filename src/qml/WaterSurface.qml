// WaterSurface: a water surface for the background of any glass pane or card: the pointer drags a wake through it
// and drops (beats, taps) spread rings that reflect and fade (HxWaterField: a CPU height field, ping-pong buffers,
// 60 steps a second only while it moves; calm water draws nothing and stops its clock). Under a GPU scene graph
// with a `backdrop` it refracts the backdrop by the water's slopes (shaders/water.frag); otherwise it lays a
// specular sheen and shadow over whatever is under it, which works on the software renderer too. Reduced motion:
// impulses are ignored, the surface stays calm.
//   Card { WaterSurface { anchors.fill: parent; radius: parent.radius; beat: analyzer.beatPulse } }
//   WaterSurface { id: water; backdrop: cover }   water.drop(x, y, 0.8)
// `beat` (0-1): each rise above 0.5 drops a raindrop at a random spot (strength ∝ the beat). `pointerWake` (true)
// leaves a trail behind a hovering pointer. LiquidSurface / Card take `water: true` and forward `beat`.
import QtQuick

Item {
    id: root
    property Item backdrop: null
    property real radius: 0
    property real refraction: 14
    property real beat: 0
    property bool pointerWake: true
    property real cellSize: 6
    readonly property alias field: field
    readonly property bool running: field.running
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown
    readonly property bool glass: gpu && backdrop !== null
    property bool _beatHigh: false
    clip: true

    function drop(x, y, strength) { field.drop(x, y, strength === undefined ? 1 : strength, cellSize * 2.2) }
    function wake(x, y) { field.wake(x, y) }
    function clear() { field.clear() }
    onBeatChanged: {
        if (beat > 0.5 && !_beatHigh)
            drop(width * (0.1 + 0.8 * Math.random()), height * (0.15 + 0.7 * Math.random()), Math.min(1, beat));
        _beatHigh = beat > 0.5;
    }

    HxWaterField {
        id: field
        anchors.fill: parent
        cellSize: root.cellSize
        output: root.glass ? "height" : "shade"
        highlight: Theme.glassSpecular
        shadow: Theme.glassInnerShadow
        frozen: Theme.reducedMotion
    }
    ShaderEffectSource {
        id: heights
        sourceItem: root.glass ? field : null
        hideSource: root.glass
        visible: false
        live: true
        smooth: true
    }
    ShaderEffectSource {
        id: capture
        sourceItem: root.glass ? root.backdrop : null
        sourceRect: {
            if (!root.glass)
                return Qt.rect(0, 0, 0, 0);
            void (root.x + root.y + root.width + root.height);
            const o = root.mapToItem(root.backdrop, 0, 0);
            return Qt.rect(o.x, o.y, root.width, root.height);
        }
        visible: false
        live: true
    }
    ShaderEffect {
        anchors.fill: parent
        visible: root.glass
        property var heightMap: heights
        property var source: capture
        property size boxSize: Qt.size(width, height)
        property real radius: root.radius
        property real refraction: root.refraction
        property real hasSource: 1
        property point lightDir: Qt.point(-0.5, -0.87)
        property color tint: "transparent"
        property color specColor: Theme.glassSpecular
        fragmentShader: "qrc:/qt/qml/HxUi/shaders/water.frag.qsb"
    }
    HoverHandler {
        id: hover
        enabled: root.pointerWake
        onPointChanged: if (hovered) field.wake(point.position.x, point.position.y)
        onHoveredChanged: if (!hovered) field.lift() // the pointer left: the next wake starts a new trail
    }
}
