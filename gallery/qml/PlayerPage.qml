// 播放器: SeekBar, MediaControlBar and AutoHideOverlay over a stand-in video frame; then the Bilibili-style set:
// PlayerBar, MediaTopBar, MediaScrim, MediaOsd, MediaPopup with MediaOptionList / MediaEpisodeGrid,
// MediaVolumeButton and MediaUpNextChip.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    maxContentWidth: 1120 // a canvas page: wider than the text column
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

    property int episode: 4
    property bool upNextOff: false
    readonly property var episodes: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(n => ({
        label: String(n), title: "第 " + n + " 話", finished: n < 4, progress: n === 5 ? 0.35 : n < 4 ? 1 : 0 }))

    function openTracks() { bar.openMenu("subtitle"); }
    function openBarPopup() { page.scrollTo(barSection); episodes2.open(); }
    function closeAll() { bar.closeMenus(); pbar.closePopups(); episodes2.close(); }
    function pick(list, id) { return list.map(t => Object.assign({}, t, { selected: t.id === id })); }

    title: "播放器"
    Component.onCompleted: if (win.shooting) { osd.timeout = 60000; osd.show("音量 60%", "volume-2"); }
    subtitle: "进度条、控制栏与自动隐藏浮层。"

    Demo {
        name: "SeekBar"
        note: "缓冲区间, 章节标记, 悬停时间与预览插槽, 拖动实时跳转, ← → 步进 (Shift ×6)"
        InsetGroup {
            SeekBar { // the bar itself leads the group, with room for the hover bubble
                Layout.fillWidth: true
                Layout.topMargin: Theme.space4
                Layout.bottomMargin: Theme.space4
                position: page.position
                duration: page.duration
                buffered: [{ start: 0, end: 820 }, { start: 1000, end: 1100 }]
                chapters: page.chapters
                onSeekRequested: s => page.position = s
            }
            Divider {}
            SettingRow {
                title: "位置"
                Text {
                    text: HxUtil.formatDuration(page.position, page.duration) + " / " + HxUtil.formatDuration(page.duration)
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSmall
                    font.family: Theme.fontMono
                }
            }
            SettingRow {
                title: "音量"
                SeekBar {
                    Layout.preferredWidth: 180
                    position: page.volume
                    duration: 1
                    step: 0.05
                    formatTime: v => Math.round(v * 100) + "%"
                    onSeekRequested: v => page.volume = v
                }
            }
        }
    }

    Demo {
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

    Demo {
        id: barSection
        name: "PlayerBar · MediaTopBar · MediaOsd · MediaUpNextChip"
        note: "Bilibili 风格: 进度条在控制栏上沿 (章节为小缺口, 悬停变粗并显示时间与预览); 倍速 / 字幕 / 设置 / 选集向上弹出紧凑列表; 音量悬停出竖直滑块; 中央小提示; 右下 即将播放. 视频上方的控件在亮色主题下也保持深色"
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 380
            radius: Theme.radiusMd
            color: "black"
            clip: true
            Image {
                anchors.fill: parent
                source: page.assets + "photo-large.jpg"
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 1280
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { osd.pulse(page.playing ? "pause-fill" : "play-fill"); page.playing = !page.playing; }
            }
            MediaOsd { id: osd; anchors.fill: parent }
            AutoHideOverlay {
                hold: !page.playing || pbar.popupOpen || episodes2.opened || win.shooting
                timeout: 2000
                MediaScrim { edge: Qt.TopEdge; anchors.top: parent.top; width: parent.width; height: 90; strength: 0.7 }
                MediaScrim { edge: Qt.BottomEdge; anchors.bottom: parent.bottom; width: parent.width; height: 140 }
                MediaTopBar {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    window: win
                    title: "魔法少女テスト  ·  第 " + page.episode + " 話"
                    subtitle: "はじまりの朝"
                    showWindowButtons: false
                    onBackRequested: win.toast("返回", "info")
                }
                PlayerBar {
                    id: pbar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.space1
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
                    fullscreen: page.fullscreen
                    showPrevious: true
                    hasPrevious: page.episode > 1
                    hasNext: page.episode < 12
                    previousTip: "上一集 (P)"
                    nextTip: "下一集 (N)"
                    previewDelegate: Rectangle {
                        property real time
                        width: 160
                        height: 90
                        radius: Theme.radiusSm
                        color: Theme.mediaSurface
                        clip: true
                        Image {
                            anchors.fill: parent
                            anchors.margins: 2
                            source: page.assets + "photo-" + (Math.floor(parent.time / 240) % 6 + 1) + ".jpg"
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 160
                        }
                    }
                    onPlayPauseRequested: { osd.pulse(page.playing ? "pause-fill" : "play-fill"); page.playing = !page.playing; }
                    onSeekRequested: s => page.position = s
                    onPreviousRequested: page.episode = Math.max(1, page.episode - 1)
                    onNextRequested: page.episode = Math.min(12, page.episode + 1)
                    onVolumeRequested: v => { page.volume = v; page.muted = false; osd.show("音量 " + Math.round(v * 100) + "%", "volume-2"); }
                    onMuteRequested: m => page.muted = m
                    onSpeedRequested: s => { page.speed = s; osd.show(pbar.speedText(s), ""); }
                    onTrackSelected: (kind, id) => {
                        if (kind === "audio") page.audio = page.pick(page.audio, id);
                        else page.subs = page.pick(page.subs, id);
                    }
                    onFullscreenRequested: f => page.fullscreen = f
                    MediaTextButton { id: episodeButton; text: "选集"; active: episodes2.opened; onClicked: episodes2.toggle() }
                }
                MediaPopup {
                    id: episodes2
                    trigger: episodeButton
                    bounds: pbar
                    MediaEpisodeGrid {
                        model: page.episodes
                        current: page.episode - 1
                        onPicked: i => { page.episode = i + 1; episodes2.close(); }
                    }
                }
            }
            MediaUpNextChip {
                anchors.right: parent.right
                anchors.rightMargin: Theme.space4
                anchors.bottom: parent.bottom
                anchors.bottomMargin: pbar.height + Theme.space3
                shown: !page.upNextOff && !pbar.popupOpen && !episodes2.opened // never over an open popup
                title: "第 " + (page.episode + 1) + " 話"
                onClicked: page.episode = Math.min(12, page.episode + 1)
                onCancelled: page.upNextOff = true
            }
        }
    }
}
