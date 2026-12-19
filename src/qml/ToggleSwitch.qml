// ToggleSwitch: on/off switch; brand fill when on. Clicking flips `checked` and emits toggled(checked).
//   ToggleSwitch { checked: settings.autoCheck; onToggled: settings.autoCheck = checked }
// Keyboard: Tab focus, Space toggles.
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: sw
    checkable: true
    implicitWidth: 38
    implicitHeight: 22
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.role: Accessible.CheckBox

    background: Rectangle {
        radius: height / 2
        color: sw.checked ? Theme.brand : (sw.hovered ? Theme.pressed : Theme.input)
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: sw.visualFocus; radius: height / 2 + 3 }
    }
    contentItem: Item {
        Rectangle {
            width: 16
            height: 16
            radius: 8
            y: (parent.height - height) / 2
            x: sw.checked ? parent.width - width - 3 : 3
            color: sw.checked ? Theme.brandForeground : (Theme.dark ? Theme.mutedForeground : Theme.card)
            border.width: Theme.dark || sw.checked ? 0 : 1
            border.color: Theme.border
            Behavior on x { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        }
    }
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
}
