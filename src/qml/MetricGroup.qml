// MetricGroup: a row of Metric cards that wraps into equal columns at least minColumnWidth wide.
//   MetricGroup { Metric { label: "CPU"; value: "38"; unit: "%" }  Metric { label: "打开的 PR"; value: "12" } }
// Port of HX-UI 2.33.0 src/components/ui/metric.tsx:157-159 (grid auto-fill, minmax(--hx-metric-min 10rem, 1fr),
// gap-3): columns = as many as fit, each cell the same width, a short last row keeps that width (no stretch),
// and cards in one row share the tallest card's height.
import QtQuick
import QtQuick.Layouts

GridLayout {
    id: root
    property int minColumnWidth: 160
    readonly property int gap: Theme.space3
    readonly property real cellWidth: Math.max(0, (width - (columns - 1) * gap) / columns)

    Layout.fillWidth: true
    // the cells' widths follow this width, so the children's sizes must not cap it
    Layout.maximumWidth: Number.POSITIVE_INFINITY
    columns: Math.max(1, Math.floor((width + gap) / (minColumnWidth + gap)))
    columnSpacing: gap
    rowSpacing: gap

    function place() {
        for (const c of children) {
            c.Layout.fillWidth = false;
            c.Layout.fillHeight = true;
            c.Layout.preferredWidth = Qt.binding(() => root.cellWidth);
            c.Layout.minimumWidth = 0;
        }
    }
    onChildrenChanged: place()
    Component.onCompleted: place()
}
