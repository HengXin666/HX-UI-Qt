// SplitPane: two panes side by side (or stacked) with a draggable divider, e.g. a folder tree next to a file
// list, or two file lists in a dual-pane manager.
//   SplitPane {
//       orientation: Qt.Horizontal          // Qt.Vertical stacks them
//       ratio: settings.split               // the first pane's share of the room; the owner keeps it
//       onRatioEdited: r => settings.split = r
//       firstMinimum: 180; secondMinimum: 240
//       TreeList { ... }                     // first child: left / top
//       DetailList { ... }                   // second child: right / bottom
//   }
// Drag the divider to resize, double-click it to go back to `defaultRatio`. Keyboard: Tab focuses the divider
// (focus ring), arrow keys move it by `keyStep` px (Shift: 4x), Home / End go to the minimums, Enter resets.
// Every user change emits ratioEdited(ratio) first; when the owner writes it back to what `ratio` is bound to,
// the binding stays. `live: false` drags a guide line and resizes the panes once on release (heavy panes).
// Panes never shrink under their minimums while there is room; with too little room both shrink in proportion.
// collapsed: true folds `collapseSide` ("first" | "second") away with a width animation (Theme.durSlow) and back
// to where it was. settingsKey: remembers the ratio and collapsed state in QSettings under that key (for a
// standalone pane; an owner that keeps `ratio` itself leaves it empty).
//   SplitPane { settingsKey: "files/split"; collapsed: !showTree; TreeList {} DetailList {} }
// snapRatios: [0.25, 0.5] makes a drag snap to those shares within Theme.space2 px, with a guide (SnapGuides);
// the divider is a SplitGrip (hairline; a glowing bar under the pointer, the brand colour while dragged).
import QtQuick
import QtCore

Item {
    id: root
    property int orientation: Qt.Horizontal
    property real ratio: 0.5
    property real defaultRatio: 0.5
    property int firstMinimum: 120
    property int secondMinimum: 120
    property int handleSize: 8 // hit area; the line itself is 1 px
    property int keyStep: 16
    property bool live: true
    property bool resizable: true
    property bool collapsed: false
    property string collapseSide: "first"
    property string settingsKey: ""
    property var snapRatios: []
    default property alias content: panes.data
    readonly property bool horizontal: orientation === Qt.Horizontal
    readonly property bool dragging: drag.active
    readonly property Item first: panes.children.length > 0 ? panes.children[0] : null
    readonly property Item second: panes.children.length > 1 ? panes.children[1] : null
    signal ratioEdited(real ratio)

    // room for the panes, and the first pane's size after the minimums
    readonly property real span: Math.max(0, (horizontal ? width : height) - 1)
    readonly property real openSize: sizeFor(ratio)
    // 0 open .. 1 folded; animates on collapse / expand only
    property real folded: collapsed ? 1 : 0
    property bool restoring: false
    Behavior on folded { enabled: !root.restoring; NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
    readonly property real firstSize: folded === 0 ? openSize
        : Math.round(collapseSide === "second" ? openSize + (span - openSize) * folded : openSize * (1 - folded))
    // where the line sits while a non-live drag is under way
    property real guide: -1

    implicitWidth: horizontal ? firstMinimum + secondMinimum + 1 : 240
    implicitHeight: horizontal ? 240 : firstMinimum + secondMinimum + 1

    function sizeFor(r) {
        const want = Math.round(span * Math.max(0, Math.min(1, r)));
        const mins = firstMinimum + secondMinimum;
        if (span <= mins) // not enough room: keep the minimums' proportion
            return Math.round(mins > 0 ? span * firstMinimum / mins : span / 2);
        return Math.max(firstMinimum, Math.min(span - secondMinimum, want));
    }
    function setSize(px) {
        if (span <= 0)
            return;
        const r = sizeFor(px / span) / span;
        if (Math.abs(r - ratio) < 1e-6)
            return;
        ratioEdited(r);
        if (Math.abs(r - ratio) >= 1e-6) // the owner did not write it back through the binding: keep it here
            ratio = r;
        if (store.item)
            store.item.setValue(settingsKey + "/ratio", r);
    }
    onCollapsedChanged: if (store.item) store.item.setValue(settingsKey + "/collapsed", collapsed)
    Loader {
        id: store
        active: root.settingsKey !== ""
        sourceComponent: Settings { category: "HxUiSplitPane" }
        onLoaded: {
            const r = Number(item.value(root.settingsKey + "/ratio", root.ratio));
            if (r > 0 && r < 1)
                root.ratio = r;
            const c = item.value(root.settingsKey + "/collapsed", root.collapsed);
            root.restoring = true; // restore without animating
            root.collapsed = c === true || c === "true";
            root.restoring = false;
        }
    }
    function reset() {
        setSize(span * defaultRatio);
    }

    Item {
        id: panes
        anchors.fill: parent
        // the first two children are the panes; each is laid out once per size change, never animated
        onChildrenChanged: root.layout()
    }
    function layout() {
        // read the children here, not first / second: their bindings may not have caught up yet
        const kids = panes.children, a = kids.length > 0 ? kids[0] : null, b = kids.length > 1 ? kids[1] : null;
        if (a) {
            a.x = 0; a.y = 0;
            a.width = Qt.binding(() => root.horizontal ? root.firstSize : root.width);
            a.height = Qt.binding(() => root.horizontal ? root.height : root.firstSize);
        }
        if (b) {
            b.x = Qt.binding(() => root.horizontal ? root.firstSize + 1 : 0);
            b.y = Qt.binding(() => root.horizontal ? 0 : root.firstSize + 1);
            b.width = Qt.binding(() => root.horizontal ? root.width - root.firstSize - 1 : root.width);
            b.height = Qt.binding(() => root.horizontal ? root.height : root.height - root.firstSize - 1);
        }
    }

    // the divider: a 1 px line in a wider hit area, focusable for the keyboard
    Item {
        id: handle
        readonly property bool hot: hover.hovered || drag.active || activeFocus
        x: root.horizontal ? root.firstSize + 0.5 - width / 2 : 0
        y: root.horizontal ? 0 : root.firstSize + 0.5 - height / 2
        width: root.horizontal ? root.handleSize : root.width
        height: root.horizontal ? root.height : root.handleSize
        z: 1
        visible: root.second !== null && root.folded < 1
        activeFocusOnTab: root.resizable && !root.collapsed
        Accessible.role: Accessible.Separator
        Accessible.name: "分隔条"

        SplitGrip {
            anchors.fill: parent
            orientation: root.orientation
            hovered: hover.hovered
            pressed: drag.active
            focused: handle.activeFocus
        }
        FocusRing { anchors.margins: -1; radius: Theme.radiusSm; shown: handle.activeFocus && !drag.active }

        HoverHandler {
            id: hover
            enabled: root.resizable
            cursorShape: root.horizontal ? Qt.SplitHCursor : Qt.SplitVCursor
        }
        DragHandler {
            id: drag
            property real start: 0
            target: null
            // once dragging, an enclosing Flickable (a scrolling Page) may not steal the pointer
            grabPermissions: PointerHandler.CanTakeOverFromAnything
            enabled: root.resizable
            xAxis.enabled: root.horizontal
            yAxis.enabled: !root.horizontal
            cursorShape: root.horizontal ? Qt.SplitHCursor : Qt.SplitVCursor
            onActiveChanged: {
                if (active) {
                    start = root.firstSize;
                    return;
                }
                if (!root.live && root.guide >= 0)
                    root.setSize(root.guide);
                root.guide = -1;
                guides.clear();
            }
            onActiveTranslationChanged: {
                if (!active)
                    return;
                let px = start + (root.horizontal ? activeTranslation.x : activeTranslation.y);
                if (root.snapRatios.length)
                    px = guides.snapEdge(px, root.snapRatios.map(r => root.sizeFor(r)), root.horizontal);
                if (root.live)
                    root.setSize(px);
                else
                    root.guide = root.sizeFor(root.span > 0 ? px / root.span : 0);
            }
        }
        TapHandler {
            enabled: root.resizable
            onDoubleTapped: root.reset()
        }
        Keys.onPressed: ev => {
            const k = root.keyStep * (ev.modifiers & Qt.ShiftModifier ? 4 : 1);
            const back = root.horizontal ? Qt.Key_Left : Qt.Key_Up;
            const fwd = root.horizontal ? Qt.Key_Right : Qt.Key_Down;
            if (ev.key === back) root.setSize(root.firstSize - k);
            else if (ev.key === fwd) root.setSize(root.firstSize + k);
            else if (ev.key === Qt.Key_Home) root.setSize(0);
            else if (ev.key === Qt.Key_End) root.setSize(root.span);
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) root.reset();
            else return;
            ev.accepted = true;
        }
    }
    // non-live drag: the guide line shows where the divider will land
    Rectangle {
        visible: root.guide >= 0
        x: root.horizontal ? root.guide - 1 : 0
        y: root.horizontal ? 0 : root.guide - 1
        width: root.horizontal ? 3 : root.width
        height: root.horizontal ? root.height : 3
        radius: 1.5
        z: 2
        color: Theme.brand
        opacity: 0.6
    }
    SnapGuides { id: guides; anchors.fill: parent; z: 2 }
}
