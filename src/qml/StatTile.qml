// StatTile: big number with a caption under it (Studio's 性能 metrics), optional unit and trend.
//   StatTile { value: "25.0"; unit: "%"; caption: "当前"; tint: Theme.brand }
//   trend: e.g. "+12%"; trendGood picks green (true) or red (false); empty hides it
// A value wider than the tile elides (full text in a tooltip) instead of running past the tile.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string value
    property string unit: ""
    property string caption: ""
    property color tint: Theme.foreground
    property string trend: ""
    property bool trendGood: true
    property int valueSize: Theme.fontStat
    spacing: 1

    RowLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: 3
        Text {
            id: valueText
            // grows to its natural width (from metrics: an elided Text reports a smaller implicitWidth) and no
            // further, so the unit stays beside it; shrinks and elides when the tile is narrow
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredWidth: Math.ceil(valueMetrics.advanceWidth) + 1
            Layout.maximumWidth: Layout.preferredWidth
            elide: Text.ElideRight
            TextMetrics { id: valueMetrics; font: valueText.font; text: root.value }
            text: root.value
            color: root.tint
            font.pixelSize: root.valueSize
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            HoverHandler { id: valueHover; enabled: valueText.truncated }
            Tooltip { text: root.value + root.unit; shown: valueHover.hovered && valueText.truncated }
        }
        Text {
            visible: root.unit.length > 0
            text: root.unit
            color: root.tint
            opacity: 0.8
            font.pixelSize: Math.round(root.valueSize * 0.64)
            font.weight: Font.DemiBold
            Layout.alignment: Qt.AlignBaseline
        }
        Badge {
            visible: root.trend.length > 0
            text: root.trend
            tone: root.trendGood ? "success" : "danger"
            iconName: root.trend.startsWith("-") ? "arrow-down" : "arrow-up"
            Layout.leftMargin: 6
            Layout.alignment: Qt.AlignVCenter
        }
    }
    Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        elide: Text.ElideRight
        visible: text.length > 0
        text: root.caption
        color: Theme.textFaint
        font.pixelSize: Theme.fontCaption
    }
}
