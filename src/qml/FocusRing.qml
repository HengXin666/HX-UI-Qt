// FocusRing: the keyboard focus outline every interactive component draws around itself.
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
    visible: shown
}
