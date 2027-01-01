// CheckBox: pick a row; checked, unchecked or partially checked. Clicking flips `checked` and emits toggled().
//   CheckBox { text: "香港 01"; checked: row.picked; onToggled: row.picked = checked }
// Select-all header: bind checkState to the rows; a click from partial or unchecked selects all, from checked none.
//   CheckBox {
//       checkState: picked === 0 ? Qt.Unchecked : picked === total ? Qt.Checked : Qt.PartiallyChecked
//       onToggled: setAll(checked)
//   }
// tristate: true lets the user cycle through the partial state too. Keyboard: Tab focus, Space toggles.
import QtQuick
import QtQuick.Controls.Basic as B

B.CheckBox {
    id: cb
    readonly property bool marked: checkState !== Qt.Unchecked
    readonly property color fill: marked ? (hovered ? Theme.brandHover : Theme.brand) : (hovered ? Theme.hover : Theme.background)
    property bool ready: false // marks draw in only after creation, so the first frame is already in place
    Component.onCompleted: ready = true

    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    padding: 0
    spacing: Theme.space2
    font.pixelSize: Theme.fontBody
    Accessible.name: text

    indicator: Rectangle {
        objectName: "box"
        implicitWidth: 16
        implicitHeight: 16
        x: cb.leftPadding
        y: cb.topPadding + (cb.availableHeight - height) / 2
        radius: Math.min(5, Math.max(2, Theme.radiusSm - 2))
        color: cb.fill
        border.width: cb.marked ? 0 : 1
        border.color: cb.hovered ? Theme.textFaint : Theme.input
        scale: cb.pressed ? 0.9 : 1
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOutCubic } }
        FocusRing { shown: cb.visualFocus; radius: parent.radius + 3 }
        Ripple {
            anchors.centerIn: parent
            width: 30; height: 30; radius: 15; z: -1
            centered: true
            control: cb
            color: cb.marked ? Theme.brand : Theme.textPrimary
            strength: 0.16
        }

        // the tick's strokes only move rightwards, so widening a clip from the left draws it in stroke order
        Item {
            objectName: "tick"
            x: (parent.width - 12) / 2
            y: (parent.height - 12) / 2
            width: cb.checkState === Qt.Checked ? 12 : 0
            height: 12
            clip: true
            visible: width > 0.5 // the software scene graph does not clip Shapes: hide the tick outright
            Behavior on width { enabled: cb.ready; NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            Icon { name: "check"; size: 12; strokeWidth: 3; color: Theme.brandForeground }
        }
        Rectangle {
            objectName: "dash"
            anchors.centerIn: parent
            width: cb.checkState === Qt.PartiallyChecked ? 8 : 0
            height: 2
            radius: 1
            color: Theme.brandForeground
            Behavior on width { enabled: cb.ready; NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        }
    }

    contentItem: Text {
        leftPadding: cb.text !== "" ? cb.indicator.width + cb.spacing : cb.indicator.width
        text: cb.text
        font: cb.font
        color: Theme.textPrimary
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    HoverHandler { cursorShape: Theme.clickCursor } // the pointing hand when Theme.pointerCursors is on
}
