// SplitGrip: the look of a split divider: a hairline at rest; under the pointer it thickens into a rounded bar with a
// soft glow around it, and while dragged (or focused) it turns the brand colour and the glow brightens. All of it
// eases with Theme.durFast and stays still at rest. SplitPane draws its divider with it; give it to any SplitView:
//   SplitView { handle: SplitGrip { orientation: Qt.Horizontal } ... }   // reads SplitHandle.hovered / pressed
//   SplitGrip { orientation: Qt.Vertical; hovered: hover.hovered; pressed: drag.active } // a custom divider
// (named SplitGrip, not SplitHandle, so it never clashes with the Controls attached type in a file importing both).
// orientation is the split's: Qt.Horizontal (panes side by side, a vertical line) or Qt.Vertical. The item is the
// hit area (implicit `thickness` px across); the line is centred in it.
import QtQuick
import QtQuick.Controls.Basic as B

Item {
    id: root
    property int orientation: Qt.Horizontal
    property bool hovered: B.SplitHandle.hovered
    property bool pressed: B.SplitHandle.pressed
    property bool focused: false
    property int thickness: 8
    readonly property bool across: orientation === Qt.Horizontal // a vertical line
    readonly property bool hot: hovered || pressed || focused
    readonly property bool strong: pressed || focused

    implicitWidth: thickness
    implicitHeight: thickness

    Rectangle { // the soft glow: a wider, faint bar behind the line
        anchors.centerIn: parent
        width: root.across ? 9 : parent.width
        height: root.across ? parent.height : 9
        radius: 4.5
        color: Theme.brand
        opacity: root.strong ? 0.22 : root.hovered ? 0.1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
    }
    Rectangle {
        anchors.centerIn: parent
        width: root.across ? (root.hot ? 3 : Theme.hairline) : parent.width
        height: root.across ? parent.height : (root.hot ? 3 : Theme.hairline)
        radius: root.hot ? 1.5 : 0
        color: root.strong ? Theme.brand : root.hovered ? Theme.borderStrong : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on width { enabled: root.across; NumberAnimation { duration: Theme.durFast } }
        Behavior on height { enabled: !root.across; NumberAnimation { duration: Theme.durFast } }
    }
}
