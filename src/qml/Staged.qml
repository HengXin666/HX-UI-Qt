// Staged: builds a heavy block of a page a few frames after the page has arrived, so a page switch shows its first
// screen at once and the rest fills in below, one stage at a time, instead of one long frame that builds it all.
//   Page {
//       Section { title: "常用" }                    // built with the page
//       Staged { stage: 1; Section { title: "全部" } }  // built after the switch has settled
//       Staged { stage: 2; Section { title: "高级" } }
//   }
// The child is wrapped in a Component and loaded by this Loader (asynchronously), so ids inside it are not visible
// from outside: give the Staged the id a caller needs (scrollTo(staged)), keep shared state on the page.
// stage n starts 2n frames after the page is shown and settled (inside a PageHost: not while the switch moves);
// stage 0 builds with the page. In a PageHost with asynchronous: false (screenshots, tests) every stage builds at
// once, synchronously. While it waits it asks the window for frames and counts them; once built it does nothing.
// `ready` is true once the content exists.
import QtQuick
import QtQuick.Layouts

Loader {
    id: root
    default property Component content
    property int stage: 1
    readonly property bool ready: status === Loader.Ready
    readonly property var host: priv.slot ? priv.slot.host : null

    sourceComponent: content
    active: stage <= 0 || priv.go
    asynchronous: !priv.sync
    Layout.fillWidth: true

    Component.onCompleted: {
        let p = parent;
        while (p && p.pageHostSlot !== true)
            p = p.parent;
        priv.slot = p || null;
        priv.sync = !!p && !p.host.asynchronous;
        if (priv.sync)
            priv.go = true;
    }

    QtObject {
        id: priv
        property var slot: null
        property bool sync: false
        property bool go: false
        property int frames: 0
        readonly property bool waiting: !root.active && root.visible && !!root.Window.window
                                        && (!root.host || root.host.settled)
        onWaitingChanged: if (waiting) root.Window.window.update()
    }
    Connections {
        target: priv.waiting ? root.Window.window : null
        function onAfterAnimating() {
            if (++priv.frames >= 2 * root.stage)
                priv.go = true;
            else
                root.Window.window.update();
        }
    }
}
