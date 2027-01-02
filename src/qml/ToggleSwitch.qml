// ToggleSwitch: on/off switch; accent (Theme.brand) track when on, a white knob that slides. Clicking flips `checked` and emits toggled(checked).
//   ToggleSwitch { checked: settings.autoCheck; onToggled: settings.autoCheck = checked }
// Keyboard: Tab focus, Space toggles.
// Theme.mergeFx (liquid material): a liquid knob: a fast lead drop and a slower trailing one (Theme springs) fused
// by MergeGroup, so the knob stretches into a droplet as it crosses and pulls itself round as it lands.
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: sw
    checkable: true
    implicitWidth: 36
    implicitHeight: 22
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.role: Accessible.CheckBox
    property bool ready: false // the knob slides only after creation, so the first frame is already in place
    Component.onCompleted: ready = true

    background: Rectangle {
        radius: height / 2
        color: sw.checked ? (sw.hovered ? Theme.brandHover : Theme.brand) : (sw.hovered ? Theme.borderStrong : Theme.input)
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: sw.visualFocus; radius: height / 2 + 3 }
    }
    contentItem: Item {
        SpringValue { id: lead; target: knob.x; preset: Theme.springSnappy }
        SpringValue { id: trail; target: knob.x; preset: Theme.springGentle }
        MergeGroup {
            objectName: "liquidKnob"
            anchors.fill: parent
            visible: Theme.mergeFx
            fill: Theme.onSolid
            rimWidth: 0
            smoothness: 9
            shapes: [ { x: lead.value, y: knob.y, w: knob.width, h: 16, r: 8 },
                      { x: trail.value + 2, y: knob.y + 2, w: 12, h: 12, r: 6 } ]
        }
        Rectangle {
            id: knob
            objectName: "knob"
            // squish: held, the knob stretches 4 px toward its travel (the on knob grows leftwards)
            width: sw.pressed && !Theme.reducedMotion ? 20 : 16
            height: 16
            radius: 8
            y: (parent.height - height) / 2
            x: sw.checked ? (sw.width > 0 ? sw.width : sw.implicitWidth) - width - 3 : 3
            Behavior on width { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOutCubic } }
            Ripple {
                anchors.centerIn: parent
                width: 30; height: 30; radius: 15; z: -1
                centered: true
                control: sw
                color: sw.checked ? Theme.brand : Theme.textPrimary
                strength: 0.16
            }
            color: Theme.mergeFx ? "transparent" : Theme.onSolid
            border.width: Theme.dark || sw.checked || Theme.mergeFx ? 0 : 1
            border.color: Theme.divider
            Behavior on x { enabled: sw.ready && !Theme.mergeFx; NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        }
    }
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    HoverHandler { cursorShape: Theme.clickCursor } // the pointing hand when Theme.pointerCursors is on
}
