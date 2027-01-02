// HarmonicWaves: layered harmonic sound waves (X @Leviwoyun): a few tapered sine layers, the base one following the
// bass, the next the mids, the finest the treble, drifting while music plays. Silence flattens them to a calm line;
// nothing moves while the analyzer is idle or paused, and reduced motion holds the drift (heights still follow).
//   HarmonicWaves { analyzer: an; implicitHeight: 96 }
//   HarmonicWaves { levels: [0.7, 0.45, 0.25]; playing: true }                  // any levels 0..1, no analyzer
// layers: how many waves (analyzer mode: 3 = bass / mid / treble, more repeat the treble a step quieter).
import QtQuick

Item {
    id: root
    property HxAudioAnalyzer analyzer: null
    property int layers: 3
    property var levels: analyzer ? priv.fromAnalyzer : [0.6, 0.38, 0.22]
    property bool playing: analyzer ? analyzer.playing || analyzer.rms > 0.02 : false
    property var colors: [Theme.brand, Theme.chart2, Theme.chart3, Theme.chart4, Theme.chart5]
    property real lineWidth: 2
    property real floor: 0.04 // the height a silent wave keeps, so the line reads as a wave at rest
    implicitWidth: 320
    implicitHeight: 96

    QtObject {
        id: priv
        readonly property var bands: root.analyzer ? [root.analyzer.bass, root.analyzer.mid, root.analyzer.treble] : []
        readonly property var fromAnalyzer: {
            const out = [];
            for (let i = 0; i < root.layers; ++i)
                out.push(Math.min(1, (bands[Math.min(i, 2)] || 0) * (i < 3 ? 1.15 : 0.8 / (i - 1))));
            return out;
        }
    }
    Rectangle { // the centre line, under the waves
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.hairline
        color: Theme.divider
    }
    HxWaveLayers {
        id: waves
        anchors.fill: parent
        levels: root.levels.slice(0, root.layers).map(v => Math.max(root.floor, Math.min(1, v || 0)))
        colors: root.colors
        lineWidth: root.lineWidth
        fillOpacity: Theme.dark ? 0.1 : 0.07
        NumberAnimation on phase {
            from: 0; to: 1
            duration: 6000 // one slow drift of the base wave; the finer layers run faster
            loops: Animation.Infinite
            running: root.playing && root.visible && !Theme.reducedMotion
        }
    }
}
