// ChartLegend: one swatch + name (+ optional value) per series, wrapping onto more lines when narrow. Clicking an
// entry (or Space on a focused one) emits toggled(index) so a chart can hide that series; `hidden` dims entries.
//   ChartLegend { items: [{ name: "下载", color: Theme.chart1, value: "1.2 MB/s" }]; shape: "line" }
// shape: "dot" (pies, scatter, bars) or "line" (line charts). rowHeight: one line of entries, the height a chart keeps
// for a hidden legend (Layout.minimumHeight: rowHeight) so its plot lines up with a neighbour that has one.
import QtQuick

Flow {
    id: root
    property var items: []
    property string shape: "dot"
    property var hidden: []
    property bool interactive: false
    signal toggled(int index)
    readonly property real rowHeight: probe.implicitHeight
    spacing: Theme.space4

    Text { id: probe; visible: false; text: " "; font.pixelSize: Theme.fontSmall } // an entry's line height

    Repeater {
        model: root.items
        delegate: Item {
            id: entry
            required property var modelData
            required property int index
            readonly property bool off: root.hidden.indexOf(index) >= 0
            implicitWidth: row.implicitWidth
            implicitHeight: row.implicitHeight
            opacity: off ? 0.4 : 1
            activeFocusOnTab: root.interactive
            Keys.onSpacePressed: root.toggled(index)
            FocusRing { shown: entry.activeFocus; radius: Theme.radiusSm }
            Row {
                id: row
                spacing: 6
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.shape === "line" ? 10 : 8
                    height: root.shape === "line" ? 2 : 8
                    radius: height / 2
                    color: entry.modelData.color
                }
                Text {
                    text: entry.modelData.name || ""
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSmall
                }
                Text {
                    visible: text.length > 0
                    text: entry.modelData.value !== undefined ? String(entry.modelData.value) : ""
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontSmall
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }
            TapHandler { enabled: root.interactive; onTapped: root.toggled(entry.index) }
        }
    }
}
