// Oscilloscope: the analyzer's waveform as a line (zero-crossing triggered, so a steady tone stands still).
//   Oscilloscope { analyzer: an; implicitHeight: 64 }
//   Oscilloscope { values: someSamples; color: Theme.chart3; lineWidth: 1.5 }    // any -1..1 series
// One HxSpectrumItem in Wave mode; it redraws only when the analyzer publishes a frame.
import QtQuick

Item {
    id: root
    property HxAudioAnalyzer analyzer: null
    property var values: analyzer ? analyzer.waveform : []
    property color color: Theme.brand
    property color color2: Theme.chart2
    property real lineWidth: 2
    property bool showAxis: true
    implicitWidth: 320
    implicitHeight: 64

    Rectangle {
        visible: root.showAxis
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 1
        color: Theme.divider
    }
    HxSpectrumItem {
        anchors.fill: parent
        mode: HxSpectrumItem.Wave
        values: root.values
        color: root.color
        color2: root.color2
        lineWidth: root.lineWidth
    }
}
