// FocusRing: the keyboard focus outline every interactive component draws around itself. It settles in: fades in
// while closing from a slightly larger ring onto the control (Theme.durFast, ease-out); hides the same way.
//   FocusRing { target: parent; shown: control.visualFocus; radius: parent.radius }
import QtQuick

Rectangle {
    property bool shown: false
    anchors.fill: parent
    anchors.margins: -3
    color: "transparent"
    border.width: 2
    border.color: Theme.focusRing
    radius: Theme.radiusMd + 3
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 1.06
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
}
