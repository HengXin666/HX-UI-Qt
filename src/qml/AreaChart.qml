// AreaChart: one or more smooth series over the same window, with faint grid lines, a top label and
// an optional legend. Each series is a Sparkline (C++, repaints only when its values change).
//   AreaChart {
//       series: [{ name: "上传", values: up, color: Theme.chart1 }, { name: "下载", values: down, color: Theme.chart2 }]
//       capacity: 60; maxValue: 0; label: v => HxUtil.formatBytes(v) + "/s"
//   }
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
    spacing: Theme.space2

    readonly property real scaleTop: {
        let m = maxValue;
        for (const s of series)
            for (const v of (s.values || []))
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
                values: modelData.values || []
                color: modelData.color
                capacity: root.capacity
                maxValue: root.scaleTop / 1.12
                fillOpacity: index === 0 ? 0.24 : 0.14
                showLastPoint: true
            }
        }
    }
}
