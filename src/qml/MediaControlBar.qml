// MediaControlBar: a player's control strip: SeekBar on top; play / pause, previous / next, time, volume,
// speed, audio and subtitle track menus and fullscreen below. It shows state and asks for changes; the player
// answers by updating the properties (bind them to the player).
//   MediaControlBar { playing: mpv.playing; position: mpv.position; duration: mpv.duration
//                     audioTracks: mpv.audioTracks; subtitleTracks: mpv.subtitleTracks
//                     onPlayPauseRequested: mpv.toggle(); onSeekRequested: s => mpv.seek(s)
//                     onTrackSelected: (kind, id) => mpv.setTrack(kind, id) }
// Tracks are arrays or models of { id, title, lang, selected }; trackSelected(kind, id) has kind "audio" or
// "subtitle", and the subtitle menu's off entry sends subtitleOffId. A menu button shows only with tracks to
// pick (two or more audio tracks, any subtitle track). Speeds come from `speeds`; volume is 0..1.
// subtitleLoadText ("加载字幕…") adds a last subtitle menu entry that sends subtitleLoadRequested(), and keeps
// the subtitle button shown with no tracks yet. openMenu(kind) / closeMenus() drive the menus from host shortcuts. menuOpen: hold an AutoHideOverlay.
// floating: a rounded popover surface (over video); false draws no background, for a host's own bar.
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
    property bool muted: false
    property real speed: 1
    property var speeds: [0.5, 0.75, 1, 1.25, 1.5, 2]
    property var audioTracks: []
    property var subtitleTracks: []
    property var subtitleOffId: -1
    property string subtitleOffText: "关闭字幕"
    property string subtitleLoadText: ""
    property bool fullscreen: false
    property bool showPrevNext: true
    property bool hasPrevious: true
    property bool hasNext: true
    property bool floating: true
    readonly property bool seeking: seek.pressed
    readonly property bool menuOpen: speedMenu.visible || audioMenu.visible || subMenu.visible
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

    function trackCount(m) { return !m ? 0 : m.length !== undefined ? m.length : m.count !== undefined ? m.count : 0; }
    function noSubtitle() {
        const m = subtitleTracks, n = trackCount(m);
        for (let i = 0; i < n; ++i) {
            const t = m.get ? m.get(i) : m[i];
            if (t && t.selected)
                return false;
        }
        return true;
    }
    // open a menu from a host shortcut: "speed" | "audio" | "subtitle"
    function openMenu(kind) {
        const m = kind === "audio" ? [audioMenu, audioButton] : kind === "subtitle" ? [subMenu, subButton] : [speedMenu, speedButton];
        m[0].popup(m[1], 0, -m[0].implicitHeight - 4);
    }
    function closeMenus() { speedMenu.close(); audioMenu.close(); subMenu.close(); }
    function speedText(s) { return (Math.round(s * 100) / 100) + "×"; }

    implicitWidth: 640
    implicitHeight: col.implicitHeight + 2 * Theme.space3

    Rectangle {
        anchors.fill: parent
        visible: root.floating
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.popover.r, Theme.popover.g, Theme.popover.b, 0.9)
        border.width: Theme.hairline
        border.color: Theme.border
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Theme.space3
        anchors.leftMargin: Theme.space4
        anchors.rightMargin: Theme.space4
        spacing: Theme.space1

        SeekBar {
            id: seek
            Layout.fillWidth: true
            position: root.position
            duration: root.duration
            buffered: root.buffered
            chapters: root.chapters
            previewDelegate: root.previewDelegate
            onSeekRequested: s => root.seekRequested(s)
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space1
            IconButton {
                visible: root.showPrevNext
                enabled: root.hasPrevious
                iconName: "skip-back"
                tip: "上一个"
                onClicked: root.previousRequested()
            }
            IconButton {
                iconName: root.playing ? "pause" : "play"
                variant: "default"
                size: 36
                iconSize: 17
                tip: root.playing ? "暂停" : "播放"
                onClicked: root.playPauseRequested()
            }
            IconButton {
                visible: root.showPrevNext
                enabled: root.hasNext
                iconName: "skip-forward"
                tip: "下一个"
                onClicked: root.nextRequested()
            }
            Text {
                Layout.leftMargin: Theme.space2
                text: HxUtil.formatDuration(seek.shownPosition, root.duration) + " / " + HxUtil.formatDuration(root.duration)
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontSmall
                font.family: Theme.fontMono
            }
            Item { Layout.fillWidth: true }

            IconButton {
                iconName: root.muted || root.volume <= 0 ? "volume-x" : root.volume < 0.5 ? "volume-1" : "volume-2"
                tip: root.muted ? "取消静音" : "静音"
                onClicked: root.muteRequested(!root.muted)
            }
            SeekBar {
                Layout.preferredWidth: 88
                Layout.rightMargin: Theme.space2
                position: root.muted ? 0 : root.volume
                duration: 1
                step: 0.05
                formatTime: v => Math.round(v * 100) + "%"
                fillColor: root.muted ? Theme.textFaint : Theme.brand
                onSeekRequested: v => root.volumeRequested(v)
            }
            Button {
                id: speedButton
                variant: "ghost"
                size: "sm"
                text: root.speedText(root.speed)
                tip: "播放速度"
                onClicked: root.openMenu("speed")
            }
            IconButton {
                id: audioButton
                visible: root.trackCount(root.audioTracks) > 1
                iconName: "audio-lines"
                tip: "音轨"
                onClicked: root.openMenu("audio")
            }
            IconButton {
                id: subButton
                visible: root.trackCount(root.subtitleTracks) > 0 || root.subtitleLoadText.length > 0
                iconName: "captions"
                tip: "字幕"
                onClicked: root.openMenu("subtitle")
            }
            IconButton {
                iconName: root.fullscreen ? "shrink" : "expand"
                tip: root.fullscreen ? "退出全屏" : "全屏"
                onClicked: root.fullscreenRequested(!root.fullscreen)
            }
        }
    }

    Menu {
        id: speedMenu
        Instantiator {
            model: root.speeds
            delegate: MenuItem {
                required property var modelData
                text: root.speedText(modelData)
                checkable: true
                checked: Math.abs(root.speed - modelData) < 0.001
                onTriggered: { checked = Qt.binding(() => Math.abs(root.speed - modelData) < 0.001); root.speedRequested(modelData); }
            }
            onObjectAdded: (i, o) => speedMenu.insertItem(i, o)
            onObjectRemoved: (i, o) => speedMenu.removeItem(o)
        }
    }
    Menu {
        id: audioMenu
        Instantiator {
            model: root.audioTracks
            delegate: trackItem
            onObjectAdded: (i, o) => { o.kind = "audio"; audioMenu.insertItem(i, o); }
            onObjectRemoved: (i, o) => audioMenu.removeItem(o)
        }
    }
    Menu {
        id: subMenu
        MenuItem {
            text: root.subtitleOffText
            checkable: true
            checked: root.noSubtitle()
            onTriggered: { checked = Qt.binding(() => root.noSubtitle()); root.trackSelected("subtitle", root.subtitleOffId); }
        }
        MenuSeparator {}
        Instantiator {
            model: root.subtitleTracks
            delegate: trackItem
            onObjectAdded: (i, o) => { o.kind = "subtitle"; subMenu.insertItem(i + 2, o); }
            onObjectRemoved: (i, o) => subMenu.removeItem(o)
        }
        MenuSeparator { visible: root.subtitleLoadText.length > 0; height: visible ? implicitHeight : 0 }
        MenuItem {
            visible: root.subtitleLoadText.length > 0
            height: visible ? implicitHeight : 0
            text: root.subtitleLoadText
            onTriggered: root.subtitleLoadRequested()
        }
    }
    Component {
        id: trackItem
        MenuItem {
            required property var model
            property string kind
            readonly property var track: model.modelData !== undefined ? model.modelData : model
            text: (track.title || ("#" + track.id)) + (track.lang ? "  ·  " + track.lang : "")
            checkable: true
            checked: !!track.selected
            // a checkable item flips itself on click; keep it showing the model until the player answers
            onTriggered: { checked = Qt.binding(() => !!track.selected); root.trackSelected(kind, track.id); }
        }
    }
}
