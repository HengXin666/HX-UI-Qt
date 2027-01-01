// Slider: pick a number on a range by dragging a thumb or with the keyboard. Thin neutral track, accent fill up to
// the thumb; the thumb grows slightly while pressed. Optional value label on the right.
//   Slider { from: 0; to: 100; stepSize: 1; value: prefs.contrast; onMoved: prefs.contrast = value }
//   Slider { showValue: true; suffix: "%" }
// Keyboard: Tab focus (focus ring), Left / Right / Up / Down step, PageUp / PageDown 10 steps, Home / End.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

RowLayout {
    id: root
    property alias from: slider.from
    property alias to: slider.to
    property alias value: slider.value
    property alias stepSize: slider.stepSize
    property alias pressed: slider.pressed
    property bool showValue: false
    property string suffix: ""
    property int decimals: 0
    signal moved()

    spacing: Theme.space3
    implicitWidth: 220
    implicitHeight: Theme.controlHeight
    opacity: enabled ? 1 : 0.5

    B.Slider {
        id: slider
        Layout.fillWidth: true
        Layout.fillHeight: true
        from: 0
        to: 100
        stepSize: 1
        snapMode: B.Slider.SnapAlways
        focusPolicy: Qt.StrongFocus
        hoverEnabled: true
        padding: 0
        onMoved: root.moved()
        Keys.onPressed: ev => {
            const big = (slider.to - slider.from) / 10;
            if (ev.key === Qt.Key_PageUp) slider.value = Math.min(slider.to, slider.value + Math.max(big, slider.stepSize));
            else if (ev.key === Qt.Key_PageDown) slider.value = Math.max(slider.from, slider.value - Math.max(big, slider.stepSize));
            else if (ev.key === Qt.Key_Home) slider.value = slider.from;
            else if (ev.key === Qt.Key_End) slider.value = slider.to;
            else return;
            ev.accepted = true;
            root.moved();
        }
        Keys.onReleased: ev => {
            if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].indexOf(ev.key) >= 0)
                root.moved();
        }

        background: Rectangle {
            x: slider.leftPadding + 8
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: slider.availableWidth - 16
            height: 4
            radius: 2
            color: Theme.muted
            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: 2
                color: Theme.brand
            }
        }
        handle: Rectangle {
            property int d: slider.pressed ? 18 : 16
            x: slider.leftPadding + 8 + slider.visualPosition * (slider.availableWidth - 16) - width / 2
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: d
            height: d
            radius: d / 2
            color: Theme.dark ? Theme.foreground : Theme.background
            border.width: 1
            border.color: Theme.borderStrong
            Behavior on d { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            FocusRing { shown: slider.visualFocus; radius: width / 2 + 3 }
        }
    }
    Text {
        visible: root.showValue
        Layout.minimumWidth: 34
        horizontalAlignment: Text.AlignRight
        text: slider.value.toFixed(root.decimals) + root.suffix
        color: Theme.textSecondary
        font.pixelSize: Theme.fontSmall
        font.features: { "tnum": 1 }
    }
}
