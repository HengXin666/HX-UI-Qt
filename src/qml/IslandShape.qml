// IslandShape: the one black, borderless shape of a dynamic island (pill, minimal bubble, expanded panel). Width,
// height and radius follow their targets on one critically damped spring (SpringValue): a single stage, no
// overshoot, and a target that changes mid-morph bends the motion round from its current speed instead of
// restarting it. The content is clipped only while the shape morphs, so a settled island draws nothing extra. A
// soft shadow (eight stacked translucent rounded rectangles, no shader) shows only while `shadow` is on, so only
// the expanded island pays for it.
//   IslandShape {
//       targetWidth: expanded ? 420 : 240; targetHeight: expanded ? content.implicitHeight : 36
//       radius: expanded ? 34 : targetHeight / 2; shadow: expanded   // the radius springs with the size
//       Text { anchors.centerIn: parent; text: "0:08"; color: "white" }
//   }
// Design constants (deliberately not Theme tokens: the island is black in both themes, like the hardware it
// imitates): `fill` #000000. `settleTime` is Theme.durSlow x 1.25 (400 ms) (within 1 % of the target by then), so reduced
// motion lands on the end state at once. `curve` [0.2, 0.9, 0.1, 1.05] (ease out, ~5 % overshoot) is kept for a
// companion NumberAnimation beside the shape. Nothing animates unless a target changes.
import QtQuick

Item {
    id: root
    property real targetWidth: 120
    property real targetHeight: 36
    property real radius: targetHeight / 2 // clamped to half the current size while drawing
    property bool shadow: false
    property color fill: "#000000"
    property bool animated: true
    default property alias content: inner.data
    readonly property var curve: [0.2, 0.9, 0.1, 1.05, 1, 1]
    readonly property int settleTime: animated ? Theme.durSlow * 1.25 : 0
    readonly property bool morphing: ws.running || hs.running
    readonly property Item contentItem: inner

    SpringValue { id: ws; target: root.targetWidth; settleTime: root.settleTime }
    SpringValue { id: hs; target: root.targetHeight; settleTime: root.settleTime }
    SpringValue { id: rs; target: root.radius; settleTime: root.settleTime }

    width: ws.value
    height: hs.value

    // soft shadow: eight thin rings, each 3.5 % black, so the stack reads as one smooth falloff, a little lower
    // than the shape (light from above); static once settled, so the software renderer rasterises it once
    Repeater {
        model: root.shadow ? 8 : 0
        Rectangle {
            required property int index
            readonly property real spread: 2 + index * 2.5
            x: -spread
            y: -spread + 4 + index
            width: root.width + 2 * spread
            height: root.height + 2 * spread
            radius: Math.min(bg.radius + spread, height / 2)
            color: Qt.rgba(0, 0, 0, 0.035)
        }
    }
    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Math.min(rs.value, height / 2, width / 2)
        color: root.fill
        Behavior on color { ColorAnimation { duration: Theme.durBase } }
    }
    Item {
        id: inner
        anchors.fill: parent
        clip: root.morphing
    }
}
