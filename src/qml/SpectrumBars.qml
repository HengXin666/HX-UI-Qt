// SpectrumBars: spectrum bars that follow the music: log-spaced bands from an HxAudioAnalyzer, peak caps, rounded.
//   SpectrumBars { analyzer: an; implicitHeight: 120 }                      // bars from the bottom, peak caps
//   SpectrumBars { analyzer: an; style: "mirror" }                          // up and down from the middle
//   SpectrumBars { analyzer: an; style: "center"; showPeaks: false }        // the bass in the middle, mirrored
//   SpectrumBars { values: [0.2, 0.8, 0.5] }                                // any 0..1 values, no analyzer
// One HxSpectrumItem (one draw call); it redraws only when the analyzer publishes a frame, which it does only
// while audio moves. Colours: Theme.brand to Theme.chart2 unless set. Reduced motion keeps the bars (they are data).
import QtQuick

Item {
    id: root
    property HxAudioAnalyzer analyzer: null
    property var values: analyzer ? analyzer.bands : []
    property var peaks: analyzer ? analyzer.peaks : []
    property string style: "bars" // bars | mirror | center
    property bool showPeaks: true
    property bool rounded: true
    property real gap: 0.3
    property color color: Theme.brand
    property color color2: Theme.chart2
    property color peakColor: Theme.textPrimary
    implicitWidth: 320
    implicitHeight: 96

    HxSpectrumItem {
        anchors.fill: parent
        values: root.values
        peaks: root.showPeaks ? root.peaks : []
        mode: root.style === "mirror" ? HxSpectrumItem.Mirror : root.style === "center" ? HxSpectrumItem.Center : HxSpectrumItem.Bars
        color: root.color
        color2: root.color2
        peakColor: root.peakColor
        gap: root.gap
        rounded: root.rounded
        minLength: 2
    }
}
