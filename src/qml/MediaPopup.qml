// MediaPopup: the compact surface that opens above a control in a bar over video (Bilibili's 倍速 / 字幕 / 选集
// lists). It opens while the pointer is on the trigger or on itself and lingers `closeDelay` ms after it leaves;
// toggle() (a click on the trigger) pins it open until the next toggle(), close() or Esc.
//   MediaTextButton { id: speedButton; text: "倍速"; active: speedPopup.opened; onClicked: speedPopup.toggle() }
//   MediaPopup { id: speedPopup; trigger: speedButton
//                MediaOptionList { model: [...]; onPicked: v => { player.speed = v; speedPopup.close(); } } }
// The trigger needs a `hovered` property (any Qt Quick control has one). The popup sits in its parent's
// coordinates, centred over the trigger, kept inside `bounds` (default: its parent). `opened` is what an
// AutoHideOverlay's hold should include. Dark in both themes (Theme.mediaSurface).
import QtQuick

Item {
    id: root
    required property Item trigger
    property Item bounds: parent
    default property alias content: box.data
    property bool hoverOpen: true
    property int closeDelay: 300
    property int gap: Theme.space2
    property int padding: Theme.space1 + 2
    readonly property bool opened: priv.shown
    property bool pinned: false

    function open() { pinned = true; priv.show(); }
    function close() { pinned = false; linger.stop(); priv.shown = false; }
    function toggle() { if (pinned) close(); else open(); }

    width: box.width
    height: box.height + gap
    z: 100
    visible: priv.shown || box.opacity > 0

    QtObject {
        id: priv
        property bool shown: false
        readonly property bool live: root.pinned || (root.hoverOpen && root.enabled
                                                     && ((root.trigger && root.trigger.hovered) || hover.hovered))
        function show() { place(); replace.restart(); shown = true; linger.stop(); }
        function place() {
            if (!root.trigger || !root.parent)
                return;
            const p = root.trigger.mapToItem(root.parent, root.trigger.width / 2, 0);
            let x = p.x - root.width / 2;
            if (root.bounds) {
                const b = root.bounds.mapToItem(root.parent, 0, 0);
                x = Math.max(b.x + Theme.space2, Math.min(b.x + root.bounds.width - root.width - Theme.space2, x));
            }
            root.x = Math.round(x);
            root.y = Math.round(p.y - root.height);
        }
        onLiveChanged: { if (live) show(); else linger.restart(); }
    }
    onWidthChanged: if (priv.shown) priv.place()
    onHeightChanged: if (priv.shown) priv.place()
    // once more after the first frames: a popup opened as its page loads sees the trigger before layout
    Timer { id: replace; interval: 100; onTriggered: priv.place() }
    Timer { id: linger; interval: root.closeDelay; onTriggered: if (!priv.live) priv.shown = false }

    // covers the box and the gap down to the trigger, so crossing the gap keeps it open
    HoverHandler { id: hover }
    Keys.onEscapePressed: root.close()

    Rectangle {
        id: box
        readonly property Item body: children.length > 0 ? children[0] : null
        width: (body ? body.implicitWidth : 0) + 2 * root.padding
        height: (body ? body.implicitHeight : 0) + 2 * root.padding
        radius: Theme.radiusMd
        color: Theme.mediaSurface
        opacity: priv.shown ? 1 : 0
        transform: Translate { y: priv.shown ? 0 : 4; Behavior on y { enabled: !Theme.reducedMotion; NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } } }
        Behavior on opacity { enabled: !Theme.reducedMotion; OpacityAnimator { duration: Theme.durFast; easing.type: Easing.OutCubic } }
        onBodyChanged: if (body) { body.x = Qt.binding(() => root.padding); body.y = Qt.binding(() => root.padding); }
    }
}
