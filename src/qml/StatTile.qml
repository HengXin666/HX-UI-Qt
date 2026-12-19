// StatTile: big number with a caption under it (Studio's 性能 metrics), optional unit and trend.
//   StatTile { value: "25.0"; unit: "%"; caption: "当前"; tint: Theme.brand }
//   trend: e.g. "+12%"; trendGood picks green (true) or red (false); empty hides it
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
        spacing: 3
        Text {
            text: root.value
            color: root.tint
            font.pixelSize: root.valueSize
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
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
        visible: text.length > 0
        text: root.caption
        color: Theme.textFaint
        font.pixelSize: Theme.fontCaption
    }
}
