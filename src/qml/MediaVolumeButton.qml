// MediaVolumeButton: a bar's volume icon with Bilibili's vertical slider: hovering opens it above the icon (the
// percentage on top, the slider below), a click on the icon mutes, the wheel steps by `wheelStep`.
//   MediaVolumeButton { volume: mpv.volume / 100; muted: mpv.muted; maxVolume: 1.3
//                       onVolumeRequested: v => mpv.volume = v * 100; onMuteRequested: m => mpv.muted = m }
// volume runs 0..maxVolume (1 = 100 %). popupOpen is what an AutoHideOverlay's hold should include.
// Keys on the slider: Up / Down step, Home / End.
import QtQuick

Item {
    id: root
    property real volume: 1
    property bool muted: false
    property real maxVolume: 1
    property real wheelStep: 0.05
    property int iconSize: 20
    property Item bounds: null
    readonly property bool popupOpen: popup.opened
    readonly property bool hovered: button.hovered
    signal volumeRequested(real volume)
    signal muteRequested(bool muted)

    function clampVolume(v) { return Math.max(0, Math.min(root.maxVolume, Math.round(v * 100) / 100)); }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    GlyphButton {
        id: button
        anchors.centerIn: parent
        iconName: root.muted || root.volume <= 0 ? "volume-x" : root.volume < 0.5 ? "volume-1" : "volume-2"
        size: root.iconSize
        color: Theme.mediaInk
        Accessible.name: root.muted ? "取消静音" : "静音"
        onClicked: root.muteRequested(!root.muted)
        WheelHandler {
            onWheel: e => root.volumeRequested(root.clampVolume(root.volume + (e.angleDelta.y > 0 ? 1 : -1) * root.wheelStep))
        }
    }

    MediaPopup {
        id: popup
        trigger: button
        bounds: root.bounds
        Column {
            id: col
            spacing: Theme.space1
            topPadding: Theme.space1
            bottomPadding: Theme.space2
            Text {
                width: 44
                horizontalAlignment: Text.AlignHCenter
                text: Math.round((root.muted ? 0 : root.volume) * 100)
                color: Theme.mediaInk
                font.pixelSize: Theme.fontSmall
                font.features: { "tnum": 1 }
            }
            Item {
                id: slider
                width: 44
                height: 96
                activeFocusOnTab: true
                readonly property real frac: root.maxVolume > 0 ? Math.min(1, (root.muted ? 0 : root.volume) / root.maxVolume) : 0
                Rectangle {
                    id: track
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 6
                    width: 4
                    height: parent.height - 12
                    radius: 2
                    color: Theme.mediaTrack
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: parent.height * slider.frac
                        radius: 2
                        color: Theme.brand
                    }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: track.y + track.height * (1 - slider.frac) - height / 2
                    width: 12
                    height: 12
                    radius: 6
                    color: Theme.mediaInk
                    FocusRing { shown: slider.activeFocus; radius: 9 }
                }
                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    function at(y) { return root.clampVolume((1 - (y - track.y) / track.height) * root.maxVolume); }
                    onPressed: m => { slider.forceActiveFocus(Qt.MouseFocusReason); root.volumeRequested(at(m.y)); }
                    onPositionChanged: m => { if (pressed) root.volumeRequested(at(m.y)); }
                }
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Up) root.volumeRequested(root.clampVolume(root.volume + root.wheelStep));
                    else if (e.key === Qt.Key_Down) root.volumeRequested(root.clampVolume(root.volume - root.wheelStep));
                    else if (e.key === Qt.Key_Home) root.volumeRequested(0);
                    else if (e.key === Qt.Key_End) root.volumeRequested(root.maxVolume);
                    else return;
                    e.accepted = true;
                }
            }
        }
    }
}
