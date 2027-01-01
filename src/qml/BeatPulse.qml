// BeatPulse: a soft halo that swells on each beat (the analyzer's beatPulse, 0..1) and fades in ~0.2 s.
//   BeatPulse { analyzer: an; anchors.centerIn: cover; width: cover.width * 1.6; height: width }
//   BeatPulse { pulse: someLevel; color: Theme.chart3 }
// The pulse itself is data, so reduced motion keeps it but halves the swell; it is still while the music is.
import QtQuick

Item {
    id: root
    property HxAudioAnalyzer analyzer: null
    property real pulse: analyzer ? analyzer.beatPulse : 0
    property color color: Theme.brand
    property real swell: Theme.reducedMotion ? 0.06 : 0.14 // how much wider the halo gets on a full beat
    implicitWidth: 160
    implicitHeight: 160

    Repeater {
        model: 3 // three rings fading outwards: a halo without a blur pass
        Rectangle {
            required property int index
            anchors.centerIn: parent
            width: Math.min(root.width, root.height) * (0.72 + 0.14 * index) * (1 + root.swell * root.pulse * (1 + index * 0.5))
            height: width
            radius: width / 2
            color: "transparent"
            border.width: Math.max(1, width * 0.02)
            border.color: root.color
            opacity: (0.1 + 0.5 * root.pulse) * (1 - index * 0.3)
        }
    }
}
