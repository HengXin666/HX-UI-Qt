// ScrollBar: thin rounded scroll bar that widens on hover and hides when content fits.
//   Flickable { ScrollBar.vertical: ScrollBar {} }  (inside HxUi files; consumers: `HxUi.ScrollBar {}`)
import QtQuick
import QtQuick.Controls.Basic as B

B.ScrollBar {
    id: bar
    policy: B.ScrollBar.AsNeeded
    minimumSize: 0.08
    padding: 2
    implicitWidth: hovered || pressed ? 10 : 8
    implicitHeight: hovered || pressed ? 10 : 8
    contentItem: Rectangle {
        implicitWidth: 4
        implicitHeight: 4
        radius: width / 2
        color: bar.pressed ? Theme.mutedForeground : Theme.borderStrong
        opacity: bar.policy === B.ScrollBar.AlwaysOn || bar.active || bar.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durBase } }
    }
    background: Item {}
}
