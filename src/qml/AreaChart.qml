// AreaChart: one or more smooth series over the same window, with faint grid lines, a top label and
// an optional legend. Each series is a Sparkline (C++, repaints only when its values change).
//   AreaChart {
//       series: [{ name: "上传", values: up, color: Theme.chart1 }, { name: "下载", values: down, color: Theme.chart2 }]
//       capacity: 60; maxValue: 0; label: v => HxUtil.formatBytes(v) + "/s"
//   }
// stacked: each series is drawn on top of the ones before it (series[0] at the bottom), so the top edge is the
// total; values of different lengths are aligned at their newest sample.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var series: []
    property int capacity: 0
    property real maxValue: 0
    property int gridLines: 3
    property bool legend: true
    property var label: v => Math.round(v).toString()
    property int chartHeight: 120
    property bool stacked: false
    // stacked: what lies under the chart (a Card by default); each band is laid on it so bands do not mix
    property color stackBase: Theme.card
    spacing: Theme.space2

    // the values each Sparkline draws: as given, or running sums when stacked
    readonly property var drawn: {
        if (!stacked) return series.map(s => s.values || []);
        const out = [];
        let acc = [];
        for (const s of series) {
            const v = s.values || [];
            const n = Math.max(v.length, acc.length);
            const sum = [];
            for (let i = 0; i < n; ++i) {
                const a = acc[i - (n - acc.length)] || 0, b = v[i - (n - v.length)] || 0;
                sum.push(a + b);
            }
            out.push(sum);
            acc = sum;
        }
        return out;
    }
    readonly property real scaleTop: {
        let m = maxValue;
        for (const d of drawn)
            for (const v of d)
                m = Math.max(m, v);
        return m * 1.12 || 1;
    }

    RowLayout {
        visible: root.legend && root.series.length > 0
        spacing: Theme.space4
        Repeater {
            model: root.series
            delegate: RowLayout {
                required property var modelData
                spacing: 6
                Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: modelData.color }
                Text { text: modelData.name || ""; color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption }
            }
        }
    }
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: root.chartHeight
        Repeater {
            model: root.gridLines
            delegate: Rectangle {
                required property int index
                width: parent.width
                height: 1
                y: Math.round(parent.height * index / root.gridLines)
                color: Theme.border
                opacity: 0.6
            }
        }
        Text {
            text: root.label(root.scaleTop)
            color: Theme.textFaint
            font.pixelSize: Theme.fontCaption - 1
            anchors.right: parent.right
            y: 3
        }
        Repeater {
            model: root.series
            delegate: Sparkline {
                required property var modelData
                required property int index
                anchors.fill: parent
                // stacked: the total (last series) is painted first, each lower layer over it
                z: root.stacked ? root.series.length - index : 0
                values: root.drawn[index] || []
                color: modelData.color
                capacity: root.capacity
                maxValue: root.scaleTop / 1.12
                fillOpacity: root.stacked ? 0.32 : index === 0 ? 0.24 : 0.14
                fillBase: root.stacked ? root.stackBase : "transparent"
                showLastPoint: true
            }
        }
    }
}
