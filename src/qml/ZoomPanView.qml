// ZoomPanView: zooms and pans one child item (an image, a page, a canvas) inside a clipped viewport.
//   ZoomPanView { anchors.fill: parent; fitMode: "fit"; Image { anchors.fill: parent; source: url } }
// The child fills a canvas of contentWidth x contentHeight (default: the first child's implicit size, e.g. an
// Image's natural size) that is scaled by `zoom`. Wheel zooms at the cursor (wheelZooms: false makes the plain
// wheel pan and Ctrl+wheel zoom), a pinch zooms, drag pans, double click toggles the rest zoom and 100%.
// Keys (when focused): + / - zoom at the centre, 0 back to the rest zoom, 1 for 100%, arrows pan.
// fitMode is the rest zoom: fit (whole content visible) | fill (covers the view) | actual (100%). At rest the
// zoom follows resizes; any zoom or pan leaves rest until fit() / double click. fitUpscale lets fit / fill blow
// small content up past 100%. Content smaller than the view is centred; larger content cannot leave a gap.
// visibleRect: the part of the content on screen, in content coordinates, published when a zoom or pan settles
// (not every animation frame), so a viewer can request sharper tiles for it.
// doubleClickZooms: false leaves double click to the host (e.g. fullscreen); doubleClicked(x, y) fires either way.
// Only user zooms animate: new content (a new image's size) and resizes land on the rest zoom at once, so flipping
// through images never queues animations; animateContentChange: true animates the content change too.
import QtQuick

Item {
    id: root
    default property alias content: canvas.data
    property real contentWidth: canvas.children.length > 0 ? canvas.children[0].implicitWidth : 0
    property real contentHeight: canvas.children.length > 0 ? canvas.children[0].implicitHeight : 0
    property string fitMode: "fit" // fit | fill | actual
    property bool fitUpscale: false
    property real zoom: 1
    property real minZoom: 0.05
    property real maxZoom: 32
    property real zoomStep: 1.25 // per wheel notch and per + / - key
    property bool wheelZooms: true
    property bool interactive: true
    property bool doubleClickZooms: true
    property bool animateContentChange: false
    signal doubleClicked(real x, real y)
    readonly property alias atRest: priv.atRest
    readonly property alias visibleRect: priv.rect
    readonly property real fitZoom: priv.modeZoom("fit")
    readonly property real fillZoom: priv.modeZoom("fill")
    readonly property real restZoom: priv.modeZoom(fitMode)
    readonly property bool panning: drag.pressed || pinch.active

    function zoomTo(z, px, py) { priv.zoomAt(z, px === undefined ? width / 2 : px, py === undefined ? height / 2 : py, true); }
    function zoomIn() { zoomTo(zoom * zoomStep); }
    function zoomOut() { zoomTo(zoom / zoomStep); }
    function actualSize(px, py) { zoomTo(1, px, py); }
    function fit() { priv.rest(); }
    function toggleFit(px, py) {
        if (priv.atRest)
            zoomTo(Math.abs(priv.modeZoom(fitMode) - 1) < 0.001 ? priv.modeZoom("fit") : 1, px, py);
        else
            fit();
    }
    function panBy(dx, dy) { priv.pan(dx, dy); priv.publish(); }

    clip: true
    activeFocusOnTab: true
    implicitWidth: 480
    implicitHeight: 320

    QtObject {
        id: priv
        property bool atRest: true
        property bool setting: false
        property bool mouseFocus: false
        property bool instant: false // bypasses the scale Behavior
        // anchor: content point (cx, cy) shown at view point (vx, vy); canvas x / y follow the animated scale
        property real cx: 0
        property real cy: 0
        property real vx: 0
        property real vy: 0
        property real pinchBase: 1
        property rect rect: Qt.rect(0, 0, 0, 0)

        function clampZoom(z) { return Math.max(root.minZoom, Math.min(root.maxZoom, z)); }
        function modeZoom(mode) {
            if (root.contentWidth <= 0 || root.contentHeight <= 0 || root.width <= 0 || root.height <= 0 || mode === "actual")
                return clampZoom(1);
            const sx = root.width / root.contentWidth, sy = root.height / root.contentHeight;
            const z = mode === "fill" ? Math.max(sx, sy) : Math.min(sx, sy);
            return clampZoom(root.fitUpscale ? z : Math.min(1, z));
        }
        // canvas offset on one axis showing content point c at view point v, at scale s: centred when the content is smaller than the view, else no gap
        function place(v, c, s, view, size) {
            const len = size * s;
            if (len <= view)
                return Math.round((view - len) / 2);
            return Math.round(Math.max(view - len, Math.min(0, v - c * s)));
        }
        function setZoom(z) { setting = true; root.zoom = z; setting = false; }
        function zoomAt(z, px, py, leaveRest) {
            const s = canvas.scale > 0 ? canvas.scale : 1;
            cx = (px - canvas.x) / s;
            cy = (py - canvas.y) / s;
            vx = px;
            vy = py;
            if (leaveRest)
                atRest = false;
            settle(clampZoom(z));
        }
        // set the zoom; publish now, or when the scale animation it starts ends
        function settle(z) {
            const animates = Theme.durFast > 0 && !pinch.active && !instant && Math.abs(canvas.scale - z) > 1e-6;
            setZoom(z);
            if (!animates)
                publish();
        }
        function rest() {
            atRest = true;
            cx = root.contentWidth / 2;
            cy = root.contentHeight / 2;
            vx = root.width / 2;
            vy = root.height / 2;
            settle(modeZoom(root.fitMode)); // not restZoom: its binding may not have caught up yet
        }
        function pan(dx, dy) {
            const s = canvas.scale;
            const nx = place(canvas.x + dx + cx * s, cx, s, root.width, root.contentWidth);
            const ny = place(canvas.y + dy + cy * s, cy, s, root.height, root.contentHeight);
            vx = nx + cx * s;
            vy = ny + cy * s;
            atRest = false;
        }
        // from the target zoom, not the animated scale: the rect where the view comes to rest
        function publish() {
            const s = root.zoom > 0 ? root.zoom : 1;
            const ox = place(vx, cx, s, root.width, root.contentWidth);
            const oy = place(vy, cy, s, root.height, root.contentHeight);
            const x0 = Math.max(0, -ox / s), y0 = Math.max(0, -oy / s);
            const x1 = Math.min(root.contentWidth, (root.width - ox) / s);
            const y1 = Math.min(root.contentHeight, (root.height - oy) / s);
            rect = Qt.rect(x0, y0, Math.max(0, x1 - x0), Math.max(0, y1 - y0));
        }
        function snap(f) {
            instant = true;
            f();
            instant = false;
        }
        function contentChanged() {
            if (root.animateContentChange)
                rest();
            else
                snap(rest);
        }
        function relayout() {
            if (atRest)
                rest();
            else
                publish();
        }
    }

    onZoomChanged: {
        if (priv.setting)
            return;
        priv.zoomAt(zoom, width / 2, height / 2, true); // set from outside: zoom about the centre, clamped
    }
    onWidthChanged: priv.snap(priv.relayout)
    onHeightChanged: priv.snap(priv.relayout)
    onContentWidthChanged: priv.contentChanged()
    onContentHeightChanged: priv.contentChanged()
    onFitModeChanged: priv.rest()
    onFitUpscaleChanged: priv.relayout()
    Component.onCompleted: priv.snap(priv.rest)

    Item {
        id: canvas
        width: root.contentWidth
        height: root.contentHeight
        transformOrigin: Item.TopLeft
        scale: root.zoom
        x: priv.place(priv.vx, priv.cx, scale, root.width, root.contentWidth)
        y: priv.place(priv.vy, priv.cy, scale, root.height, root.contentHeight)
        Behavior on scale {
            enabled: !pinch.active && !priv.instant
            NumberAnimation {
                id: scaleAnim
                duration: Theme.durFast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.easeOut
                onRunningChanged: if (!running) priv.publish()
            }
        }
    }

    MouseArea {
        id: drag
        property real lastX: 0
        property real lastY: 0
        anchors.fill: parent
        enabled: root.interactive
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: pressed ? Qt.ClosedHandCursor
                   : canvas.width * canvas.scale > root.width + 0.5 || canvas.height * canvas.scale > root.height + 0.5
                     ? Qt.OpenHandCursor : Qt.ArrowCursor
        onPressed: mouse => {
            lastX = mouse.x;
            lastY = mouse.y;
            priv.mouseFocus = true;
            root.forceActiveFocus(Qt.MouseFocusReason);
        }
        onPositionChanged: mouse => {
            priv.pan(mouse.x - lastX, mouse.y - lastY);
            lastX = mouse.x;
            lastY = mouse.y;
        }
        onReleased: priv.publish()
        onDoubleClicked: mouse => {
            if (root.doubleClickZooms)
                root.toggleFit(mouse.x, mouse.y);
            root.doubleClicked(mouse.x, mouse.y);
        }
        onWheel: wheel => {
            const zoomWheel = root.wheelZooms || (wheel.modifiers & Qt.ControlModifier);
            if (zoomWheel) {
                const notches = (wheel.angleDelta.y || wheel.angleDelta.x) / 120;
                if (notches !== 0)
                    priv.zoomAt(root.zoom * Math.pow(root.zoomStep, notches), wheel.x, wheel.y, true);
            } else {
                const d = wheel.pixelDelta.x || wheel.pixelDelta.y ? wheel.pixelDelta : Qt.point(wheel.angleDelta.x / 2, wheel.angleDelta.y / 2);
                root.panBy(d.x, d.y);
            }
        }
    }

    PinchHandler {
        id: pinch
        target: null
        enabled: root.interactive
        onActiveChanged: {
            if (active)
                priv.pinchBase = root.zoom;
            else
                priv.publish();
        }
        onActiveScaleChanged: if (active) priv.zoomAt(priv.pinchBase * activeScale, centroid.position.x, centroid.position.y, true)
    }

    onActiveFocusChanged: if (!activeFocus) priv.mouseFocus = false
    Keys.onPressed: event => {
        const step = 48;
        if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) root.zoomIn();
        else if (event.key === Qt.Key_Minus || event.key === Qt.Key_Underscore) root.zoomOut();
        else if (event.key === Qt.Key_0) root.fit();
        else if (event.key === Qt.Key_1) root.actualSize();
        else if (event.key === Qt.Key_Left) root.panBy(step, 0);
        else if (event.key === Qt.Key_Right) root.panBy(-step, 0);
        else if (event.key === Qt.Key_Up) root.panBy(0, step);
        else if (event.key === Qt.Key_Down) root.panBy(0, -step);
        else return;
        event.accepted = true;
    }

    FocusRing {
        anchors.margins: 1
        radius: Theme.radiusSm
        shown: root.activeFocus && !priv.mouseFocus
    }
}
