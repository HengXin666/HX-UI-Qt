// 灵动岛: IslandShape states (idle pill, compact with a leading and a trailing element, minimal split bubble,
// expanded), LevelBars variants (two on real demo-track audio), GlyphButton (glyphs and pills), LyricsView and MenuPopup on a wallpaper-like strip. The island
// is black in both themes, so the strip, not the app theme, is what changes between the dark and light shots.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "灵动岛"
    subtitle: "黑色形状、电平条与岛内菜单。"
    property bool big: false
    property real songAt: 14.2
    readonly property var lyrics: [{ time: 0.5, text: "示例歌词 (演示用)" }, { time: 8.1, text: "清晨的风吹过安静的街角" },
                                   { time: 13.6, text: "我把昨天折成一只纸飞机" }, { time: 19.8, text: "等它飞过屋顶 飞过云层" },
                                   { time: 25.4, text: "落在你窗前的那一刻" }, { time: 31, text: "" }, { time: 33.2, text: "再唱一遍 那首没写完的歌" }]
    readonly property color strip: Theme.dark ? "#262626" : "#e9e9e9" // neutral wallpaper stand-in, no blue cast
    readonly property var menuModel: [
        { id: 1, label: "打开主窗口", icon: "external-link" }, { id: 2, label: "_静音通知", toggle: "checkmark", checked: true },
        { separator: true }, { id: 3, label: "状态", children: [{ id: 4, label: "在线", toggle: "radio", checked: true }, { id: 5, label: "离开", toggle: "radio" }] },
        { id: 6, label: "不可用", enabled: false }, { separator: true }, { id: 7, label: "退出", icon: "log-out", shortcut: "Ctrl+Q" }
    ]
    // the song's level bars follow real audio: the demo track on a silent clock (never outputs sound)
    HxAudioAnalyzer {
        id: song
        bandCount: 32
        active: page.visible
        playing: loaded && !win.shooting
        Component.onCompleted: loadDemo()
        onLoadedChanged: if (loaded && win.shooting) position = 16020
    }
    function openMenu() { menu.openAt(stage.width - 260, 20) }
    function closeAll() { menu.close() }
    function showLyrics() { page.scrollTo(lyricsSection) }

    Demo {
        name: "IslandShape"
        note: "一个连续的黑色形状: 空闲小药丸, 紧凑 (左右各一个元素), 两个活动时分出圆泡, 点一下展开; 尺寸与圆角跟一个临界阻尼弹簧走, 不回弹, 半路连点也从当前速度拐回"
        Rectangle {
            id: stage
            Layout.fillWidth: true
            implicitHeight: 230
            radius: Theme.radiusXl
            color: page.strip
            border.width: Theme.hairline
            border.color: Theme.border
            Row {
                x: 24; y: 20; spacing: 24
                IslandShape { targetWidth: 126; targetHeight: 36 }
                IslandShape {
                    targetWidth: 220; targetHeight: 36
                    Rectangle { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 6; color: "#e07ab8" }
                    LevelBars { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; analyzer: song; bars: 5; maxHeight: 14 }
                }
                Row {
                    spacing: 6
                    IslandShape {
                        targetWidth: 180; targetHeight: 36
                        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "audio-lines"; size: 18; color: "#ff5a5a" }
                        Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: "0:10"; color: "#ff5a5a"; font.pixelSize: 14; font.weight: Font.DemiBold }
                    }
                    IslandShape { targetWidth: 36; targetHeight: 36; Icon { anchors.centerIn: parent; name: "globe"; size: 16; color: "white" } }
                }
            }
            IslandShape {
                x: 24; y: 74
                targetWidth: page.big ? 420 : 240
                targetHeight: page.big ? 140 : 36
                radius: page.big ? 34 : targetHeight / 2
                shadow: page.big
                Text {
                    anchors.centerIn: parent
                    text: page.big ? "点一下收起" : "点一下展开"
                    color: "white"; font.pixelSize: Theme.fontBody
                }
                TapHandler { onTapped: page.big = !page.big }
            }
            MenuPopup {
                id: menu
                model: page.menuModel
            }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: e => menu.openAt(e.position.x, e.position.y) }
        }
    }
    Demo {
        name: "LevelBars"
        note: "电平条: 实时电平, 每条给值, 静止的歌曲形状, 渐变 (通话); 只有输入变化时才动"
        RowLayout {
            spacing: Theme.space6
            Rectangle {
                implicitWidth: row.implicitWidth + 40; implicitHeight: 56; radius: 28; color: "black"
                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    spacing: 24
                    LevelBars { level: 0.7; bars: 7; maxHeight: 18 }
                    LevelBars { values: [0.2, 0.5, 0.9, 1, 0.7, 0.4, 0.6, 0.3]; bars: 8; maxHeight: 18; color: "white" }
                    LevelBars { level: 0.9; seed: 5; bars: 5; maxHeight: 14; color: "#e07ab8" }
                    LevelBars { analyzer: song; bars: 14; barWidth: 2; maxHeight: 20; color: "#5fe07a"; color2: "#f5ae39" }
                    LevelBars { level: 0.9; active: false; bars: 7; maxHeight: 18 }
                }
            }
        }
    }
    Demo {
        name: "GlyphButton / MenuPopup"
        note: "字形按钮没有底色, 按下变暗缩小; 带文字时是白色药丸或纯文字. 右键上面的条纹打开岛内菜单"
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 70; radius: 35; color: "black"
            RowLayout {
                anchors.centerIn: parent
                spacing: 18
                GlyphButton { glyph: "backward-fill"; size: 24; tip: "上一首" }
                GlyphButton { glyph: "pause-fill"; size: 30; tip: "暂停" }
                GlyphButton { glyph: "forward-fill"; size: 24; tip: "下一首" }
                GlyphButton { iconName: "shuffle"; size: 18; color: Qt.rgba(1, 1, 1, 0.4); tip: "随机" }
                GlyphButton { iconName: "repeat-1"; size: 18; tip: "单曲循环" }
                GlyphButton { iconName: "volume-2"; size: 20 }
                GlyphButton { text: "拒绝"; size: 14; color: Qt.rgba(1, 1, 1, 0.65) }
                GlyphButton { text: "允许"; size: 14; filled: true }
                GlyphButton { text: "打开菜单"; size: 13; onClicked: page.openMenu() }
            }
        }
    }
    Demo {
        id: lyricsSection
        name: "LyricsView"
        note: "同步歌词: 唱到的一行亮, 后面暗, 到下一行时上滑; 点一行跳到那里. 下面的滑块是播放位置"
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: lyricsBox.implicitHeight + 36; radius: 28; color: "black"
            LyricsView {
                id: lyricsBox
                x: 28; y: 18; width: parent.width - 56
                rows: 2
                lines: page.lyrics
                position: page.songAt
                color: "white"
                dimColor: Qt.rgba(1, 1, 1, 0.4)
                onSeekRequested: s => page.songAt = s
            }
        }
        SeekBar {
            Layout.fillWidth: true
            duration: 40; step: 1
            position: page.songAt
            onSeekRequested: s => page.songAt = s
        }
    }
}
