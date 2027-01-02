// Slider: pick a number on a range by dragging a thumb or with the keyboard. Thin neutral track, accent fill up to
// the thumb; the thumb grows slightly while pressed. Optional value label on the right.
//   Slider { from: 0; to: 100; stepSize: 1; value: prefs.contrast; onMoved: prefs.contrast = value }
//   Slider { showValue: true; suffix: "%" }
// Keyboard: Tab focus (focus ring), Left / Right / Up / Down step, PageUp / PageDown 10 steps, Home / End.
// Liquid effects: Theme.liquidFx makes the track elastic (held, the knob presses it into a curve that springs back
// with a wobble on release, Theme.springBouncy); Theme.lensFx turns the knob into a glass lens (GlassLens) that
// magnifies the track under it. Off (solid / frosted): the flat track and the solid knob.
import QtQuick
import QtQuick.Shapes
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

        SpringValue { id: sag; target: slider.pressed && Theme.liquidFx ? 5 : 0; preset: Theme.springBouncy }
        background: Rectangle {
            id: track
            readonly property bool bend: Theme.liquidFx
            readonly property real kx: slider.visualPosition * width
            x: slider.leftPadding + 8
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            width: slider.availableWidth - 16
            height: 3
            radius: 1.5
            color: bend ? "transparent" : Theme.input
            Rectangle {
                visible: !track.bend
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: 1.5
                color: Theme.brand
            }
            // elastic track: two cubic segments meeting under the knob, pulled down by the spring's sag
            Shape {
                objectName: "elasticTrack"
                visible: track.bend
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Theme.input; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    startX: track.kx; startY: track.height / 2 + sag.value
                    PathCubic { x: track.width; y: track.height / 2; control1X: track.kx + 14; control1Y: track.height / 2 + sag.value
                                control2X: track.kx + (track.width - track.kx) / 2; control2Y: track.height / 2 }
                }
                ShapePath {
                    strokeColor: Theme.brand; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    startX: 0; startY: track.height / 2
                    PathCubic { x: track.kx; y: track.height / 2 + sag.value; control1X: track.kx / 2; control1Y: track.height / 2
                                control2X: track.kx - 14; control2Y: track.height / 2 + sag.value }
                }
            }
        }
        handle: Rectangle {
            readonly property bool lensOn: Theme.lensFx
            property int d: lensOn ? (slider.pressed ? 26 : 22) : slider.pressed ? 18 : 16
            x: slider.leftPadding + 8 + slider.visualPosition * (slider.availableWidth - 16) - width / 2
            y: slider.topPadding + slider.availableHeight / 2 - height / 2 + sag.value
            width: d
            height: d
            radius: d / 2
            color: lensOn ? "transparent" : Theme.ink // Codex: a white knob on dark, a black one on light
            GlassLens {
                objectName: "sliderLens"
                anchors.fill: parent
                visible: parent.lensOn
                source: track
                magnification: 1.7
                refraction: 4
                tint: Theme.elevated
            }
            border.width: 0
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
