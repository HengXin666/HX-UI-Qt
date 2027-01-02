// Toaster: stacks short notifications over its parent; each leaves on its own after `ms`.
//   Toaster { id: toaster }   toaster.show("已复制", "success")   toaster.show("连接失败: 超时", "error", 6000)
//   Toaster { placement: "top-right" }   // or window.toastPlacement on AppWindow
// kind: info | success | warning | error: a neutral elevated surface with a small semantic icon. clear() drops them all. At most `maxCount` stay visible; the
// oldest leaves first. Click a toast to dismiss it. AppWindow has one built in: window.toast(text, kind).
// An action button (撤销 after a delete): toaster.show("已移到回收站", "info", 6000, "撤销", () => restore());
// pressing it runs the callback once and dismisses the toast.
// placement: "bottom" (centre, default) | "top" (centre, e.g. over video so it never covers subtitles) |
// "bottom-right" | "top-right" | "bottom-left" | "top-left" | "right" | "left" (the middle of that side). The
// legacy `position` ("bottom" | "top") is used while placement is unset. Centre toasts rise / drop in and fade;
// corner and side toasts slide in horizontally from beyond their edge and leave the same way. The newest sits
// nearest its edge (bottom or top) of the stack. Drag a toast sideways past a third of its width to throw it away
// (a closed hand while dragging); hovering holds its timer.
// stacked: true piles the toasts behind the newest (each older one peeks out `peek` px, a little smaller and
// fainter, as on macOS / iOS); pointing at the pile springs it open into the list and it folds back when the
// pointer leaves. expanded tells which; expand() / collapse() do it from code.
//   Toaster { stacked: true; maxCount: 5 }
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property int maxCount: 3
    property int bottomMargin: 24 // distance from the edges the stack sits against
    property string position: "bottom" // legacy: bottom | top
    property string placement: ""
    property bool stacked: false
    property int peek: 10
    readonly property bool expanded: !stacked || priv.open
    function expand() { priv.open = true; }
    function collapse() { priv.open = false; }
    readonly property string effectivePlacement: placement.length > 0 ? placement : position
    readonly property bool atTop: effectivePlacement.startsWith("top")
    readonly property bool atSide: effectivePlacement === "left" || effectivePlacement === "right"
    // -1 slides in from the left edge, 1 from the right, 0 is a centred stack
    readonly property int edgeSign: effectivePlacement.endsWith("right") ? 1 : effectivePlacement.endsWith("left") ? -1 : 0
    anchors.fill: parent
    z: 1000

    function show(text, kind, ms, actionText, action) {
        const k = kind || "info";
        const id = priv.nextId++;
        if (action)
            priv.actions[id] = action;
        const entry = { text: String(text), kind: k, ms: ms || (k === "error" ? 6000 : 3200), actionText: actionText || "", uid: id };
        if (atTop) toasts.insert(0, entry); else toasts.append(entry);
        while (toasts.count > maxCount)
            toasts.remove(atTop ? toasts.count - 1 : 0);
    }
    function clear() { toasts.clear(); priv.actions = ({}); }

    QtObject {
        id: priv
        property int nextId: 1
        property var actions: ({}) // uid -> callback, kept out of the ListModel (it cannot hold functions)
        property bool open: false
        property int hovers: 0     // toasts under the pointer; the pile folds a moment after the last one is left
        onHoversChanged: if (hovers > 0) { fold.stop(); open = true; } else if (root.stacked) fold.restart()
    }
    Timer { id: fold; interval: 300; onTriggered: priv.open = false }
    ListModel { id: toasts }

    // a Column (not a ListView) so clear() and removals never leave orphans behind
    Column {
        id: view
        width: Math.min(root.edgeSign === 0 ? 460 : 380, parent.width - 48)
        x: root.edgeSign > 0 ? parent.width - root.bottomMargin - width
         : root.edgeSign < 0 ? root.bottomMargin : (parent.width - width) / 2
        y: root.atTop ? root.bottomMargin : root.atSide ? (parent.height - height) / 2 : parent.height - root.bottomMargin - height
        spacing: 8
        move: Transition {
            NumberAnimation { property: "y"; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }

        Repeater {
            id: rep
            model: toasts
            delegate: Item {
                id: toast
                required property string text
                required property string kind
                required property int ms
                required property int index
                required property string actionText
                required property int uid
                readonly property color tone: kind === "success" ? Theme.success : kind === "warning" ? Theme.warning
                                            : kind === "error" ? Theme.destructive : Theme.textSecondary
                property bool shown: false
                property bool leaving: false
                property int leaveSign: root.edgeSign // the side a toast leaves by: its edge, or where it was thrown
                readonly property real offEdge: view.width + root.bottomMargin + 16
                readonly property bool dragging: drag.active
                // stacked: how far behind the newest it is, and the y shift that tucks it there
                readonly property int rank: root.atTop ? index : rep.count - 1 - index
                readonly property Item newest: rep.count > 0 ? rep.itemAt(root.atTop ? 0 : rep.count - 1) : null
                readonly property real tuck: root.expanded || !newest || rank === 0 ? 0
                    : root.atTop ? newest.y + rank * root.peek - y : newest.y + newest.height - height - rank * root.peek - y
                z: -rank
                // horizontal slide: off its edge before it shows and when it leaves, under the finger while dragged
                readonly property real slide: dragging ? drag.activeTranslation.x
                                            : leaving ? leaveSign * offEdge : shown ? 0 : root.edgeSign * offEdge

                function dismiss() {
                    if (leaving)
                        return;
                    leaving = true;
                    removal.start();
                }

                width: view.width
                height: box.height
                transformOrigin: root.atTop ? Item.Top : Item.Bottom
                readonly property real pileFade: root.expanded ? 1 : rank > 2 ? 0 : 1 - rank * 0.15
                opacity: (leaving && leaveSign === 0 ? 0 : shown || leaveSign !== 0 ? (dragging ? 1 - Math.min(0.6, Math.abs(slide) / width) : 1) : 0) * pileFade
                scale: (shown || root.edgeSign !== 0 ? 1 : 0.94) * (root.expanded ? 1 : 1 - Math.min(rank, 3) * 0.05)
                transform: Translate {
                    x: toast.slide
                    y: toast.tuck
                    Behavior on y { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeSpring } }
                    Behavior on x {
                        enabled: !toast.dragging
                        NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                    }
                }
                Component.onCompleted: shown = true
                Component.onDestruction: if (hover.hovered) priv.hovers = Math.max(0, priv.hovers - 1)
                Behavior on opacity { enabled: !toast.dragging; NumberAnimation { duration: Theme.durFast } }
                Behavior on scale { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }

                Timer { running: !hover.hovered && !toast.dragging && !toast.leaving; interval: toast.ms; onTriggered: toast.dismiss() }
                Timer {
                    id: removal
                    interval: Theme.durBase + 10
                    onTriggered: {
                        delete priv.actions[toast.uid];
                        if (toast.index >= 0)
                            toasts.remove(toast.index);
                    }
                }
                HoverHandler {
                    id: hover
                    onHoveredChanged: priv.hovers += hovered ? 1 : -1
                    cursorShape: toast.dragging ? Qt.ClosedHandCursor : Theme.clickCursor
                }
                DragHandler {
                    id: drag
                    target: null
                    yAxis.enabled: false
                    cursorShape: Qt.ClosedHandCursor
                    onActiveChanged: if (!active) {
                        const dx = activeTranslation.x;
                        if (Math.abs(dx) > toast.width / 3) { // thrown: leave by that side
                            toast.leaveSign = dx > 0 ? 1 : -1;
                            toast.dismiss();
                        }
                    }
                }

                PopupSurface {
                    id: box
                    anchors.horizontalCenter: root.edgeSign === 0 ? parent.horizontalCenter : undefined
                    anchors.right: root.edgeSign > 0 ? parent.right : undefined
                    width: Math.min(row.implicitWidth + 28, parent.width)
                    height: Math.max(Theme.controlHeightLg + 4, row.implicitHeight + 16)
                    radius: Theme.radiusLg
                    liquid: true // a LiquidGlass toast under Theme.material "liquid"
                    RowLayout {
                        id: row
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, box.width - 28)
                        spacing: 8
                        Icon {
                            name: toast.kind === "success" ? "circle-check" : toast.kind === "warning" ? "triangle-alert"
                                : toast.kind === "error" ? "circle-x" : "info"
                            size: 15
                            color: toast.tone
                        }
                        Text {
                            Layout.fillWidth: true
                            text: toast.text
                            color: Theme.textPrimary
                            font.pixelSize: Theme.fontBody
                            elide: Text.ElideRight
                        }
                        Button {
                            visible: toast.actionText.length > 0
                            z: 1
                            variant: "soft"
                            size: "sm"
                            text: toast.actionText
                            onClicked: {
                                const cb = priv.actions[toast.uid];
                                delete priv.actions[toast.uid];
                                if (cb)
                                    cb();
                                toast.dismiss();
                            }
                        }
                    }
                    TapHandler { onTapped: toast.dismiss() }
                }
            }
        }
    }
}
