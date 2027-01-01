// IconButton: square icon-only button (toolbars, title bar, row actions).
//   kind: ghost (default; hover fill) | filled (ink circle, e.g. play) | danger (danger fill on hover, e.g. close)
//   active: a selected fill for toggles that are on;  busy: a spinner replaces the icon (gate clicks yourself)
//   IconButton { iconName: "trash"; tip: "清理"; onClicked: ... }
// Keyboard: Tab focus, Space activates, focus ring on visual focus. Pressing scales it to 0.94.
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property string iconName
    property int size: Theme.controlHeight
    property int iconSize: 16
    property string kind: "ghost"
    property bool active: false
    property bool round: false
    property string tip: ""
    property bool busy: false
    readonly property bool filled: kind === "filled"

    implicitWidth: size
    implicitHeight: size
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.name: tip
    scale: pressed ? 0.94 : 1
    // press spring (HX-UI-KT hxPress): in quickly, out on a spring that settles with a hair of overshoot
    Behavior on scale {
        NumberAnimation {
            duration: root.pressed ? Theme.durFast * 0.67 : Theme.durBase
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.pressed ? Theme.easeOutCubic : Theme.easeSpring
        }
    }

    background: Rectangle {
        radius: root.round || root.filled ? width / 2 : Theme.radiusMd
        color: root.filled ? Theme.primary
             : root.kind === "danger" && root.hovered ? Theme.destructive
             : root.pressed ? Theme.pressed
             : root.hovered ? Theme.hover
             : root.active ? Theme.selected : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Rectangle { // light veil over the ink fill on hover / press
            visible: root.filled
            anchors.fill: parent
            radius: parent.radius
            color: Qt.rgba(Theme.primaryForeground.r, Theme.primaryForeground.g, Theme.primaryForeground.b,
                           root.pressed ? 0.18 : root.hovered ? 0.1 : 0)
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Ripple { anchors.fill: parent; radius: parent.radius; control: root; strength: root.filled ? 0.18 : 0.16
                 color: root.filled ? Theme.primaryForeground : Theme.textPrimary }
        FocusRing { shown: root.visualFocus; radius: parent.radius + 3 }
    }
    contentItem: Item {
        Spinner {
            anchors.centerIn: parent
            visible: root.busy
            running: visible
            size: root.iconSize - 2
            color: root.filled ? Theme.primaryForeground : Theme.textSecondary
        }
        Icon {
            anchors.centerIn: parent
            visible: !root.busy
            name: root.iconName
            size: root.iconSize
            color: root.filled ? Theme.primaryForeground
                 : root.kind === "danger" && root.hovered ? Theme.onSolid
                 : root.active || root.hovered ? Theme.textPrimary : Theme.textSecondary
        }
    }
    Tooltip { text: root.tip; shown: root.hovered && root.tip.length > 0 }
    HoverHandler { cursorShape: Theme.clickCursor } // the pointing hand when Theme.pointerCursors is on
}
