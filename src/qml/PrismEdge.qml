// PrismEdge: a chromatic, liquid-metal rim for a rounded rect (shaders/prism.frag): a thin band inside the edge
// whose hue walks round the shape, brightest where it faces the light. `phase` turns the spectrum (bind it to a
// moving thumb's position or velocity and the colours slide as it moves); with `source` the content under the band
// is also split R / G / B by `split` px. Attach it over any shape: anchors.fill the shape, same radius. Without a
// GPU scene graph a hairline in Theme.glassRim stands in. Nothing animates by itself.
//   PrismEdge { anchors.fill: thumb; radius: thumb.radius; phase: thumb.x / 40 }
// Used by SegmentedControl's thumb and ButtonGroup's current button under Theme.prismFx.
import QtQuick

Item {
    id: root
    property real radius: Math.min(width, height) / 2
    property real rimWidth: 1.6
    property real strength: Theme.dark ? 0.85 : 1
    property real phase: 0
    property Item source: null
    property real split: 1.5
    property real lightAngle: -60
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown

    ShaderEffectSource {
        id: capture
        sourceItem: root.gpu && root.source ? root.source : null
        sourceRect: root.source ? Qt.rect(root.mapToItem(root.source, 0, 0).x, root.mapToItem(root.source, 0, 0).y, root.width, root.height) : Qt.rect(0, 0, 0, 0)
        visible: false
        live: true
    }
    ShaderEffect {
        anchors.fill: parent
        visible: root.gpu
        property var source: capture
        property size boxSize: Qt.size(width, height)
        property real radius: root.radius
        property real rimWidth: root.rimWidth
        property real strength: root.strength
        property real phase: root.phase
        property real split: root.split
        property real hasSource: root.source ? 1 : 0
        property point lightDir: Qt.point(Math.cos(root.lightAngle * Math.PI / 180), Math.sin(root.lightAngle * Math.PI / 180))
        fragmentShader: "qrc:/qt/qml/HxUi/shaders/prism.frag.qsb"
    }
    Rectangle {
        anchors.fill: parent
        visible: !root.gpu
        radius: root.radius
        color: "transparent"
        border.width: Theme.hairline
        border.color: Theme.glassRim
    }
}
