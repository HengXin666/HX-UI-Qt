// MergeGroup: draws up to six capsules / rounded rects as one liquid shape (shaders/merge.frag): their signed
// distance fields are blended with a smooth minimum of `smoothness` px, so shapes that come close grow a bridge and
// fuse, like drops of mercury. Give it `shapes` in its own coordinates; move them (springs) and the union flows.
// Without a GPU scene graph each shape is drawn as a plain rounded Rectangle (no bridge), same fill.
//   MergeGroup {
//       anchors.fill: parent
//       shapes: [ { x: lead.value, y: 3, w: 60, h: 24, r: 12 }, { x: trail.value, y: 3, w: 60, h: 24, r: 12 } ]
//       fill: Theme.pressed; smoothness: 12
//   }
// Used by SegmentedControl (the thumb stretches like a droplet between segments), ToggleSwitch (a liquid knob)
// and ButtonGroup (pressed button and neighbours fuse) under Theme.mergeFx.
import QtQuick

Item {
    id: root
    property var shapes: []            // [{ x, y, w, h, r }], at most 6
    property real smoothness: 10       // px of the smooth union
    property color fill: Theme.pressed
    property color rimColor: Theme.glassRim
    property real rimWidth: 1
    property real prism: 0             // 0-1: chromatic rim (Theme.prismFx)
    property real lightAngle: -60
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown
    readonly property int count: Math.min(6, shapes ? shapes.length : 0)

    function rect(i) {
        if (i >= count)
            return Qt.vector4d(0, 0, 0, 0);
        const s = shapes[i];
        return Qt.vector4d(s.x + s.w / 2, s.y + s.h / 2, Math.max(0, s.w / 2), Math.max(0, s.h / 2));
    }
    function rad(i) { return i < count ? (shapes[i].r !== undefined ? shapes[i].r : Math.min(shapes[i].w, shapes[i].h) / 2) : 0 }
    function pre(c) { return Qt.rgba(c.r * c.a, c.g * c.a, c.b * c.a, c.a) }

    ShaderEffect {
        anchors.fill: parent
        visible: root.gpu && root.count > 0
        property size boxSize: Qt.size(width, height)
        property real count: root.count
        property real smoothness: root.smoothness
        property vector4d r0: root.rect(0)
        property vector4d r1: root.rect(1)
        property vector4d r2: root.rect(2)
        property vector4d r3: root.rect(3)
        property vector4d r4: root.rect(4)
        property vector4d r5: root.rect(5)
        property vector4d rad0: Qt.vector4d(root.rad(0), root.rad(1), root.rad(2), root.rad(3))
        property vector4d rad1: Qt.vector4d(root.rad(4), root.rad(5), 0, 0)
        property color fill: root.pre(root.fill)
        property color rimColor: root.pre(root.rimColor)
        property real rimWidth: root.rimWidth
        property real prism: root.prism
        property point lightDir: Qt.point(Math.cos(root.lightAngle * Math.PI / 180), Math.sin(root.lightAngle * Math.PI / 180))
        fragmentShader: "qrc:/qt/qml/HxUi/shaders/merge.frag.qsb"
    }
    Repeater { // software renderer: the shapes side by side
        model: root.gpu ? 0 : root.count
        Rectangle {
            required property int index
            readonly property var s: root.shapes[index]
            x: s.x; y: s.y; width: s.w; height: s.h
            radius: root.rad(index)
            color: root.fill
        }
    }
}
