// 数据可视化 · 图表动效: ChartEffects on the charts (snapping crosshair + value pill, light sweep on entry, hover glow,
// particle morph on a data swap) with the four Theme switches, a Sparkline carrying the layer by hand and a
// DecodeText total. "换一组数据" swaps every chart's data (the particle morph), "重播入场" reruns the sweep.
//   ChartFxDemo { Layout.fillWidth: true }
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Card {
    id: demo
    property int set: 0
    readonly property var days: ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
    readonly property var up: set ? Demo.series(61, 24, 52, 30, 8, 96) : Demo.series(19, 24, 38, 22, 6, 90)
    readonly property var down: set ? Demo.series(67, 24, 30, 18, 4, 80) : Demo.series(23, 24, 58, 20, 10, 95)
    readonly property var bars: set ? [31, 18, 24, 12, 27, 9, 15] : [12, 22, 17, 29, 14, 33, 26]
    readonly property var slices: set ? [{ name: "直连", value: 18 }, { name: "代理", value: 46 }, { name: "拦截", value: 9 }]
                                      : [{ name: "直连", value: 41 }, { name: "代理", value: 27 }, { name: "拦截", value: 6 }]
    readonly property var charts: [line, bar, donut, gauge, radar, sparkFx]
    function pin() { // screenshots: hold the crosshair as if hovered
        line.effects.pin = Qt.point(line.width * 0.62, 60);
        bar.effects.pin = Qt.point(bar.width * 0.7, 40);
        donut.effects.pin = Qt.point(40, 30);
    }
    function unpin() { for (const c of [line, bar, donut]) c.effects.pin = Qt.point(-1, -1); }
    Layout.fillWidth: true
    title: "图表动效 · ChartEffects"
    subtitle: "悬停: 准星吸附曲线 + 数值胶囊, 指针附近的光; 入场: 一道光扫过; 换数据: 粒子散开再重组"
    actions: [ RowLayout {
        spacing: Theme.space2
        Button { size: "sm"; text: "换一组数据"; iconName: "shuffle"; onClicked: demo.set = 1 - demo.set }
        Button { size: "sm"; text: "重播入场"; iconName: "rotate-ccw"; onClicked: { for (const c of demo.charts) (c.effects || c).start(); } }
    } ]

    RowLayout { // the Theme switches: every chart in the app follows them
        spacing: Theme.space4
        Repeater {
            model: [{ k: "chartCrosshair", t: "准星" }, { k: "chartReveal", t: "入场扫光" }, { k: "chartHoverGlow", t: "悬停光" },
                    { k: "chartParticles", t: "粒子换数据" }]
            delegate: RowLayout {
                required property var modelData
                spacing: Theme.space2
                ToggleSwitch { checked: Theme[modelData.k]; onToggled: Theme[modelData.k] = checked }
                Text { text: modelData.t; color: Theme.textPrimary; font.pixelSize: Theme.fontSmall }
            }
        }
        Item { Layout.fillWidth: true }
        Text { text: "合计"; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
        DecodeText { value: "¥ " + (demo.bars.reduce((a, b) => a + b, 0) * 1337).toLocaleString(Qt.locale("en_US"), "f", 2); font.pixelSize: Theme.fontLarge }
    }
    RowLayout { // both charts keep a legend row (legendSpace), so their plots share top and baseline
        spacing: Theme.space5
        Layout.fillWidth: true
        LineChart {
            id: line
            Layout.fillWidth: true
            Layout.preferredWidth: 3
            Layout.alignment: Qt.AlignTop
            series: [{ name: "上行", values: demo.up }, { name: "下行", values: demo.down }]
            labels: Array.from({ length: 24 }, (_, i) => i + "时")
            unit: "%"; yMin: 0; yMax: 100; area: true; chartHeight: 150
        }
        BarChart {
            id: bar
            Layout.fillWidth: true
            Layout.preferredWidth: 2
            Layout.alignment: Qt.AlignTop
            categories: demo.days
            series: [{ name: "请求", values: demo.bars }]
            chartHeight: 150
        }
    }
    RowLayout {
        spacing: Theme.space6
        DonutChart { id: donut; slices: demo.slices; size: 120; legend: false; centerCaption: "流量" }
        RadialGauge { id: gauge; value: demo.set ? 38 : 72; unit: "%"; caption: "CPU"; size: 120 }
        RadarChart {
            id: radar
            Layout.preferredWidth: 200
            size: 130
            axes: ["延迟", "带宽", "稳定", "价格", "节点"]
            series: [{ name: "当前", values: demo.set ? [4, 7, 9, 3, 6] : [8, 5, 6, 7, 4] }]
            maxValue: 10
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.space1
            Text { text: "Sparkline + ChartEffects"; color: Theme.textSecondary; font.pixelSize: Theme.fontCaption }
            Item {
                Layout.fillWidth: true
                implicitHeight: 64
                Sparkline {
                    id: spark
                    anchors.fill: parent
                    values: demo.up
                    color: Theme.chart3
                    fillOpacity: 0.14
                    exactScale: true
                    minValue: 0
                    maxValue: 100
                }
                ChartEffects {
                    id: sparkFx
                    anchors.fill: parent
                    source: spark
                    dataKey: demo.up
                    valueText: v => HxChartScale.format(v, "%")
                    marks: seriesMarks(demo.up, spark.width, spark.height, 0, 100, Theme.chart3)
                }
            }
        }
    }
}
