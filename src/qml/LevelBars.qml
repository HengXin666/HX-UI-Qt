// LevelBars: a row of rounded level bars, the waveform of a call, a recording or a playing song.
//   live level:   LevelBars { level: card.level; bars: 7; maxHeight: 16; color: Theme.brand }
//   per bar:      LevelBars { values: [0.2, 0.8, 0.5, 1, 0.4] }
//   still shape:  LevelBars { level: 0.8; seed: 3 }        // a playing song without level data: no motion
//   gradient:     LevelBars { color: "#5fe07a"; color2: "#f5ae39" }  // left to right, as the call waveform
//   real audio:   LevelBars { analyzer: an; bars: 5 }   // HxAudioAnalyzer bands, regrouped into `bars` (bass left)
// It moves only when `level`, `values` or `seed` change, or while `pulseMs` > 0 (a slow step at that interval,
// e.g. 300 for a playing song when motion is wanted; 0 = still). `active: false` dims the bars to a flat line.
// With `analyzer` the bars are the music's spectrum (the analyzer smooths, so no height easing) and move only while
// it publishes frames. Reduced motion keeps the bars (they are data) but drops the height easing and the pulse.
import QtQuick

Row {
    id: root
    property real level: 0
    property var values: []
    property HxAudioAnalyzer analyzer: null
    // bar i = the loudest of its share of the analyzer's bands (bass left)
    function bandGroup(i) {
        const b = analyzer.bands, n = b.length;
        const from = Math.floor(i * n / bars), to = Math.max(from + 1, Math.floor((i + 1) * n / bars));
        let m = 0;
        for (let j = from; j < to && j < n; ++j)
            m = Math.max(m, b[j]);
        return m;
    }
    property bool active: true
    property int bars: 7
    property int barWidth: 3
    property int maxHeight: 16
    property int minHeight: barWidth
    property color color: Theme.brand
    property color color2: color
    property int seed: 0
    property int pulseMs: 0
    property int phase: 0
    spacing: Math.max(2, Math.round(barWidth * 0.8))
    height: maxHeight
    onLevelChanged: phase = (phase + 1) % 5

    Timer {
        interval: Math.max(60, root.pulseMs)
        repeat: true
        running: root.pulseMs > 0 && root.active && root.visible && !Theme.reducedMotion
        onTriggered: root.phase = (root.phase + 1) % 5
    }

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t)
    }

    Repeater {
        model: root.bars
        Rectangle {
            required property int index
            readonly property real given: root.analyzer ? root.bandGroup(index)
                : root.values && root.values.length > index ? root.values[index] : -1
            // bell shape across the row, a stable pseudo-random roughness from seed, a step from phase
            readonly property real shape: 1 - Math.abs(index - (root.bars - 1) / 2) / root.bars
            readonly property real rough: 0.55 + 0.45 * Math.abs(Math.sin((index + 1) * 12.9898 + root.seed * 78.233))
            readonly property real step: 0.75 + 0.25 * (((index * 3 + root.phase) % 5) / 4)
            readonly property real amount: !root.active ? 0
                : given >= 0 ? Math.min(1, given)
                : Math.min(1, root.level * (0.55 + 0.9 * shape) * rough * step)
            anchors.verticalCenter: parent.verticalCenter
            width: root.barWidth
            height: Math.max(root.minHeight, root.maxHeight * amount)
            radius: width / 2
            color: root.bars > 1 ? root.mix(root.color, root.color2, index / (root.bars - 1)) : root.color
            opacity: root.active ? 1 : 0.45
            Behavior on height {
                enabled: !Theme.reducedMotion && !root.analyzer
                NumberAnimation { duration: Theme.durFast * 0.6; easing.type: Easing.OutQuad }
            }
        }
    }
}
