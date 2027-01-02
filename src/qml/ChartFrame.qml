// ChartFrame: the shared frame of the axis charts (LineChart, BarChart, Histogram, ScatterChart, BoxPlot): a value
// axis with nice ticks and hairline grid lines snapped to device pixels, a category / x axis, and the `plot` item the
// chart draws into (children of the frame go into the plot). It also runs the enter animation: `progress` goes 0 → 1
// once when the chart is first shown (Theme.durBase; reduced motion lands on 1), and charts grow from the baseline by it.
//   ChartFrame {
//       id: frame; anchors.fill: parent
//       min: 0; max: 100; ticks: HxChartScale.linearTicks(0, 100, 5); label: v => HxChartScale.format(v, "%")
//       categories: ["一", "二", "三"]                       // band labels under the plot (centred in equal bands)
//       // or xTicks: [{ at: 0.5, text: "12:00" }]           // continuous x: at = 0 .. 1 across the plot
//       Rectangle { y: frame.pos(42); ... }                  // drawn in the plot
//   }
// horizontal: the value axis runs along x (horizontal bars); categories are then listed down the left side.
// xMin / xMax / xTicks / xLabel make a second value axis along x (ScatterChart): xPos(v) maps onto it.
import QtQuick

Item {
    id: root
    property real min: 0
    property real max: 1
    property var ticks: HxChartScale.linearTicks(min, max, 5)
    property var label: v => HxChartScale.format(v)
    property var categories: []
    property var xTicks: []
    property real xMin: 0
    property real xMax: 1
    property bool horizontal: false
    property bool grid: true
    property bool axes: true
    property real progress: 0
    default property alias content: plot.data
    readonly property alias plot: plot
    implicitHeight: 160

    // value → pixel inside the plot along the value axis (y grows down, so max is at the top)
    function pos(v) {
        const t = (v - min) / ((max - min) || 1);
        return horizontal ? plot.width * t : plot.height * (1 - t);
    }
    function xPos(v) { return plot.width * (v - xMin) / ((xMax - xMin) || 1); }
    // the band of category i along the category axis: { start, size }
    function band(i) {
        const n = Math.max(1, categories.length), len = horizontal ? plot.height : plot.width;
        return { start: len * i / n, size: len / n };
    }

    Component.onCompleted: enter.start()
    NumberAnimation {
        id: enter
        target: root; property: "progress"; from: 0; to: 1
        duration: Theme.durBase; easing.type: Easing.OutCubic
    }

    FontMetrics { id: fm; font.pixelSize: Theme.fontCaption; font.features: { "tnum": 1 } }
    readonly property real tickWidth: Math.ceil(ticks.reduce((m, t) => Math.max(m, fm.advanceWidth(label(t))), 0))
    readonly property real catWidth: Math.ceil(categories.reduce((m, c) => Math.max(m, fm.advanceWidth(String(c))), 0))
    readonly property bool hasX: categories.length > 0 || xTicks.length > 0
    readonly property real gutter: !axes ? 0 : horizontal ? catWidth + Theme.space2 : tickWidth + Theme.space2
    readonly property real footer: !axes ? 0 : (horizontal || hasX) ? fm.height + Theme.space1 : 0

    Item {
        id: plot
        x: root.gutter
        y: root.axes ? Math.ceil(fm.height / 2) : 0
        width: Math.max(1, root.width - x - (root.horizontal && root.axes ? root.tickWidth / 2 : 0))
        height: Math.max(1, root.height - y - root.footer)

        Repeater {
            model: root.grid ? root.ticks : []
            delegate: Rectangle {
                required property real modelData
                readonly property bool base: modelData === 0 || modelData === root.min
                z: -1
                x: root.horizontal ? Theme.snap(root.pos(modelData)) : 0
                y: root.horizontal ? 0 : Theme.snap(root.pos(modelData))
                width: root.horizontal ? Theme.hairline : plot.width
                height: root.horizontal ? plot.height : Theme.hairline
                color: base ? Theme.border : Theme.divider
            }
        }
    }
    // value labels: left of the plot (vertical) or under it (horizontal)
    Repeater {
        model: root.axes ? root.ticks : []
        delegate: Text {
            required property real modelData
            x: root.horizontal ? plot.x + root.pos(modelData) - width / 2 : 0
            y: root.horizontal ? plot.y + plot.height + Theme.space1 : plot.y + root.pos(modelData) - height / 2
            width: root.horizontal ? implicitWidth : root.gutter - Theme.space2
            horizontalAlignment: root.horizontal ? Text.AlignHCenter : Text.AlignRight
            text: root.label(modelData)
            color: Theme.textFaint
            font: fm.font
        }
    }
    // category labels: under the bands (vertical) or left of them (horizontal)
    Repeater {
        model: root.axes ? root.categories : []
        delegate: Text {
            required property var modelData
            required property int index
            readonly property var b: root.band(index)
            x: root.horizontal ? 0 : plot.x + b.start + (b.size - width) / 2
            y: root.horizontal ? plot.y + b.start + (b.size - height) / 2 : plot.y + plot.height + Theme.space1
            width: root.horizontal ? root.gutter - Theme.space2 : Math.min(implicitWidth, b.size)
            horizontalAlignment: root.horizontal ? Text.AlignRight : Text.AlignHCenter
            elide: Text.ElideRight
            text: String(modelData)
            color: Theme.textFaint
            font: fm.font
        }
    }
    // continuous x ticks, kept inside the plot at the edges
    Repeater {
        model: root.axes && !root.horizontal ? root.xTicks : []
        delegate: Text {
            required property var modelData
            x: plot.x + Math.max(0, Math.min(plot.width - width, plot.width * modelData.at - width / 2))
            y: plot.y + plot.height + Theme.space1
            text: modelData.text
            color: Theme.textFaint
            font: fm.font
        }
    }
}
