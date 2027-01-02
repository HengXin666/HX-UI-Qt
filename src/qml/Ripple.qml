// Ripple: press ink. On press a soft disc grows from the pointer until it covers the whole control (radius = the
// distance to the farthest corner), clipped to the control's rounded shape; on release it fades out. Rapid presses
// stack several waves. A keyboard press (Space / Enter) starts from the centre. Under reduced motion the wave lands
// on its end state (the whole control inked while held, gone on release), so a mis-detected setting never hides
// it. Nothing runs while idle: a wave exists only from press until its fade ends, then it is destroyed.
// Peak ink: 0.16 on neutral fills, ~0.18 of the foreground on solid fills. It draws over the control's hover /
// pressed fill (put it inside that background, after it), under the label.
//   AbstractButton-based control: put it in the background, under the content, and hand it the control
//     background: Rectangle { radius: Theme.radiusMd; Ripple { anchors.fill: parent; radius: parent.radius; control: root } }
//   Solid fill: contrasting ink      Ripple { control: root; color: Theme.primaryForeground; strength: 0.16 }
//   MouseArea / TapHandler row:      Ripple { id: rip; anchors.fill: parent }
//     MouseArea { onPressed: m => rip.press(m.x, m.y); onReleased: rip.release(); onCanceled: rip.release() }
//   Knob halo (ToggleSwitch, CheckBox): a square around the knob, always from its centre
//     Ripple { width: 28; height: 28; anchors.centerIn: knob; radius: width / 2; centered: true; control: root }
//   Sidebar / TitleBar buttons: the same one-liner as an AbstractButton, inside their hover background.
// mode "distort" (Theme.rippleStyle under the liquid material, or per control) adds a refracting wave (Distortion)
// over the control: a light wave on press, a stronger one on release the longer it was held (a pressure > 0 from
// press(x, y, pressure) sets it directly); the ink disc stays, at half strength. "ink" (default): the disc only.
//   Ripple { control: root; mode: "distort" }            // one control opts in whatever the theme says
import QtQuick

Item {
    objectName: "ripple"
    id: root
    // the AbstractButton whose pressed / pressX / pressY drive the ripple (optional: call press() / release())
    property Item control: null
    // corner radius of the clip (the control's background radius); width / 2 for a circle
    property real radius: 0
    // ink of the wave: text ink on neutral fills, the fill's foreground on solid fills
    property color color: Theme.textPrimary
    // peak opacity of a wave
    property real strength: 0.16
    // always start from the centre (knob halos, icon buttons)
    property bool centered: false
    // false: no waves (e.g. a disabled or non-clickable row)
    property bool active: true
    // ink | distort (see above); the distorted item is `distortTarget`: the control, else the ripple's parent
    property string mode: Theme.rippleStyle
    property Item distortTarget: control ? control : parent
    readonly property bool distorting: warp.active
    readonly property int waves: waveLayer.children.length

    readonly property bool _pressed: control !== null && control.pressed === true
    on_PressedChanged: {
        if (_pressed) {
            const p = mapFromItem(control, control.pressX, control.pressY);
            press(p.x, p.y);
        } else {
            release();
        }
    }

    // start a wave at (x, y) in this item's coordinates
    function press(x, y, pressure) {
        if (!active || width <= 0 || height <= 0)
            return;
        release(); // a new press ends the wave of the previous one
        if (mode === "distort" && distortTarget) {
            const q = mapToItem(distortTarget, x, y);
            warp.press(q.x, q.y, pressure || 0);
        }
        const cx = centered ? width / 2 : Math.max(0, Math.min(width, x));
        const cy = centered ? height / 2 : Math.max(0, Math.min(height, y));
        const far = centered ? Math.min(width, height) / 2
            : Math.max(Math.hypot(cx, cy), Math.hypot(width - cx, cy), Math.hypot(cx, height - cy), Math.hypot(width - cx, height - cy));
        const kids = waveLayer.children;
        if (kids.length >= 6)
            kids[0].finish();
        wave.createObject(waveLayer, { center: Qt.point(cx, cy), target: far });
    }
    // fade the held wave out
    function release(pressure) {
        warp.release(pressure || 0);
        const kids = waveLayer.children;
        for (let i = 0; i < kids.length; ++i)
            if (kids[i].held)
                kids[i].finish();
    }
    // a press and release in one (keyboard activation, programmatic clicks)
    function pulse(x, y) {
        press(x === undefined ? width / 2 : x, y === undefined ? height / 2 : y);
        release();
    }

    // not "layer": inside the wave that name is the wave's own Item.layer group, and the wave came out 0 x 0
    Item { id: waveLayer; anchors.fill: parent }
    Distortion { id: warp; target: root.mode === "distort" ? root.distortTarget : null }

    Component {
        id: wave
        RippleWave {
            id: w
            property real target: 0
            property bool held: true
            width: waveLayer.width
            height: waveLayer.height
            rippleRadius: target * 0.12
            cornerRadius: root.radius
            ink: root.color

            function finish() {
                if (!held)
                    return;
                held = false;
                fadeIn.stop();
                fadeOut.start();
            }

            Component.onCompleted: { grow.start(); fadeIn.start(); }

            NumberAnimation {
                id: grow
                target: w; property: "rippleRadius"; to: w.target
                duration: Theme.durRipple
                easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOutCubic
            }
            NumberAnimation {
                id: fadeIn
                target: w; property: "alpha"; to: root.mode === "distort" ? root.strength / 2 : root.strength
                duration: Theme.durFast * 0.6
            }
            NumberAnimation {
                id: fadeOut
                target: w; property: "alpha"; to: 0
                duration: Theme.durSlow
                easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOutCubic
                onFinished: { grow.stop(); w.destroy(); }
            }
        }
    }
}
