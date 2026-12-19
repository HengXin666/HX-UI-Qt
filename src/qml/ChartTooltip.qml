// ChartTooltip: the hover card of a chart: a title (the x position) and one row per series with its colour
// swatch, name and formatted value; an optional total row under a rule. Positioned by the chart that owns it.
//   ChartTooltip { title: "12s"; rows: [{ name: "下载", color: Theme.chart2, value: "1.2 MB/s" }]; total: "" }
import QtQuick
import QtQuick.Layouts

PopupSurface {
    id: root
    property string title
    property var rows: []
    property string total: ""
    radius: Theme.radiusSm
    implicitWidth: col.implicitWidth + 2 * Theme.space3
    implicitHeight: col.implicitHeight + 2 * Theme.space2
    width: implicitWidth
    height: implicitHeight

    ColumnLayout {
        id: col
        anchors.centerIn: parent
        spacing: 3
        Text {
            text: root.title
            color: Theme.mutedForeground
            font.pixelSize: Theme.fontCaption
            font.features: { "tnum": 1 }
        }
        GridLayout {
            columns: 3
            columnSpacing: Theme.space2
            rowSpacing: 2
            Repeater {
                model: root.rows
                delegate: Rectangle {
                    required property var modelData
                    Layout.row: index
                    Layout.column: 0
                    required property int index
                    implicitWidth: 8
                    implicitHeight: 8
                    radius: 4
                    color: modelData.color
                }
            }
            Repeater {
                model: root.rows
                delegate: Text {
                    required property var modelData
                    required property int index
                    Layout.row: index
                    Layout.column: 1
                    text: modelData.name || ""
                    color: Theme.popoverForeground
                    font.pixelSize: Theme.fontSmall
                }
            }
            Repeater {
                model: root.rows
                delegate: Text {
                    required property var modelData
                    required property int index
                    Layout.row: index
                    Layout.column: 2
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: modelData.value
                    color: Theme.popoverForeground
                    font.pixelSize: Theme.fontSmall
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }
        }
        Rectangle {
            visible: root.total.length > 0
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }
        RowLayout {
            visible: root.total.length > 0
            Layout.fillWidth: true
            Text { text: "合计"; color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall; Layout.fillWidth: true }
            Text {
                text: root.total
                color: Theme.popoverForeground
                font.pixelSize: Theme.fontSmall
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
        }
    }
}
