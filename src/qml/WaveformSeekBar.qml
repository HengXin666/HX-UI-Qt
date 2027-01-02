// WaveformSeekBar: a seek bar drawn as the track's waveform (X @Leviwoyun, "音频波形进度条"): one rounded bar per
// slice of the track, the played part in the accent, the stretch between the playhead and the pointer lit on hover,
// with a time pill over the pointer. Press or drag to seek; Left / Right step by `step` (Shift x6), Home / End.
//   WaveformSeekBar { analyzer: an; position: an.position / 1000; duration: an.duration / 1000
//                     onSeekRequested: s => an.position = s * 1000 }
//   WaveformSeekBar { peaks: myPeaks; position: player.position; duration: player.duration; onSeekRequested: ... }
// Times are seconds (as SeekBar). peaks: loudness 0..1 per slice, resampled to the bars that fit; with an analyzer
// and no peaks, the loaded track's (HxAudioAnalyzer.trackPeaks). Repaints only on position / hover / size change.
import QtQuick

Item {
    id: root
    property HxAudioAnalyzer analyzer: null
    property var peaks: analyzer && analyzer.loaded ? analyzer.trackPeaks(bars) : []
    property real position: 0
    property real duration: 0
    property real step: 5
    property var formatTime: s => HxUtil.formatDuration(s, root.duration)
    property real barWidth: 3
    property real barGap: 2
    property color fillColor: Theme.brand
    readonly property int bars: Math.max(1, Math.floor((width + barGap) / (barWidth + barGap)))
    readonly property bool hovered: area.containsMouse
    readonly property bool pressed: area.pressed
    readonly property real hoverTime: timeAt(area.mouseX)
    readonly property real shownPosition: area.pressed ? hoverTime : position
    signal seekRequested(real seconds)

    implicitWidth: 320
    implicitHeight: 40
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.45

    function timeAt(x) { return duration > 0 ? Math.max(0, Math.min(duration, x / Math.max(1, width) * duration)) : 0; }
    function xOf(t) { return duration > 0 ? width * Math.max(0, Math.min(1, t / duration)) : 0; }
    function seek(t) { seekRequested(Math.max(0, Math.min(duration, t))); }
    // the level of bar i: the peaks resampled (max over the slice) to the bars that fit
    readonly property var levels: {
        const n = bars, p = peaks || [], out = [];
        for (let i = 0; i < n; ++i) {
            if (p.length === 0) { out.push(0.12); continue; }
            const a = Math.floor(i * p.length / n), b = Math.max(a + 1, Math.floor((i + 1) * p.length / n));
            let m = 0;
            for (let k = a; k < b && k < p.length; ++k) m = Math.max(m, p[k] || 0);
            out.push(Math.max(0.08, Math.min(1, m)));
        }
        return out;
    }
    Keys.onLeftPressed: e => seek(position - step * (e.modifiers & Qt.ShiftModifier ? 6 : 1))
    Keys.onRightPressed: e => seek(position + step * (e.modifiers & Qt.ShiftModifier ? 6 : 1))
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Home) { seek(0); e.accepted = true; }
        else if (e.key === Qt.Key_End) { seek(duration); e.accepted = true; }
    }

    component Bars: Item {
        id: strip
        property color tint
        clip: true
        height: root.height
        Repeater {
            model: root.levels
            delegate: Rectangle {
                required property real modelData
                required property int index
                x: index * (root.barWidth + root.barGap)
                width: root.barWidth
                height: Math.max(root.barWidth, root.height * modelData)
                y: (root.height - height) / 2
                radius: root.barWidth / 2
                color: strip.tint
            }
        }
    }
    Bars { width: root.width; tint: Theme.borderStrong }
    Bars { // the stretch the pointer is ahead of the playhead
        visible: area.containsMouse && !area.pressed
        x: 0
        width: Math.max(0, root.xOf(root.hoverTime))
        tint: Qt.rgba(root.fillColor.r, root.fillColor.g, root.fillColor.b, 0.38)
    }
    Bars { width: root.xOf(root.shownPosition); tint: root.fillColor }

    FocusRing { shown: root.activeFocus && !area.pressed; radius: Theme.radiusSm }
    Rectangle { // playhead
        x: Theme.snap(root.xOf(root.shownPosition)) - width / 2
        width: 2; height: root.height; radius: 1
        color: Theme.textPrimary
        visible: root.duration > 0 && (area.containsMouse || area.pressed || root.activeFocus)
    }
    Rectangle { // time pill over the pointer
        visible: area.containsMouse && root.duration > 0
        height: 18
        width: tip.implicitWidth + 2 * Theme.space2
        radius: height / 2
        color: Theme.elevated
        border.width: Theme.hairline
        border.color: Theme.border
        x: Math.max(0, Math.min(root.width - width, area.mouseX - width / 2))
        y: -height - Theme.space1
        Text { id: tip; anchors.centerIn: parent; text: root.formatTime(root.hoverTime); color: Theme.textPrimary; font.pixelSize: Theme.fontCaption; font.features: { "tnum": 1 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Theme.clickCursor
        onPressed: m => { root.forceActiveFocus(Qt.MouseFocusReason); root.seek(root.timeAt(m.x)); }
        onPositionChanged: m => { if (pressed) root.seek(root.timeAt(m.x)); }
    }
    Accessible.role: Accessible.Slider
    Accessible.name: qsTr("进度")
}
