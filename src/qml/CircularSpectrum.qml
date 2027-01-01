// CircularSpectrum: the Bilibili music-video ring: radial spectrum bars around a round album cover, the cover
// swelling on each kick with a beat halo, the ring turning slowly, an inner waveform ring.
//   CircularSpectrum { analyzer: an; width: 320; height: 320; cover: "file:///music/cover.jpg" }
//   CircularSpectrum { analyzer: an; showWave: false; showPeaks: true; spin: false }
// Bars are mirrored left / right (bass at the top) so the ring has no seam. Without a cover the disc shows a
// music note. Reduced motion: no spin, a smaller swell. Nothing moves while the analyzer is idle.
import QtQuick

Item {
    id: root
    property HxAudioAnalyzer analyzer: null
    property var values: analyzer ? analyzer.bands : []
    property var peaks: analyzer ? analyzer.peaks : []
    property var waveform: analyzer ? analyzer.waveform : []
    property real kick: analyzer ? analyzer.kick : 0
    property real beatPulse: analyzer ? analyzer.beatPulse : 0
    property bool playing: analyzer ? analyzer.playing || analyzer.rms > 0.02 : false
    property url cover: ""
    property bool showWave: true
    property bool showPeaks: false
    property bool spin: true
    property color color: Theme.brand
    property color color2: Theme.chart2
    readonly property real side: Math.min(width, height)
    readonly property real coverSize: side * 0.46
    readonly property real ringInner: coverSize / 2 + side * 0.03
    implicitWidth: 280
    implicitHeight: 280

    BeatPulse {
        anchors.centerIn: parent
        width: root.coverSize * 1.25
        height: width
        pulse: root.beatPulse
        color: root.color
    }

    Item { // the ring turns slowly while music plays
        id: ring
        anchors.fill: parent
        scale: 1 + (Theme.reducedMotion ? 0.02 : 0.05) * root.kick // the whole ring kicks with the bass drum
        RotationAnimator on rotation {
            from: 0; to: 360
            duration: 40000
            loops: Animation.Infinite
            running: root.spin && root.playing && root.visible && !Theme.reducedMotion
        }
        HxSpectrumItem {
            anchors.fill: parent
            mode: HxSpectrumItem.Radial
            values: root.values
            peaks: root.showPeaks ? root.peaks : []
            innerRadius: root.ringInner
            barLength: root.side / 2 - root.ringInner - root.side * 0.02
            color: root.color
            color2: root.color2
            peakColor: Theme.textPrimary
            gap: 0.35
            minLength: 2
        }
    }

    HxSpectrumItem {
        visible: root.showWave
        anchors.fill: parent
        mode: HxSpectrumItem.RadialWave
        values: root.waveform
        innerRadius: root.coverSize / 2 - root.side * 0.045
        barLength: root.side * 0.025
        lineWidth: Math.max(1.5, root.side * 0.006)
        color: Qt.rgba(root.color2.r, root.color2.g, root.color2.b, 0.9)
        color2: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.9)
    }

    Rectangle { // the disc: the cover (or a note) swelling on the kick
        id: disc
        anchors.centerIn: parent
        width: root.coverSize * (1 + (Theme.reducedMotion ? 0.03 : 0.08) * root.kick) - root.side * 0.1
        height: width
        radius: width / 2
        color: Theme.muted
        border.width: 2
        border.color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.35 + 0.5 * root.kick)
        clip: true
        RoundedImage {
            anchors.fill: parent
            anchors.margins: 2
            visible: root.cover.toString() !== ""
            source: root.cover
            radius: width / 2
        }
        Icon {
            anchors.centerIn: parent
            visible: root.cover.toString() === ""
            name: "music"
            size: parent.width * 0.36
            color: root.color
        }
    }
}
