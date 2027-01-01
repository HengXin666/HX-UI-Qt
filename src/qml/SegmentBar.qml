// SegmentBar: one thin bar split into proportional parts, a part per state: a proxy group's alive / dead / untested
// nodes, a disk's use by kind, a test run's passed / failed / skipped.
//   SegmentBar { segments: [{ label: "可用", value: 84, tone: "success" }, { label: "不通", value: 12, tone: "danger" },
//                           { label: "未测", value: 4, tone: "neutral" }]; legend: true }
// tone: brand | success | warning | danger | info | neutral; `color` on a part overrides it. A part of 0 takes no
// room; a part too small to see keeps a dot of `thickness`. Hover names the part under the pointer with its value and
// share (`label` formats the value, default the number). Widths ease with Theme.durBase when the values change (a
// bar created afresh, as in a delegate of a reset model, starts at its values); reduced motion lands at once.
// legend: a dot, label and value per part.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var segments: []
    property int thickness: 4
    property int gap: 2
    property bool legend: false
    property var label: v => String(v)
    // the part under the pointer (-1 none)
    readonly property int hoverIndex: hover.hovered ? indexAt(hover.point.position.x) : -1
    readonly property real total: segments.reduce((sum, s) => sum + Math.max(0, Number(s.value) || 0), 0)
    // x and width of every part, laid out once per change (not per frame)
    readonly property var layout: {
        const values = segments.map(s => Math.max(0, Number(s.value) || 0));
        const shown = values.filter(v => v > 0).length;
        const room = Math.max(0, bar.width - gap * Math.max(0, shown - 1));
        const widths = values.map(v => v > 0 && total > 0 ? Math.max(thickness, room * v / total) : 0);
        // the dots a tiny part keeps come out of the parts wider than a dot
        const excess = widths.reduce((a, w) => a + w, 0) - room;
        const wide = widths.reduce((a, w) => a + (w > thickness ? w - thickness : 0), 0);
        const out = [];
        let x = 0;
        for (let i = 0; i < widths.length; ++i) {
            let w = widths[i];
            if (excess > 0 && wide > 0 && w > thickness) w -= excess * (w - thickness) / wide;
            out.push({ x: x, w: w });
            if (w > 0) x += w + gap;
        }
        return out;
    }
    spacing: Theme.space2

    // restrained: semantic tones are desaturated a step and laid over the track, so a mostly-green bar reads calm
    function quiet(c) { return Qt.hsla(c.hslHue, c.hslSaturation * 0.72, c.hslLightness, Theme.dark ? 0.82 : 0.88); }
    function toneColor(s) {
        if (s.color !== undefined) return s.color;
        switch (s.tone) {
        case "success": return quiet(Theme.success);
        case "warning": return quiet(Theme.warning);
        case "danger": return quiet(Theme.destructive);
        case "info": return quiet(Theme.info);
        case "neutral": return Theme.textFaint;
        }
        return Theme.brand;
    }
    function share(s) { return total > 0 ? Math.round(100 * Math.max(0, Number(s.value) || 0) / total) : 0; }
    function indexAt(x) {
        for (let i = 0; i < layout.length; ++i)
            if (layout[i].w > 0 && x >= layout[i].x - gap / 2 && x < layout[i].x + layout[i].w + gap / 2) return i;
        return -1;
    }

    Accessible.role: Accessible.Indicator
    Accessible.name: segments.map(s => (s.label || "") + " " + root.label(s.value)).join(", ")

    Item {
        id: bar
        Layout.fillWidth: true
        implicitWidth: 200
        implicitHeight: root.thickness

        Rectangle { // the track under an empty bar
            anchors.fill: parent
            radius: height / 2
            color: Theme.muted
            visible: root.total <= 0
        }
        Repeater {
            model: root.segments.length
            delegate: Rectangle {
                id: part
                required property int index
                readonly property var seg: root.segments[index] || ({})
                readonly property var box: root.layout[index] || ({ x: 0, w: 0 })
                objectName: "segment"
                visible: box.w > 0
                x: box.x
                width: box.w
                height: root.hoverIndex === index ? root.thickness + 2 : root.thickness
                y: (bar.height - height) / 2
                radius: height / 2
                color: root.toneColor(seg)
                opacity: root.hoverIndex < 0 || root.hoverIndex === index ? 1 : 0.55
                Behavior on x { enabled: !Theme.reducedMotion; NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
                Behavior on width { enabled: !Theme.reducedMotion; NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
                Behavior on height { enabled: !Theme.reducedMotion; NumberAnimation { duration: Theme.durFast } }
                Behavior on opacity { enabled: !Theme.reducedMotion; NumberAnimation { duration: Theme.durFast } }
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }
        }
        HoverHandler { id: hover }
        Tooltip {
            shown: root.hoverIndex >= 0
            readonly property var seg: root.segments[root.hoverIndex] || ({})
            text: root.hoverIndex < 0 ? "" : (seg.label ? seg.label + " " : "") + root.label(seg.value) + " · " + root.share(seg) + "%"
        }
    }

    Flow {
        Layout.fillWidth: true
        visible: root.legend
        spacing: Theme.space3
        Repeater {
            model: root.legend ? root.segments : []
            delegate: Row {
                required property var modelData
                spacing: Theme.space1
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 8; radius: 4
                    color: root.toneColor(modelData)
                }
                Text {
                    text: (modelData.label || "") + " " + root.label(modelData.value)
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontSmall
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
