// AutoHideOverlay: fills its parent and fades its content out after `timeout` ms without mouse movement over
// it (a player's controls over video); a move, or a key press while focus is inside, brings it back.
//   AutoHideOverlay { hold: !player.playing || bar.menuOpen
//                     MediaControlBar { id: bar; anchors.bottom: parent.bottom; ... } }
// hideCursor also hides the mouse cursor while hidden. The content stays shown while the pointer is over it,
// while `hold` is true, and while `active` is false (no auto hide at all). Call wake() from the host's own
// key handler to show it on a key press elsewhere. Fades run on the render thread (OpacityAnimator,
// Theme.durBase); the hidden content is not visible (takes no input), and the timer runs only while shown.
import QtQuick

FocusScope {
    id: root
    default property alias content: stage.data
    property int timeout: 2500
    property bool hideCursor: true
    property bool hold: false
    property bool active: true
    readonly property bool shown: priv.shown || !active || hold
    readonly property bool contentHovered: priv.overContent

    function wake() {
        priv.shown = true;
        if (idle.running)
            idle.restart(); // otherwise the binding starts it once shown
    }
    function hide() {
        if (active && !hold && !priv.overContent)
            priv.shown = false;
    }

    anchors.fill: parent

    QtObject {
        id: priv
        property bool shown: true
        // pointer over a visible child of the content (not over empty overlay space)
        readonly property bool overContent: {
            if (!pointer.hovered || !root.shown)
                return false;
            const p = pointer.point.position;
            for (let i = 0; i < stage.children.length; ++i) {
                const c = stage.children[i];
                if (c.visible && p.x >= c.x && p.x < c.x + c.width && p.y >= c.y && p.y < c.y + c.height)
                    return true;
            }
            return false;
        }
    }

    HoverHandler {
        id: pointer
        cursorShape: root.hideCursor && !root.shown ? Qt.BlankCursor : undefined // undefined: leave it to the items below
        // Qt Quick re-sends hover each frame while items change under a still cursor: wake on real moves only
        property point last: Qt.point(-1, -1)
        onPointChanged: {
            const p = point.scenePosition;
            if (!hovered || (p.x === last.x && p.y === last.y))
                return;
            last = p;
            root.wake();
        }
    }
    Keys.onPressed: event => { root.wake(); event.accepted = false; }

    Timer {
        id: idle
        objectName: "autoHideTimer"
        interval: root.timeout
        running: root.shown && root.active && !root.hold && !priv.overContent
        onTriggered: root.hide()
    }

    Item {
        id: stage
        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        visible: root.shown || opacity > 0
        // a 0 ms Animator never lands, so reduced motion skips the Behavior instead
        Behavior on opacity { enabled: !Theme.reducedMotion; OpacityAnimator { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
    }
}
