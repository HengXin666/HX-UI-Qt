// PageHost: shows one page out of a keyed set of Components and switches between them with a short crossfade and
// a slight rise (Codex-like), without dropping a frame on the click. Use it for any app's sidebar -> content area.
//   PageHost {
//       anchors.fill: parent
//       pages: ({ home: homePage, files: filesPage })   // key -> Component
//       order: ["home", "files"]       // optional: a later key rises from below (right), an earlier drops from above
//       current: nav.currentKey
//   }
//   Component { id: homePage; HomePage { live: host.currentKey === "home" && !host.transitioning } }
// A page not made yet is incubated asynchronously (incubateBudget ms a frame) while the old page stays up; once
// complete it is shown at opacity 0 for a frame (layout, text, shaders are prepared) and only then does the
// transition start, so the animation never runs into a creation stall. The last `cacheSize` pages left stay alive,
// hidden (visible: false, so timers gated on page.visible stop), and come back without a rebuild.
// transitioning is true while pages move: gate heavy work (live charts, particles) on !transitioning. Motion runs on
// render-thread animators (OpacityAnimator, X/YAnimator) over Theme.durBase with Theme.easeOut; reduced motion swaps
// at once. asynchronous: false creates synchronously, and with no motion currentItem is set in the same call that
// changed `current` (screenshots, tests). A Page inside a PageHost skips its own entry animation.
import QtQuick

Item {
    id: root
    property var pages: ({})
    property var order: []
    property string current: ""
    property int cacheSize: 3
    property bool asynchronous: true
    property int axis: Qt.Vertical
    property real distance: Theme.space3
    property int duration: Theme.durBase
    readonly property int dropDelay: duration > 0 && asynchronous ? 2 * duration + 250 : 0
    property int incubateBudget: 6 // ms of page creation per frame while loading (keeps every frame well under 20 ms)
    readonly property Item currentItem: priv.shown ? priv.shown.page : null
    readonly property string currentKey: priv.shown ? priv.shown.key : "" // lags `current` while the new page loads
    readonly property bool loading: priv.pendingKey !== ""
    readonly property bool transitioning: priv.moving > 0 || priv.warming !== null
    readonly property int cachedCount: priv.slots.length // pages alive, the shown one included
    readonly property bool settled: currentKey === current && !loading && !transitioning
    signal switched(string key)

    clip: transitioning
    onCurrentChanged: show(current)
    Component.onCompleted: show(current)
    Component.onDestruction: if (priv.incubator) priv.incubator.forceCompletion()

    function show(key) {
        if (priv.warming && priv.warming.key !== key) { priv.warming.visible = false; priv.warming.opacity = 1; priv.warming = null; }
        if (priv.shown && priv.shown.key === key) { priv.pendingKey = ""; return; }
        const cached = priv.slots.find(s => s.key === key);
        if (cached) { priv.pendingKey = ""; prepare(cached); return; }
        const comp = root.pages[key];
        if (!comp) { priv.pendingKey = ""; return; }
        priv.pendingKey = key;
        if (priv.incubating && priv.incubating.key === key) return; // already on its way
        const slot = slotComponent.createObject(root, { key: key });
        priv.incubating = slot;
        const inc = comp.incubateObject(slot, { width: root.width, height: root.height },
                                        root.asynchronous ? Qt.Asynchronous : Qt.Synchronous);
        priv.incubator = inc;
        if (root.Window.window) root.Window.window.update();
        const done = () => {
            if (inc.status === Component.Loading || inc.status === Component.Null) return;
            if (priv.incubator === inc) { priv.incubator = null; priv.incubating = null; }
            if (inc.status !== Component.Ready) { console.warn("PageHost:", key, "failed"); slot.destroy(); return; }
            slot.page = inc.object;
            inc.object.anchors.fill = slot;
            priv.slots = priv.slots.concat([slot]);
            if (priv.pendingKey === key) prepare(slot);
            else evict();
        };
        if (inc.status === Component.Loading) inc.onStatusChanged = done;
        else done();
    }
    // show the slot at opacity 0 for a frame, so its first sync (and any shader compile) lands before motion starts
    function prepare(slot) {
        priv.pendingKey = "";
        if (root.duration <= 0 || !priv.shown || slot.visible || !root.visible || !root.Window.window
                || !root.Window.window.visible) {
            present(slot);
            return;
        }
        slot.z = 2; slot.opacity = 0; slot.visible = true;
        priv.warming = slot;
        priv.frames = 0;
        warmTimeout.restart();
        root.Window.window.update();
    }
    function present(slot) {
        warmTimeout.stop();
        priv.warming = null;
        const old = priv.shown;
        const a = old ? root.order.indexOf(old.key) : -1, b = root.order.indexOf(slot.key);
        const dir = a >= 0 && b >= 0 && b < a ? -1 : 1;
        priv.shown = slot;
        priv.slots = priv.slots.filter(s => s !== slot).concat([slot]);
        slot.visible = true; slot.z = 1;
        if (old) old.z = 0;
        if (root.duration > 0 && old) { slot.enter(dir); old.leave(dir); }
        else { slot.settle(); if (old) old.park(); }
        evict();
        root.switched(slot.key);
    }
    // keep the shown page plus the last cacheSize others; a page still fading out goes once it is parked. A dropped
    // page is destroyed dropDelay ms later, after the switch has landed, so tearing down a big page never costs a
    // frame of the switch that evicted it
    function evict() {
        const keep = priv.slots.slice(Math.max(0, priv.slots.length - 1 - Math.max(0, root.cacheSize)));
        for (const s of priv.slots)
            if (keep.indexOf(s) < 0 && s !== priv.shown) { if (s.moving) s.drop = true; else s.destroy(root.dropDelay); }
        priv.slots = keep.concat(priv.slots.filter(s => s.drop && keep.indexOf(s) < 0));
    }

    QtObject {
        id: priv
        property var slots: [] // least recently shown first
        property Item shown: null
        property Item warming: null
        property Item incubating: null
        property var incubator: null
        property string pendingKey: ""
        property int moving: 0
        property int frames: 0
    }
    Connections {
        target: priv.warming || priv.incubator ? root.Window.window : null
        // while loading: a budgeted slice of creation each frame; while warming: the frame that syncs the new page,
        // then one that waits for it to have rendered
        function onAfterAnimating() {
            if (priv.incubator) HxUtil.incubateFor(root.incubateBudget);
            if (priv.warming && ++priv.frames >= 3) root.present(priv.warming);
            else if (priv.warming || priv.incubator) root.Window.window.update();
        }
    }
    Timer { id: warmTimeout; interval: 120; onTriggered: if (priv.warming) root.present(priv.warming) }

    Component {
        id: slotComponent
        Item {
            id: slot
            readonly property bool pageHostSlot: true
            readonly property Item host: root // Staged reads asynchronous / settled
            property string key
            property Item page: null
            property bool drop: false
            readonly property bool moving: enterAnim.running || leaveAnim.running
            readonly property real dx: root.axis === Qt.Horizontal ? root.distance : 0
            readonly property real dy: root.axis === Qt.Horizontal ? 0 : root.distance
            width: root.width
            height: root.height
            visible: false
            onMovingChanged: priv.moving += moving ? 1 : -1
            Component.onDestruction: if (moving) priv.moving--

            function enter(dir) { leaveAnim.stop(); enterAnim.dir = dir; enterAnim.restart(); }
            function leave(dir) { enterAnim.stop(); leaveAnim.dir = dir; leaveAnim.restart(); }
            function settle() { enterAnim.stop(); leaveAnim.stop(); x = 0; y = 0; opacity = 1; visible = true; }
            function park() {
                enterAnim.stop(); leaveAnim.stop();
                if (drop) { visible = false; destroy(root.dropDelay); return; }
                if (root.currentItem !== page) { visible = false; x = 0; y = 0; opacity = 1; }
            }

            ParallelAnimation {
                id: enterAnim
                property int dir: 1
                OpacityAnimator { target: slot; from: 0; to: 1; duration: root.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                XAnimator { target: slot; from: slot.dx * enterAnim.dir; to: 0; duration: root.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                YAnimator { target: slot; from: slot.dy * enterAnim.dir; to: 0; duration: root.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
            }
            // the old page fades a little faster and drifts half the distance the other way
            ParallelAnimation {
                id: leaveAnim
                property int dir: 1
                onFinished: slot.park()
                OpacityAnimator { target: slot; to: 0; duration: root.duration * 0.75; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                XAnimator { target: slot; to: -slot.dx * leaveAnim.dir / 2; duration: root.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                YAnimator { target: slot; to: -slot.dy * leaveAnim.dir / 2; duration: root.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
            }
        }
    }
}
