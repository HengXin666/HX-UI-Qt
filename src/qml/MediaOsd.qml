// MediaOsd: the brief feedback over video: a small centred pill for a change ("音量 60%", "2.0x", "+10 秒")
// and a play / pause glyph pulse on click. Fills its parent and takes no input.
//   MediaOsd { id: osd; anchors.fill: parent }
//   osd.show("音量 60%", "volume-2");  osd.pulse(mpv.paused ? "pause-fill" : "play-fill")
// show(text, iconName) replaces what is shown and restarts the `timeout`; iconName is a Lucide icon or empty.
// pulse(glyph) takes play-fill or pause-fill; hide() clears both at once. Both run on the render thread (Animators) and stop
// when done, so nothing animates while idle; with reduced motion they appear and vanish without a fade.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property int timeout: 900
    property real verticalBias: -0.18 // pill centre, as a fraction of the height from the middle
    readonly property bool showing: pill.visible

    function show(text, iconName) {
        label.text = text;
        icon.name = iconName || "";
        fadeOut.stop();
        pill.opacity = 1;
        hold.restart();
    }
    function hide() { hold.stop(); fadeOut.stop(); pill.opacity = 0; pulseAnim.stop(); pulseBox.opacity = 0; }
    function pulse(glyph) {
        pulseShape.glyph = glyph;
        pulseAnim.stop();
        if (Theme.reducedMotion) {
            pulseBox.scale = 1;
            pulseBox.opacity = 0.9;
            pulseHold.restart();
        } else {
            pulseAnim.start();
        }
    }

    // ---- change pill ----
    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height / 2 + root.verticalBias * parent.height - height / 2)
        width: row.implicitWidth + 2 * Theme.space4
        height: 36
        radius: Theme.radiusSm
        color: Theme.mediaSurface
        opacity: 0
        visible: opacity > 0
        Row {
            id: row
            anchors.centerIn: parent
            spacing: Theme.space2
            Icon { id: icon; visible: name !== ""; size: 16; color: Theme.mediaInk; anchors.verticalCenter: parent.verticalCenter }
            Text {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mediaInk
                font.pixelSize: Theme.fontLarge
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
            }
        }
        Timer {
            id: hold
            interval: root.timeout
            onTriggered: { if (Theme.reducedMotion) pill.opacity = 0; else fadeOut.start(); }
        }
        OpacityAnimator { id: fadeOut; target: pill; from: 1; to: 0; duration: Theme.durBase; easing.type: Easing.InQuad }
    }

    // ---- play / pause pulse ----
    Rectangle {
        id: pulseBox
        anchors.centerIn: parent
        width: 64
        height: 64
        radius: 32
        color: Theme.mediaSurface
        opacity: 0
        visible: opacity > 0
        Shape {
            id: pulseShape
            property string glyph: "play-fill"
            readonly property var paths: ({
                "play-fill": "M7 4.5v15a1 1 0 0 0 1.5.86l12.5-7.5a1 1 0 0 0 0-1.72L8.5 3.64A1 1 0 0 0 7 4.5z",
                "pause-fill": "M6 4h4v16H6z M14 4h4v16h-4z"
            })
            anchors.centerIn: parent
            width: 24
            height: 24
            scale: 28 / 24
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Theme.mediaInk
                strokeColor: "transparent"
                PathSvg { path: pulseShape.paths[pulseShape.glyph] || "" }
            }
        }
        Timer { id: pulseHold; interval: root.timeout / 2; onTriggered: pulseBox.opacity = 0 }
    }
    ParallelAnimation {
        id: pulseAnim
        ScaleAnimator { target: pulseBox; from: 0.8; to: 1.25; duration: Theme.durSlow; easing.type: Easing.OutCubic }
        SequentialAnimation {
            OpacityAnimator { target: pulseBox; from: 0; to: 0.92; duration: Theme.durFast / 2 }
            OpacityAnimator { target: pulseBox; from: 0.92; to: 0; duration: Theme.durSlow - Theme.durFast / 2; easing.type: Easing.InQuad }
        }
    }
}
