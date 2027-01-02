// SnapGuides: magnetic alignment while dragging or resizing (Figma / Keynote guides). Give it the lines things may
// snap to; a moving edge or centre that comes within `threshold` px of one jumps onto it and a thin accent guide
// fades in (Theme.durFast) across the overlay until the drag ends (clear()).
//   SnapGuides { id: guides; anchors.fill: canvas; items: [cardA, cardB]; xLines: [canvas.width / 2] }
//   DragHandler { target: null; onTranslationChanged: { const p = guides.snapRect(card, x0 + translation.x,
//                 y0 + translation.y, card.width, card.height); card.x = p.x; card.y = p.y }
//                 onActiveChanged: if (!active) guides.clear() }
// snapRect(self, x, y, w, h) moves a rect: its left, centre and right (top, centre, bottom) snap to the lines and to
// the edges and centres of `items` (self excluded); it returns the snapped point. snapEdge(v, lines, horizontal)
// snaps a single edge (a resize handle, a SplitPane divider) and returns the snapped value. Coordinates are this
// item's; `items` are mapped into them. The guides are drawn by this item, so put it above the things it guides.
import QtQuick

Item {
    id: root
    property var items: []          // Items whose edges and centres attract
    property var xLines: []         // extra vertical lines (x), e.g. a container's centre
    property var yLines: []         // extra horizontal lines (y)
    property real threshold: Theme.space2
    property color color: Theme.brand
    readonly property var activeX: priv.gx // the guides shown now
    readonly property var activeY: priv.gy

    // the nearest of `lines` to any of `values` within threshold: { line, delta } or null
    function nearest(values, lines) {
        let best = null;
        for (const v of values)
            for (const l of lines) {
                const d = l - v;
                if (Math.abs(d) <= threshold && (!best || Math.abs(d) < Math.abs(best.delta)))
                    best = { line: l, delta: d };
            }
        return best;
    }
    function linesOf(self) {
        const xs = xLines.slice(), ys = yLines.slice();
        for (const it of (items || [])) {
            if (!it || it === self || !it.visible)
                continue;
            const p = it.mapToItem(root, 0, 0);
            xs.push(p.x, p.x + it.width / 2, p.x + it.width);
            ys.push(p.y, p.y + it.height / 2, p.y + it.height);
        }
        return { xs: xs, ys: ys };
    }
    function snapRect(self, x, y, w, h) {
        const l = linesOf(self);
        const sx = nearest([x, x + w / 2, x + w], l.xs), sy = nearest([y, y + h / 2, y + h], l.ys);
        priv.show(sx, true);
        priv.show(sy, false);
        return Qt.point(x + (sx ? sx.delta : 0), y + (sy ? sy.delta : 0));
    }
    function snapEdge(v, lines, horizontal) {
        const s = nearest([v], (lines || []).concat(horizontal ? xLines : yLines));
        priv.show(s, horizontal);
        return s ? s.line : v;
    }
    function clear() { priv.gx = []; priv.gy = []; }

    QtObject {
        id: priv
        property var gx: []
        property var gy: []
        // replace a guide list only when it changes, so a guide does not blink on every pointer move
        function show(s, vertical) {
            const next = s ? [s.line] : [], cur = vertical ? gx : gy;
            if (next.length === cur.length && (next.length === 0 || Math.abs(next[0] - cur[0]) < 0.01))
                return;
            if (vertical) gx = next; else gy = next;
        }
    }
    Repeater {
        model: priv.gx
        Rectangle {
            required property real modelData
            x: Math.round(modelData) - 0.5
            width: Theme.hairline
            height: root.height
            color: root.color
            opacity: 0
            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }
    }
    Repeater {
        model: priv.gy
        Rectangle {
            required property real modelData
            y: Math.round(modelData) - 0.5
            height: Theme.hairline
            width: root.width
            color: root.color
            opacity: 0
            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }
    }
}
