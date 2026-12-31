// SpeedGraph: a rolling download / upload speed graph over a time window, for a task or the whole app.
//   SpeedGraph { down: stats.downHistory; up: stats.upHistory; windowSeconds: 60; sampleSeconds: 1 }   // bytes / s
// An AreaChart underneath: a y axis of nice byte steps (yTickBase 1024, labels via HxUtil.formatSpeed: B/s, KB/s,
// MB/s), an x axis of seconds ago, hover (or focus + Left / Right) for a tooltip with both speeds at that moment.
// Only the newest windowSeconds / sampleSeconds samples are drawn; push a sample and the line scrolls one slot, the
// scale glides to a new peak (Theme.durBase). Leave `up` empty (or showUp false) for a download-only graph.
// summary: the peak and average of each direction in the window, under the chart.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var down: []
    property var up: []
    property real windowSeconds: 60
    property real sampleSeconds: 1
    property bool showUp: true
    property bool summary: true
    property bool legend: true
    property int chartHeight: 120
    property color downColor: Theme.chart2
    property color upColor: Theme.chart1
    property string downName: "下载"
    property string upName: "上传"
    property alias hoverIndex: chart.hoverIndex
    readonly property int capacity: Math.max(2, Math.round(windowSeconds / Math.max(0.001, sampleSeconds)) + 1)
    readonly property var downShown: (down || []).slice(-capacity)
    readonly property var upShown: showUp ? (up || []).slice(-capacity) : []
    spacing: Theme.space2
    activeFocusOnTab: false

    function stats(values) {
        let peak = 0, sum = 0, n = 0;
        for (const v of values)
            if (typeof v === "number" && isFinite(v)) { peak = Math.max(peak, v); sum += v; ++n; }
        return { peak: peak, mean: n ? sum / n : 0, n: n };
    }
    readonly property var downStats: stats(downShown)
    readonly property var upStats: stats(upShown)

    AreaChart {
        id: chart
        Layout.fillWidth: true
        chartHeight: root.chartHeight
        capacity: root.capacity
        sampleSeconds: root.sampleSeconds
        legend: root.legend
        yTickBase: 1024
        label: v => HxUtil.formatSpeed(v)
        series: {
            const s = [{ name: root.downName, values: root.downShown, color: root.downColor }];
            if (root.showUp && (root.up || []).length) s.push({ name: root.upName, values: root.upShown, color: root.upColor });
            return s;
        }
    }

    Flow {
        visible: root.summary && root.downStats.n > 0
        Layout.fillWidth: true
        Layout.preferredWidth: 0 // wraps to the chart's width instead of widening it
        spacing: Theme.space4
        Repeater {
            model: root.summary ? [
                { name: "峰值", icon: "arrow-down", color: root.downColor, v: root.downStats.peak, on: true },
                { name: "平均", icon: "arrow-down", color: root.downColor, v: root.downStats.mean, on: true },
                { name: "峰值", icon: "arrow-up", color: root.upColor, v: root.upStats.peak, on: root.upStats.n > 0 },
                { name: "平均", icon: "arrow-up", color: root.upColor, v: root.upStats.mean, on: root.upStats.n > 0 }
            ].filter(e => e.on) : []
            delegate: Row {
                required property var modelData
                spacing: 4
                Text { text: modelData.name; color: Theme.textFaint; font.pixelSize: Theme.fontCaption }
                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 12; color: modelData.color }
                Text {
                    text: HxUtil.formatSpeed(modelData.v)
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontCaption
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
