// 播放器: SeekBar, MediaControlBar and AutoHideOverlay over a stand-in video frame.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    readonly property string assets: "qrc:/qt/qml/Gallery/assets/"
    property bool playing: false
    property real position: 754
    property real volume: 0.7
    property bool muted: false
    property real speed: 1
    property bool fullscreen: false
    readonly property real duration: 1440
    readonly property var chapters: [{ time: 0, title: "冷开场" }, { time: 90, title: "OP" }, { time: 690, title: "本篇" },
                                     { time: 1290, title: "ED" }, { time: 1380, title: "预告" }]
    property var audio: [{ id: 1, title: "日语", lang: "jpn", selected: true }, { id: 2, title: "评论音轨", lang: "jpn", selected: false }]
    property var subs: [{ id: 1, title: "简体中文", lang: "chs", selected: true }, { id: 2, title: "繁體中文", lang: "cht", selected: false },
                        { id: 3, title: "English", lang: "eng", selected: false }]

    function openTracks() { bar.openMenu("subtitle"); }
    function closeAll() { bar.closeMenus(); }
    function pick(list, id) { return list.map(t => Object.assign({}, t, { selected: t.id === id })); }

    title: "播放器"
    subtitle: "进度条, 控制栏与自动隐藏浮层. 控制栏只显示状态并发出请求, 由播放器更新属性."

    Section {
        name: "SeekBar"
        note: "缓冲区间, 章节标记, 悬停时间与预览插槽, 拖动实时跳转, ← → 步进 (Shift ×6)"
        SeekBar {
            Layout.fillWidth: true
            Layout.topMargin: Theme.space2
            position: page.position
            duration: page.duration
            buffered: [{ start: 0, end: 820 }, { start: 1000, end: 1100 }]
            chapters: page.chapters
            onSeekRequested: s => page.position = s
        }
        RowLayout {
            spacing: Theme.space4
            Text {
                text: "位置 " + HxUtil.formatDuration(page.position, page.duration) + " / " + HxUtil.formatDuration(page.duration)
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontSmall
                font.family: Theme.fontMono
            }
            Text { text: "当作滑块 (音量):"; color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall }
            SeekBar {
                Layout.preferredWidth: 160
                position: page.volume
                duration: 1
                step: 0.05
                formatTime: v => Math.round(v * 100) + "%"
                onSeekRequested: v => page.volume = v
            }
        }
    }

    Section {
        name: "MediaControlBar · AutoHideOverlay"
        note: "播放 / 上下集 / 时间 / 音量 / 速度 / 音轨与字幕菜单 / 全屏; 浮层 2.5 秒不动后淡出并隐藏光标, 暂停或菜单打开时保持"
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 330
            radius: Theme.radiusMd
            color: Theme.muted
            clip: true
            Image {
                anchors.fill: parent
                source: page.assets + "photo-large.jpg"
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 1280
            }
            MouseArea { anchors.fill: parent; onDoubleClicked: page.fullscreen = !page.fullscreen }
            AutoHideOverlay {
                id: overlay
                hold: !page.playing || bar.menuOpen || win.shooting
                MediaControlBar {
                    id: bar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Theme.space3
                    playing: page.playing
                    position: page.position
                    duration: page.duration
                    buffered: [{ start: 0, end: 820 }]
                    chapters: page.chapters
                    volume: page.volume
                    muted: page.muted
                    speed: page.speed
                    audioTracks: page.audio
                    subtitleTracks: page.subs
                    subtitleLoadText: "加载字幕…"
                    onSubtitleLoadRequested: win.toast("打开字幕文件对话框", "info")
                    fullscreen: page.fullscreen
                    previewDelegate: Rectangle {
                        property real time
                        width: 128
                        height: 72
                        radius: Theme.radiusSm
                        color: Theme.popover
                        border.color: Theme.borderStrong
                        clip: true
                        Image {
                            anchors.fill: parent
                            anchors.margins: 1
                            source: page.assets + "photo-" + (Math.floor(parent.time / 240) % 6 + 1) + ".jpg"
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 128
                        }
                    }
                    onPlayPauseRequested: page.playing = !page.playing
                    onSeekRequested: s => page.position = s
                    onPreviousRequested: page.position = 0
                    onNextRequested: win.toast("下一集", "info")
                    onVolumeRequested: v => { page.volume = v; page.muted = false; }
                    onMuteRequested: m => page.muted = m
                    onSpeedRequested: s => page.speed = s
                    onTrackSelected: (kind, id) => {
                        if (kind === "audio") page.audio = page.pick(page.audio, id);
                        else page.subs = page.pick(page.subs, id);
                    }
                    onFullscreenRequested: f => page.fullscreen = f
                }
            }
            // a playing clock only while playing and shown: nothing ticks while idle
            Timer {
                interval: 1000 / Math.max(0.25, page.speed)
                repeat: true
                running: page.playing && page.visible && !win.shooting
                onTriggered: page.position = Math.min(page.duration, page.position + 1)
            }
        }
    }
}
