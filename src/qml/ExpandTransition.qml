// ExpandTransition: the anchor-origin morph. A small element (a pill, a search field, a toast, a toolbar button)
// grows into a larger surface and folds back into it, as on macOS / iOS: the surface starts at the origin's rect
// and radius and springs to its own geometry while its content fades in late; closing runs it back.
// Two ways to use it:
//  1. As a Popup / Dialog enter and exit (transform mode): the surface is scaled and moved, nothing re-lays out.
//       ExpandTransition { id: morph; origin: searchButton; surface: pop.contentItem.parent }
//       B.Popup { id: pop; enter: morph.enter; exit: morph.exit }
//  2. On an in-place element (geometry mode): bind a background to the morph rect; the layout never sees it.
//       ExpandTransition { id: m; origin: pill; surface: panel; radiusTo: Theme.radiusXl }
//       Item { id: panel; Rectangle { x: m.localX; y: m.localY; width: m.localWidth; height: m.localHeight
//                                     radius: m.radius } Column { opacity: m.contentOpacity } }
//       m.open() / m.close()   (or drive `progress` 0..1 yourself)
// Dialog, CommandPalette and SearchField's suggestions use the first, MorphPill the second. With no origin the
// surface grows from a small rect at its own centre. Springy open (Theme.easeSpring, Theme.durSlow), eased close
// (Theme.durBase); under reduced motion both land at once. Nothing runs at rest.
import QtQuick

Item {
    id: root
    property Item origin: null
    property Item surface: null
    property real progress: 1     // 1 = the surface's own geometry (rest); an in-place morph starts at 0
    property real radiusFrom: origin && origin.radius !== undefined ? origin.radius : (origin ? origin.height / 2 : Theme.radiusLg)
    property real radiusTo: surface && surface.radius !== undefined ? surface.radius : Theme.radiusXl
    property bool spring: true
    property rect from: Qt.rect(0, 0, 0, 0)   // the origin in the surface's parent coordinates (capture())
    readonly property bool running: anim.running
    signal finished(bool isOpen)

    visible: false
    width: 0
    height: 0

    readonly property real sw: surface ? Math.max(1, surface.width) : 1
    readonly property real sh: surface ? Math.max(1, surface.height) : 1
    function lerp(a, b) { return a + (b - a) * progress; }
    // the morphing shape in the surface's own coordinates
    readonly property real localX: lerp(from.x - (surface ? surface.x : 0), 0)
    readonly property real localY: lerp(from.y - (surface ? surface.y : 0), 0)
    readonly property real localWidth: Math.max(0, lerp(from.width, sw))
    readonly property real localHeight: Math.max(0, lerp(from.height, sh))
    readonly property real radius: Math.max(0, lerp(Math.min(radiusFrom, from.height / 2), radiusTo))
    // the surface's content comes in over the second half; the origin fades out over the first third
    readonly property real contentOpacity: Math.max(0, Math.min(1, (progress - 0.4) / 0.5))
    readonly property real originOpacity: 1 - Math.max(0, Math.min(1, progress / 0.3))
    // transform mode: scale then move, set on the surface by capture()
    readonly property list<QtObject> transforms: [sc, tr]
    Scale { id: sc; xScale: root.localWidth / root.sw; yScale: root.localHeight / root.sh }
    Translate { id: tr; x: root.localX; y: root.localY }

    // where the origin is now (call before a run; open() / close() and the transitions do it)
    function capture() {
        if (!surface)
            return;
        if (origin && origin.visible && surface.parent) {
            const p = origin.mapToItem(surface.parent, 0, 0);
            from = Qt.rect(p.x, p.y, origin.width, origin.height);
        } else {
            from = Qt.rect(surface.x + sw * 0.3, surface.y + sh * 0.3, sw * 0.4, sh * 0.4);
        }
    }
    function attach() {
        if (surface && surface.transform !== undefined && surface.transform.length === 0)
            surface.transform = transforms;
    }
    // with no origin, `from` is left as set (an in-place morph may bind it)
    function open() { if (origin) capture(); run(1); }
    function close() { if (origin) capture(); run(0); }
    function run(to) {
        anim.stop();
        anim.to = to;
        anim.duration = to > progress ? Theme.durSlow : Theme.durBase;
        anim.easing.bezierCurve = to > progress && spring ? Theme.easeSpring : Theme.easeOut;
        if (anim.duration <= 0) {
            progress = to;
            finished(to > 0.5);
        } else {
            anim.start();
        }
    }
    NumberAnimation {
        id: anim
        target: root
        property: "progress"
        easing.type: Easing.BezierSpline
        onFinished: root.finished(root.progress > 0.5)
    }

    readonly property Transition enter: Transition {
        SequentialAnimation {
            ScriptAction { script: { root.attach(); root.capture(); root.progress = 0; } }
            ParallelAnimation {
                NumberAnimation { target: root; property: "progress"; from: 0; to: 1; duration: Theme.durSlow
                                  easing.type: Easing.BezierSpline; easing.bezierCurve: root.spring ? Theme.easeSpring : Theme.easeOut }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
            }
        }
    }
    readonly property Transition exit: Transition {
        SequentialAnimation {
            ScriptAction { script: { root.attach(); root.capture(); } }
            ParallelAnimation {
                NumberAnimation { target: root; property: "progress"; to: 0; duration: Theme.durBase
                                  easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeInOut }
                SequentialAnimation {
                    PauseAnimation { duration: Theme.durBase / 2 }
                    NumberAnimation { property: "opacity"; to: 0; duration: Theme.durBase / 2 }
                }
            }
            ScriptAction { script: root.progress = 1 } // at rest the surface keeps its own geometry
        }
    }
}
