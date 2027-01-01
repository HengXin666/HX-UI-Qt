// PlayerBar: Bilibili-style player bar over video: a thin full-width SeekBar on top (chapter gaps, grows on
// hover, time bubble and preview slot); play / pause, previous (showPrevious), next and "00:06 / 00:30" on the
// left; host actions, 倍速, 字幕, volume, settings and fullscreen on the right. 倍速 / 字幕 / settings open
// compact MediaPopups upward.
//   PlayerBar { playing: !mpv.paused; position: mpv.position; duration: mpv.duration; chapters: mpv.chapters
//               subtitleTracks: mpv.subtitleTracks; onPlayPauseRequested: mpv.togglePause()
//               onSeekRequested: s => mpv.seek(s); MediaTextButton { text: "选集" } }
// It shows state and asks for changes (same signals as MediaControlBar); bind the properties to the player.
// Children go before 倍速; settingsContent adds rows under the settings popup's audio track list. popupOpen
// (with any host popup) belongs in the AutoHideOverlay's hold. Put a bottom MediaScrim behind it.
// 倍速 lists `speeds` (fastest first) with the current one lit; a speed not in the list (1.2x set by a key) shows as
// its own lit row, "自定义 1.2x" (customSpeedText), in its place by value.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property bool playing: false
    property real position: 0
    property real duration: 0
    property var buffered: []
    property var chapters: []
    property Component previewDelegate: null
    property real volume: 1
    property real maxVolume: 1
    property bool muted: false
    property real speed: 1
    property var speeds: [4, 3, 2, 1.5, 1.25, 1, 0.75, 0.5, 0.25]
    property string customSpeedText: "自定义 %1"
    property var audioTracks: []
    property var subtitleTracks: []
    property var subtitleOffId: -1
    property string subtitleOffText: "关闭字幕"
    property string subtitleLoadText: ""
    property bool fullscreen: false
    property bool showPrevious: false // off by default: hosts without a previous item keep their bar as it was
    property bool hasPrevious: true    // false greys the button out (first item) instead of hiding it
    property string previousTip: "上一集"
    property bool showNext: true
    property bool hasNext: true
    property string nextTip: "下一集"
    default property alias actions: actionRow.data
    property alias settingsContent: settingsExtra.data
    property alias seekBar: seek
    readonly property bool seeking: seek.pressed
    readonly property bool popupOpen: speedPopup.opened || subPopup.opened || settingsPopup.opened || volumeButton.popupOpen
    signal playPauseRequested()
    signal previousRequested()
    signal nextRequested()
    signal seekRequested(real seconds)
    signal volumeRequested(real volume)
    signal muteRequested(bool muted)
    signal speedRequested(real speed)
    signal trackSelected(string kind, var id)
    signal fullscreenRequested(bool fullscreen)
    signal subtitleLoadRequested()

    // "speed" | "subtitle" | "settings"
    function openPopup(kind) { (kind === "subtitle" ? subPopup : kind === "settings" ? settingsPopup : speedPopup).open(); }
    function closePopups() { speedPopup.close(); subPopup.close(); settingsPopup.close(); }
    function speedText(s) { const r = Math.round(s * 100) / 100; return (Number.isInteger(r) ? r.toFixed(1) : String(r)) + "x"; }
    // 00:06, or 1:02:03 past an hour
    function clock(s, total) {
        s = Math.max(0, Math.floor(s || 0));
        const p = n => String(n).padStart(2, "0");
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, sec = s % 60;
        return (total || s) >= 3600 ? h + ":" + p(m) + ":" + p(sec) : p(Math.floor(s / 60)) + ":" + p(sec);
    }
    function list(m) {
        const out = [];
        const n = !m ? 0 : m.length !== undefined ? m.length : m.count || 0;
        for (let i = 0; i < n; ++i)
            out.push(m.get ? m.get(i) : m[i]);
        return out;
    }
    function trackEntries(m) {
        return list(m).map(t => ({ text: (t.title || ("#" + t.id)) + (t.lang ? "  ·  " + t.lang : ""), value: t.id, checked: !!t.selected }));
    }
    // the 倍速 rows: speeds, plus the current speed as 自定义 when it is none of them
    readonly property var speedEntries: {
        const out = root.speeds.map(s => ({ text: root.speedText(s), value: s }));
        if (out.some(e => Math.abs(e.value - root.speed) < 0.001))
            return out;
        const at = out.findIndex(e => e.value < root.speed);
        out.splice(at < 0 ? out.length : at, 0, { text: root.customSpeedText.arg(root.speedText(root.speed)), value: root.speed, checked: true });
        return out;
    }
    readonly property var subtitleEntries: {
        const tracks = trackEntries(subtitleTracks);
        const out = [{ text: subtitleOffText, value: subtitleOffId, checked: !tracks.some(t => t.checked) }].concat(tracks);
        if (subtitleLoadText.length)
            out.push({ text: subtitleLoadText, value: "__load__", checked: false });
        return out;
    }

    implicitWidth: 720
    implicitHeight: seekArea.height + controls.height + Theme.space1

    Item {
        id: seekArea
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.space3
        anchors.rightMargin: Theme.space3
        height: 16
        SeekBar {
            id: seek
            anchors.fill: parent
            onMedia: true
            chapterStyle: "gap"
            thickness: 3
            hoverThickness: 5
            position: root.position
            duration: root.duration
            buffered: root.buffered
            chapters: root.chapters
            previewDelegate: root.previewDelegate
            formatTime: s => root.clock(s, root.duration)
            onSeekRequested: s => root.seekRequested(s)
        }
    }

    RowLayout {
        id: controls
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: seekArea.bottom
        anchors.leftMargin: Theme.space2
        anchors.rightMargin: Theme.space2
        height: 44
        spacing: Theme.space1

        GlyphButton {
            glyph: root.playing ? "pause-fill" : "play-fill"
            size: 22
            color: Theme.mediaInk
            tip: root.playing ? "暂停" : "播放"
            onClicked: root.playPauseRequested()
        }
        GlyphButton {
            visible: root.showPrevious
            enabled: root.hasPrevious
            glyph: "prev-fill"
            size: 20
            color: Theme.mediaInk
            tip: root.previousTip
            onClicked: root.previousRequested()
        }
        GlyphButton {
            visible: root.showNext
            enabled: root.hasNext
            glyph: "next-fill"
            size: 20
            color: Theme.mediaInk
            tip: root.nextTip
            onClicked: root.nextRequested()
        }
        Text {
            Layout.leftMargin: Theme.space2
            text: root.clock(seek.shownPosition, root.duration) + " / " + root.clock(root.duration, root.duration)
            color: Theme.mediaInk
            font.pixelSize: Theme.fontSmall + 1
            font.features: { "tnum": 1 }
        }
        Item { Layout.fillWidth: true }

        Row { id: actionRow; spacing: Theme.space1; Layout.alignment: Qt.AlignVCenter }
        MediaTextButton {
            id: speedButton
            text: Math.abs(root.speed - 1) < 0.001 ? "倍速" : root.speedText(root.speed)
            active: speedPopup.opened
            onClicked: speedPopup.toggle()
        }
        MediaTextButton {
            id: subButton
            visible: root.list(root.subtitleTracks).length > 0 || root.subtitleLoadText.length > 0
            text: "字幕"
            active: subPopup.opened
            onClicked: subPopup.toggle()
        }
        MediaVolumeButton {
            id: volumeButton
            Layout.leftMargin: Theme.space1
            bounds: root
            volume: root.volume
            maxVolume: root.maxVolume
            muted: root.muted
            onVolumeRequested: v => root.volumeRequested(v)
            onMuteRequested: m => root.muteRequested(m)
        }
        GlyphButton {
            id: settingsButton
            iconName: "settings"
            size: 20
            color: settingsPopup.opened ? Theme.brand : Theme.mediaInk
            tip: "设置"
            onClicked: settingsPopup.toggle()
        }
        GlyphButton {
            iconName: root.fullscreen ? "shrink" : "expand"
            size: 20
            color: Theme.mediaInk
            tip: root.fullscreen ? "退出全屏" : "全屏"
            onClicked: root.fullscreenRequested(!root.fullscreen)
        }
    }

    MediaPopup {
        id: speedPopup
        trigger: speedButton
        MediaOptionList {
            model: root.speedEntries
            current: root.speed
            onPicked: v => { root.speedRequested(v); speedPopup.close(); }
        }
    }
    MediaPopup {
        id: subPopup
        trigger: subButton
        MediaOptionList {
            model: root.subtitleEntries
            minWidth: 120
            onPicked: v => {
                subPopup.close();
                if (v === "__load__") root.subtitleLoadRequested();
                else root.trackSelected("subtitle", v);
            }
        }
    }
    MediaPopup {
        id: settingsPopup
        trigger: settingsButton
        Column {
            spacing: Theme.space1
            MediaOptionList {
                visible: root.list(root.audioTracks).length > 1
                title: "音轨"
                align: Text.AlignLeft
                minWidth: 160
                model: root.trackEntries(root.audioTracks)
                onPicked: v => root.trackSelected("audio", v)
            }
            Column { id: settingsExtra; spacing: Theme.space1 }
        }
    }
}
