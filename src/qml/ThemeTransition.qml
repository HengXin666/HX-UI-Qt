// ThemeTransition: switches the theme as a circular wave instead of a flash. It freezes the current frame,
// applies the change underneath, then opens a circle from the click point in the frozen frame until it uncovers the
// whole window (Theme.durReveal, ease-out). Under reduced motion the frozen frame cross-fades away
// (Theme.durCrossFade); crossFade(change) does that for any restyling change (preset, material). While the change
// runs Theme.restyling is on, so every per-item colour Behavior lands at once under the frozen frame. Place one
// anywhere in the window; it lays itself over the window's content while running and is idle (and invisible) otherwise. Pointer input passes through.
//   ThemeTransition { id: themeFx }
//   IconButton { iconName: "moon"; onClicked: { const p = mapToItem(null, width / 2, height / 2); themeFx.toggle(p.x, p.y) } }
//   Shortcut { sequences: ["Ctrl+Shift+L"]; onActivated: themeFx.toggle() }           // from the window centre
//   themeFx.run(x, y, () => Theme.engine.applyPreset("Paper"))                         // any restyling change
//   themeFx.crossFade(() => Theme.engine.setPrimitive("dark", "material", "liquid"))  // a cross-fade instead
// x / y are window coordinates (mapToItem(null, ...)); omitted = the window centre.
import QtQuick
import QtQuick.Window

Item {
    id: root
    // the item the wave covers: the window's content
    property Item host: Window.window ? Window.window.contentItem : null
    readonly property bool running: anim.running || fade.running
    signal finished()

    property real _far: 0

    function toggle(x, y) {
        run(x, y, () => Theme.mode = Theme.dark ? "light" : "dark");
    }

    // any restyling change (preset, material, a primitive) as one cross-fade of the frozen frame
    function crossFade(change) { _start(undefined, undefined, change, true); }

    function run(x, y, change) { _start(x, y, change, Theme.reducedMotion); }

    // the change runs with Theme.restyling on: every Behavior lands at once under the frozen frame, so the switch costs
    // one binding pass instead of hundreds of colour animations running beside the wave
    function _apply(change) {
        Theme.restyling = true;
        try { change(); } finally { Theme.restyling = false; }
    }

    function _start(x, y, change, fadeOnly) {
        const win = Window.window;
        anim.stop();
        fade.stop();
        cover.visible = false;
        if (!host || !win || !still.capture(win)) {
            _apply(change);
            return;
        }
        const w = host.width, h = host.height;
        const cx = x === undefined ? w / 2 : Math.max(0, Math.min(w, x));
        const cy = y === undefined ? h / 2 : Math.max(0, Math.min(h, y));
        _far = Math.max(Math.hypot(cx, cy), Math.hypot(w - cx, cy), Math.hypot(cx, h - cy), Math.hypot(w - cx, h - cy));
        still.center = Qt.point(cx, cy);
        cover.parent = host;
        cover.z = 1e6;
        cover.opacity = 1;
        const gpu = GraphicsInfo.api !== GraphicsInfo.Software && GraphicsInfo.api !== GraphicsInfo.Unknown;
        cover.useShader = gpu && !fadeOnly;
        still.revealRadius = fadeOnly || cover.useShader ? -1 : 0;
        shader.revealRadius = 0;
        cover.visible = true;
        _apply(change); // the frozen frame hides it until the wave opens
        if (fadeOnly)
            fade.start();
        else
            anim.start();
    }

    function _done() {
        cover.visible = false;
        still.clear();
        still.revealRadius = -1;
        cover.parent = root;
        finished();
    }

    Item {
        id: cover
        property bool useShader: false
        visible: false
        width: parent ? parent.width : 0
        height: parent ? parent.height : 0

        // the frozen frame: painted with the hole on the software backend, the shader's texture under RHI
        RevealImage {
            id: still
            anchors.fill: parent
        }
        ShaderEffectSource {
            id: tex
            anchors.fill: parent
            sourceItem: cover.useShader ? still : null
            hideSource: true
            visible: false
        }
        ShaderEffect {
            id: shader
            anchors.fill: parent
            visible: cover.useShader
            property variant source: tex
            property vector2d boxSize: Qt.vector2d(width, height)
            property vector2d center: Qt.vector2d(still.center.x, still.center.y)
            property real revealRadius: 0
            fragmentShader: visible ? "qrc:/qt/qml/HxUi/shaders/reveal.frag.qsb" : ""
        }
    }

    NumberAnimation {
        id: anim
        target: cover.useShader ? shader : still
        property: "revealRadius"
        from: 0
        to: root._far + 2
        duration: Theme.durReveal
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.easeOutCubic
        onFinished: root._done()
    }
    NumberAnimation {
        id: fade
        target: cover
        property: "opacity"
        from: 1
        to: 0
        duration: Theme.durCrossFade
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.easeOutCubic
        onFinished: root._done()
    }
}
