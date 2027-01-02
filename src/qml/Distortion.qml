// Distortion: displaces what an item draws (shaders/warp.frag, as the item's layer effect): expanding press waves
// that refract the content they pass over, and a bulge that swells its middle. Attach it to any item (`target`,
// default its parent). The layer exists only while a wave runs or the bulge is non-zero, so an idle item is drawn
// as usual, with no offscreen pass; a target that already uses a layer is left alone. Reduced motion and the
// software renderer (no shaders) draw no distortion: the end state is the undistorted item.
//   Distortion { id: warp }                    // inside the item to distort
//   TapHandler { onPressedChanged: pressed ? warp.press(point.position.x, point.position.y) : warp.release() }
//   warp.impulse(x, y, 1)                      // one wave of strength 0-1 (pressure, a beat)
//   Distortion { bulge: level * 0.3 }          // swell with a level (Reactive does this)
// press() / release(): a soft wave on press and, on release, a second one whose strength grows with how long the
// press was held (a tap ripples lightly, a long press hard; a pressure > 0 from a tablet or touch sets it directly).
// Ripple uses it when Theme.rippleStyle is "distort".
import QtQuick

Item {
    id: root
    property Item target: parent
    property real amplitude: 7          // px displacement of a full-strength wave
    property real ringWidth: 14         // px
    property real sheen: 0.6
    property real bulge: 0              // 0-1
    property point bulgeCenter: Qt.point(target ? target.width / 2 : 0, target ? target.height / 2 : 0)
    property real bulgeRadius: target ? Math.max(target.width, target.height) * 0.6 : 0
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown
    readonly property bool allowed: enabled && gpu && !Theme.reducedMotion && target !== null
    readonly property int waves: (s0.running ? 1 : 0) + (s1.running ? 1 : 0) + (s2.running ? 1 : 0)
    readonly property bool active: allowed && (waves > 0 || bulge > 0.001)
    property real _pressT: 0
    property point _pressAt: Qt.point(0, 0)
    property int _next: 0
    width: 0
    height: 0

    // a wave of `strength` (0-1) from (x, y) in the target's coordinates
    function impulse(x, y, strength) {
        if (!allowed)
            return;
        const w = target.width, h = target.height;
        const far = Math.max(Math.hypot(x, y), Math.hypot(w - x, y), Math.hypot(x, h - y), Math.hypot(w - x, h - y));
        const slot = [s0, s1, s2][_next];
        _next = (_next + 1) % 3;
        slot.launch(x, y, far + ringWidth * 2, Math.max(0, Math.min(1, strength)) * amplitude);
    }
    function press(x, y, pressure) {
        _pressT = Date.now();
        _pressAt = Qt.point(x, y);
        impulse(x, y, pressure > 0 ? pressure : 0.3);
    }
    // the release wave: strength from the hold time (0.25 at a tap, 1 at Theme's slow duration x 2) or the pressure
    function release(pressure) {
        if (_pressT === 0)
            return;
        const held = Date.now() - _pressT;
        _pressT = 0;
        impulse(_pressAt.x, _pressAt.y, pressure > 0 ? pressure : strengthFor(held));
    }
    function strengthFor(heldMs) { return 0.25 + 0.75 * Math.min(1, heldMs / Math.max(1, Theme.derived.durSlow * 2)) }

    component Slot: QtObject {
        id: s
        property real cx: 0
        property real cy: 0
        property real r: 0
        property real a: 0
        readonly property bool running: anim.running
        readonly property vector4d v: running ? Qt.vector4d(cx, cy, r, a) : Qt.vector4d(0, 0, 0, 0)
        function launch(x, y, reach, amp) {
            anim.stop();
            cx = x; cy = y;
            grow.to = reach; fade.from = amp;
            anim.start();
        }
        readonly property ParallelAnimation anim: ParallelAnimation {
            NumberAnimation { id: grow; target: s; property: "r"; from: 0; duration: Theme.derived.durRipple * 1.6; easing.type: Easing.OutCubic }
            NumberAnimation { id: fade; target: s; property: "a"; to: 0; duration: Theme.derived.durRipple * 1.6; easing.type: Easing.InQuad }
        }
    }
    Slot { id: s0 }
    Slot { id: s1 }
    Slot { id: s2 }

    // take the target's layer only while distorting, and give it back untouched afterwards
    property bool _owns: false
    onActiveChanged: {
        if (!target)
            return;
        if (active && !target.layer.enabled) {
            target.layer.effect = warp;
            target.layer.enabled = true;
            _owns = true;
        } else if (!active && _owns) {
            target.layer.enabled = false;
            target.layer.effect = null;
            _owns = false;
        }
    }
    Component.onDestruction: if (_owns && target) { target.layer.enabled = false; target.layer.effect = null; }

    Component {
        id: warp
        ShaderEffect {
            property size boxSize: Qt.size(width, height)
            property vector4d w0: s0.v
            property vector4d w1: s1.v
            property vector4d w2: s2.v
            property real ringWidth: root.ringWidth
            property real sheen: root.sheen
            property point bulgeCenter: root.bulgeCenter
            property real bulgeRadius: root.bulgeRadius
            property real bulge: root.bulge
            fragmentShader: "qrc:/qt/qml/HxUi/shaders/warp.frag.qsb"
        }
    }
}
