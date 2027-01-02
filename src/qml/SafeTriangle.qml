// SafeTriangle: keeps an open submenu open while the pointer travels diagonally towards it (the "safe triangle" of
// macOS / Amazon / Raycast menus). Each pointer move is tested against the triangle made by the previous pointer
// position and the near edge of the submenu; while the pointer stays inside it, `aiming` is true and the host lets
// the rows it crosses ignore hover, so they cannot steal the highlight and close the submenu. Aiming lapses when
// the pointer leaves the triangle, reaches the submenu, or rests for `timeout` ms.
//   SafeTriangle { id: safe; target: openSubmenuSurface }        // any Item; null = off
//   HoverHandler { onPointChanged: safe.track(point.scenePosition) }
//   MenuItem { hoverEnabled: !safe.aiming }
// Menu has one built in (so every Menu, ContextMenuArea and submenu host gets it); MenuItem reads it.
// Coordinates are scene coordinates. inside(p, a, b, c) and submenuEdge(apex, rect) are the pure geometry (tests).
import QtQuick

Item {
    id: root
    property Item target: null           // the open submenu's surface
    property int timeout: 400            // ms of rest after which aiming lapses (a behaviour delay, not motion)
    property real slack: 4               // px the submenu's edge is stretched by at both ends
    property real slop: 6                // px the apex is set back from the submenu, so a steep, pixel-rounded path still counts
    readonly property bool aiming: priv.aiming
    readonly property var apex: priv.last

    visible: false
    width: 0
    height: 0

    // true when p lies in the triangle a b c (either winding; on an edge counts)
    function inside(p, a, b, c) {
        const s = (u, v, w) => (u.x - w.x) * (v.y - w.y) - (v.x - w.x) * (u.y - w.y);
        const d1 = s(p, a, b), d2 = s(p, b, c), d3 = s(p, c, a);
        const neg = d1 < 0 || d2 < 0 || d3 < 0, pos = d1 > 0 || d2 > 0 || d3 > 0;
        return !(neg && pos);
    }
    // the two corners of rect's edge that faces the apex (left edge when the submenu is to the right), widened by slack
    function submenuEdge(apex, r) {
        const right = apex.x <= r.x + r.width / 2;
        const ex = right ? r.x : r.x + r.width;
        return [Qt.point(ex, r.y - slack), Qt.point(ex, r.y + r.height + slack)];
    }
    function targetRect() {
        if (!target || !target.visible || target.width <= 0)
            return null;
        const p = target.mapToItem(null, 0, 0);
        return Qt.rect(p.x, p.y, target.width, target.height);
    }
    // feed every pointer move (scene coordinates)
    function track(p) {
        const r = targetRect();
        const prev = priv.last;
        priv.last = Qt.point(p.x, p.y);
        if (!r || !prev) {
            stop();
            return;
        }
        if (p.x >= r.x && p.x <= r.x + r.width && p.y >= r.y && p.y <= r.y + r.height) {
            stop(); // on the submenu: its own rows take over
            return;
        }
        if (Math.abs(p.x - prev.x) < 0.5 && Math.abs(p.y - prev.y) < 0.5)
            return; // jitter: keep the state
        const e = submenuEdge(prev, r);
        const apex = Qt.point(prev.x + (e[0].x > prev.x ? -slop : slop), prev.y);
        const heading = inside(p, apex, e[0], e[1]);
        // only while actually getting closer to the submenu's edge
        const closer = Math.abs(p.x - e[0].x) < Math.abs(prev.x - e[0].x);
        if (heading && closer) {
            priv.aiming = true;
            rest.restart();
        } else {
            stop();
        }
    }
    function stop() {
        priv.aiming = false;
        rest.stop();
    }
    function reset() {
        stop();
        priv.last = null;
    }
    onTargetChanged: stop() // the last point stays: a submenu that just opened is aimed at from where the pointer is

    QtObject {
        id: priv
        property bool aiming: false
        property var last: null
    }
    Timer { id: rest; interval: root.timeout; onTriggered: root.stop() }
}
