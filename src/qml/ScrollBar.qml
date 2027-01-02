// ScrollBar: thin rounded scroll bar that widens on hover. While the content overflows it stays shown, quieter at
// rest (`autoHide: true`: only while the view moves or the bar is hovered); it hides when the content fits. It
// brightens while the view moves, including the eased wheel scrolling of HxSmoothScroll (which does not mark the
// Flickable `moving`), and follows every frame of it; dragging the bar moves the view at once and stops a wheel animation.
//   Flickable { ScrollBar.vertical: ScrollBar {} }  (inside HxUi files; consumers: `HxUi.ScrollBar {}`)
import QtQuick
import QtQuick.Controls.Basic as B

B.ScrollBar {
    id: bar
    policy: B.ScrollBar.AsNeeded
    property bool autoHide: false
    minimumSize: 0.08
    padding: 2
    implicitWidth: hovered || pressed ? 10 : 8
    implicitHeight: hovered || pressed ? 10 : 8
    contentItem: Rectangle {
        implicitWidth: 4
        implicitHeight: 4
        radius: width / 2
        color: bar.pressed ? Theme.mutedForeground : Theme.borderStrong
        opacity: bar.policy === B.ScrollBar.AlwaysOn || (bar.size < 1 && (bar.active || bar.scrolled || bar.hovered)) ? 1
               : bar.size < 1 && !bar.autoHide ? 0.6 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durBase } }
    }
    background: Item {}
    // position changes on every frame of a wheel animation: stay shown until it has been still a moment
    property bool scrolled: false
    onPositionChanged: if (size < 1) { scrolled = true; settle.restart(); }
    Timer { id: settle; interval: Theme.derived.durSlow * 3; onTriggered: bar.scrolled = false }
}
