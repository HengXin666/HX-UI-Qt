// Metric: a figure card in three lines: label / value (mono) + unit + mini sparkline / delta + hint.
//   Metric { iconName: "cpu"; label: "CPU"; value: "38"; unit: "%"; delta: "-6%"; trend: "down"; invert: true
//            spark: [52, 48, 61, 55, 44, 41, 38]; hint: "近 1 小时" }
// Port of HX-UI 2.33.0 src/components/ui/metric.tsx:118-154 and metric-model.ts:12-35.
//   variant: card (card fill + border; default) | plain (no surface, no padding);  size: sm | default | lg
//   trend: up | down | flat | "" picks the delta arrow and, unless deltaTone is set, its tone: up success, down
//   destructive, flat muted; invert (errors, durations) swaps up and down
//   tone: default | success | warning | destructive | info | muted, tints the value and the sparkline
//   sparkColor: the sparkline colour under tone default (HX-UI --hx-metric-spark), Theme.brand unless set
// Screen readers hear "label value unit, 上升 +12%, hint"; the sparkline is decoration.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

Rectangle {
    id: root
    property string label
    property string value
    property string unit: ""
    property string delta: ""
    property string trend: ""
    property bool invert: false
    property string deltaTone: ""
    property string tone: "default"
    property var spark: []
    property string hint: ""
    property string iconName: ""
    property string variant: "card"
    property string size: "default"
    property color sparkColor: Theme.brand
    // screen reader words for trend (HX-UI TREND_LABEL)
    property var trendLabels: ({ up: "上升", down: "下降", flat: "持平" })

    readonly property string resolvedDeltaTone: trendTone(trend, invert, deltaTone)
    readonly property bool card: variant === "card"
    readonly property int pad: !card ? 0 : size === "sm" ? Theme.space3 : size === "lg" ? Theme.space5 : Theme.space4
    readonly property int valueSize: size === "sm" ? Theme.fontTitle : size === "lg" ? Theme.fontDisplay : Theme.fontStat

    // metric-model.ts:12: the series normalised into w x h (pad above and below), as SVG path data; non-finite values
    // are skipped but keep their x; fewer than 2 points gives empty strings; all equal draws the middle line
    function sparkPath(values, w, h, pad) {
        if (pad === undefined) pad = 1;
        const pts = [];
        for (let i = 0; i < (values ? values.length : 0); ++i)
            if (Number.isFinite(values[i])) pts.push([i, values[i]]);
        if (pts.length < 2 || w <= 0 || h <= 0) return { line: "", area: "" };
        const vs = pts.map(p => p[1]);
        const min = Math.min(...vs), max = Math.max(...vs), span = max - min;
        const first = pts[0][0], last = pts[pts.length - 1][0];
        const x = i => ((i - first) / (last - first)) * w;
        const y = v => span === 0 ? h / 2 : pad + (1 - (v - min) / span) * (h - pad * 2);
        const r = n => Math.round(n * 100) / 100;
        const line = pts.map((p, k) => `${k ? "L" : "M"}${r(x(p[0]))} ${r(y(p[1]))}`).join(" ");
        return { line: line, area: `${line} L${r(x(last))} ${h} L${r(x(first))} ${h} Z` };
    }
    // metric-model.ts:27: an explicit tone wins; else up success, down destructive, flat / none muted; invert swaps
    function trendTone(trend, invert, tone) {
        if (tone) return tone;
        if (trend === "up") return invert ? "destructive" : "success";
        if (trend === "down") return invert ? "success" : "destructive";
        return "muted";
    }
    function toneColor(t, fallback) {
        return t === "success" ? Theme.success : t === "warning" ? Theme.warning : t === "destructive" ? Theme.destructive
             : t === "info" ? Theme.info : t === "muted" ? Theme.textSecondary : fallback;
    }

    Layout.fillWidth: true
    implicitWidth: Math.max(160, col.implicitWidth + 2 * pad)
    implicitHeight: col.implicitHeight + 2 * pad
    radius: card ? (Theme.shellMaterial !== "" ? Theme.shell.radius + 4 : Theme.radiusLg) : 0
    color: card ? Theme.card : "transparent"
    border.width: card ? Theme.hairline : 0
    border.color: Theme.border
    Behavior on color { ColorAnimation { duration: Theme.durFast } }

    Accessible.role: Accessible.StaticText
    Accessible.name: [root.label + " " + root.value + root.unit,
                      (root.trendLabels[root.trend] ? root.trendLabels[root.trend] + " " : "") + root.delta, root.hint]
                     .filter(s => s.trim().length > 0).join(", ")

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: root.pad
        spacing: root.size === "sm" ? Theme.space1 : root.size === "lg" ? Theme.space2 : (Theme.space1 + Theme.space2) / 2

        RowLayout {
            objectName: "metricLabel"
            Layout.fillWidth: true
            spacing: (Theme.space1 + Theme.space2) / 2
            Icon {
                visible: root.iconName !== ""
                name: root.iconName
                size: 14
                color: Theme.textSecondary
                alignText: labelText
            }
            Text {
                id: labelText
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.label
                elide: Text.ElideRight
                color: Theme.textSecondary
                font.pixelSize: Theme.fontCaption
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3
            Row {
                Layout.alignment: Qt.AlignBottom
                spacing: Theme.space1
                Text {
                    id: valueText
                    objectName: "metricValue"
                    text: root.value
                    color: root.toneColor(root.tone, Theme.foreground)
                    font.family: Theme.fontMono
                    font.pixelSize: root.valueSize
                    font.weight: Font.DemiBold
                    font.letterSpacing: root.valueSize * Theme.trackingTitle
                    font.features: { "tnum": 1 }
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }
                Text {
                    visible: root.unit !== ""
                    anchors.baseline: valueText.baseline
                    text: root.unit
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontCaption
                }
            }
            Item { Layout.fillWidth: true; Layout.minimumWidth: 0 }
            Item {
                id: sparkBox
                objectName: "metricSpark"
                visible: root.sparkPath(root.spark, 1, 1).line !== ""
                Accessible.ignored: true
                Layout.alignment: Qt.AlignBottom
                Layout.fillWidth: true
                Layout.minimumWidth: 40
                Layout.maximumWidth: 96
                Layout.preferredHeight: 28
                readonly property color ink: root.toneColor(root.tone, root.sparkColor)
                // the 120 x 32 viewBox's 2 px pad at the drawn height
                readonly property var path: root.sparkPath(root.spark, width, height, 2 * height / 32)
                // one Shape per path (as Icon): the curve renderer keeps a stale PathSvg otherwise
                Repeater {
                    model: sparkBox.visible ? [sparkBox.path] : []
                    Shape {
                        required property var modelData
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1
                            fillColor: Qt.alpha(sparkBox.ink, 0.12)
                            PathSvg { path: modelData.area }
                        }
                        ShapePath {
                            strokeColor: sparkBox.ink
                            strokeWidth: 1.5
                            fillColor: "transparent"
                            joinStyle: ShapePath.RoundJoin
                            capStyle: ShapePath.RoundCap
                            PathSvg { path: modelData.line }
                        }
                    }
                }
            }
        }

        RowLayout {
            visible: root.delta !== "" || root.hint !== ""
            Layout.fillWidth: true
            spacing: (Theme.space1 + Theme.space2) / 2
            Row {
                objectName: "metricDelta"
                visible: root.delta !== ""
                spacing: 2
                readonly property color ink: root.toneColor(root.resolvedDeltaTone, Theme.foreground)
                Icon {
                    visible: root.trend !== ""
                    name: root.trend === "up" ? "arrow-up-right" : root.trend === "down" ? "arrow-down-right" : "arrow-right"
                    size: 12
                    color: parent.ink
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: root.delta
                    color: parent.ink
                    font.pixelSize: Theme.fontCaption
                    font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }
            }
            Text {
                objectName: "metricHint"
                visible: root.hint !== ""
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.hint
                elide: Text.ElideRight
                color: Theme.textSecondary
                font.pixelSize: Theme.fontCaption
            }
        }
    }
}
