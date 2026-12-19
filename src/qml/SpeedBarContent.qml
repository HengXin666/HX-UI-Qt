// SpeedBarContent: the face of the floating speed window (SpeedBar): ↑ and ↓ rates with units and a tiny sparkline
// of the last minute, on a rounded pill. Usable on its own (a status bar, a preview in settings).
//   SpeedBarContent { up: 1.2e6; down: 8e6; upValues: hist.ups; downValues: hist.downs }
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property real up: 0              // bytes per second
    property real down: 0
    property var upValues: []        // recent samples, oldest first (Sparkline)
    property var downValues: []
    property int capacity: 60
    property bool showGraph: true
    property bool offline: false

    function rate(v) { return HxUtil.formatBytes(Math.max(0, v)) + "/s"; }

    implicitWidth: row.implicitWidth + 2 * Theme.space3
    implicitHeight: 34
    radius: height / 2
    color: Theme.dark ? Qt.rgba(0.07, 0.07, 0.08, 0.92) : Qt.rgba(1, 1, 1, 0.94)
    border.color: Theme.border

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.space2

        Repeater {
            model: [{ icon: "arrow-up", tint: Theme.chart1, key: "up" }, { icon: "arrow-down", tint: Theme.chart2, key: "down" }]
            delegate: RowLayout {
                required property var modelData
                spacing: 3
                Icon { name: modelData.icon; size: 13; color: root.offline ? Theme.textFaint : modelData.tint }
                Text {
                    // fixed width for the longest "999.9 KB/s" so the pill does not jitter as digits change
                    Layout.preferredWidth: wide.advanceWidth
                    text: root.offline ? "—" : root.rate(modelData.key === "up" ? root.up : root.down)
                    color: root.offline ? Theme.textFaint : Theme.foreground
                    font.pixelSize: Theme.fontSmall + 1
                    font.family: Theme.fontMono
                    font.weight: Font.Medium
                    horizontalAlignment: Text.AlignRight
                    TextMetrics { id: wide; font.pixelSize: Theme.fontSmall + 1; font.family: Theme.fontMono; text: "999.9 KB/s" }
                }
            }
        }
        Item {
            visible: root.showGraph
            Layout.preferredWidth: 54
            Layout.preferredHeight: 20
            Sparkline {
                anchors.fill: parent
                values: root.downValues
                capacity: root.capacity
                color: Theme.chart2
                lineWidth: 1.3
                fillOpacity: 0.22
                maxValue: Math.max(1, dataMax, upLine.dataMax)
            }
            Sparkline {
                id: upLine
                anchors.fill: parent
                values: root.upValues
                capacity: root.capacity
                color: Theme.chart1
                lineWidth: 1.1
                fillOpacity: 0
            }
        }
    }
}
