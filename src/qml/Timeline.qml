// Timeline: a vertical run of nodes joined by a rail; each entry is title / who / time / text, the tone tints the
// node only, the last entry has no rail below it.
//   Timeline { items: [ { title: "生成排期草稿", who: "规划 Agent", time: "09:40", tone: "success", text: "..." },
//                       { title: "正在重跑测试", who: "开发组 Agent", time: "刚刚", live: true } ] }
// Port of HX-UI 2.33.0 src/components/ui/timeline.tsx:7-106.
//   items[i]: title, text, time, who, tone (default | success | warning | destructive | info | muted),
//             iconName (a Lucide icon in a ringed 20 px node instead of the dot), live (the node's ring pulses)
//   density: default | compact (space under each entry);  timePosition: end (title row's end) | start (a column left
//   of the node, log style);  toneLabels: screen reader words per tone, merged over the defaults
//   dotColor / railColor: the default node and the rail (HX-UI --hx-timeline-dot / --hx-timeline-rail)
// The live ring stops when hidden and under reduced motion (no ring then).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var items: []
    property string density: "default"
    property string timePosition: "end"
    property var toneLabels: ({})
    property color dotColor: Theme.brand
    property color railColor: Theme.border
    readonly property var labels: Object.assign({ default: "", success: "成功", warning: "注意", destructive: "失败",
                                                  info: "提示", muted: "" }, toneLabels)

    function toneColor(t, fallback) {
        return t === "success" ? Theme.success : t === "warning" ? Theme.warning : t === "destructive" ? Theme.destructive
             : t === "info" ? Theme.info : t === "muted" ? Theme.textSecondary : fallback;
    }

    spacing: 0
    Accessible.role: Accessible.List

    Repeater {
        model: root.items
        delegate: RowLayout {
            id: entry
            required property var modelData
            required property int index
            readonly property string tone: modelData.tone || "default"
            readonly property bool last: index === root.items.length - 1
            readonly property bool live: !!modelData.live
            readonly property string time: modelData.time !== undefined ? String(modelData.time) : ""
            readonly property string who: modelData.who !== undefined ? String(modelData.who) : ""
            readonly property string body: modelData.text !== undefined ? String(modelData.text) : ""
            objectName: "timelineItem" + index
            Layout.fillWidth: true
            spacing: Theme.space3
            Accessible.role: Accessible.ListItem
            Accessible.name: [String(modelData.title) + (root.labels[tone] ? ", " + root.labels[tone] : "")
                              + (live ? ", 进行中" : ""), who, time, body].filter(s => s !== "").join(", ")

            Text {
                visible: root.timePosition === "start"
                Layout.preferredWidth: 56
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 1
                horizontalAlignment: Text.AlignRight
                text: entry.time
                color: Theme.textSecondary
                font.pixelSize: Theme.fontCaption
                font.features: { "tnum": 1 }
                lineHeightMode: Text.FixedHeight
                lineHeight: 20
            }

            Item {
                id: node
                Accessible.ignored: true
                Layout.preferredWidth: 16
                Layout.fillHeight: true
                readonly property color ink: root.toneColor(entry.tone, root.dotColor)
                readonly property bool hasIcon: !!entry.modelData.iconName
                readonly property real nodeBottom: hasIcon ? 19 : 15

                Rectangle {
                    visible: node.hasIcon
                    objectName: "timelineIconNode"
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -1
                    width: 20; height: 20; radius: 10
                    color: Theme.background
                    border.width: 1
                    border.color: Theme.border
                    Icon {
                        anchors.centerIn: parent
                        name: entry.modelData.iconName || ""
                        size: 12
                        color: root.toneColor(entry.tone, Theme.foreground)
                    }
                }
                Item {
                    visible: !node.hasIcon
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 7
                    width: 8; height: 8
                    Rectangle {
                        id: ring
                        objectName: "timelinePulse"
                        visible: entry.live && !Theme.reducedMotion
                        anchors.fill: parent
                        radius: 4
                        color: node.ink
                        scale: 0.8
                        opacity: 0.7
                        // HX-UI --animate-pulse-ring: 2 s, scale 0.8 -> 2.2, fading out, ease-out
                        ParallelAnimation {
                            running: ring.visible && entry.visible && (entry.Window.window ? entry.Window.window.visible : false)
                            loops: Animation.Infinite
                            onStopped: { ring.scale = 0.8; ring.opacity = 0.7; }
                            NumberAnimation { target: ring; property: "scale"; from: 0.8; to: 2.2; duration: 2000
                                              easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                            NumberAnimation { target: ring; property: "opacity"; from: 0.7; to: 0; duration: 2000
                                              easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                        }
                    }
                    Rectangle {
                        objectName: "timelineDot"
                        anchors.fill: parent
                        radius: 4
                        color: node.ink
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    }
                }
                Rectangle {
                    objectName: "timelineRail"
                    visible: !entry.last
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: node.nodeBottom + 4
                    width: 1
                    height: Math.max(0, parent.height - y + 3)
                    color: root.railColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignTop
                Layout.bottomMargin: root.density === "compact" ? Theme.space3 : Theme.space5
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    Text {
                        objectName: "timelineTitle"
                        Layout.minimumWidth: 0
                        Layout.alignment: Qt.AlignBaseline
                        text: String(entry.modelData.title)
                        elide: Text.ElideRight
                        color: Theme.foreground
                        font.pixelSize: Theme.fontBody
                        font.weight: Font.Medium
                        lineHeightMode: Text.FixedHeight
                        lineHeight: 20
                    }
                    Text {
                        visible: entry.who !== ""
                        Layout.minimumWidth: implicitWidth
                        Layout.alignment: Qt.AlignBaseline
                        text: entry.who
                        elide: Text.ElideRight
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontCaption
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        objectName: "timelineTime"
                        visible: root.timePosition === "end" && entry.time !== ""
                        Layout.minimumWidth: implicitWidth
                        Layout.alignment: Qt.AlignBaseline
                        text: entry.time
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontCaption
                        font.features: { "tnum": 1 }
                    }
                }
                Text {
                    visible: entry.body !== ""
                    Layout.fillWidth: true
                    text: entry.body
                    wrapMode: Text.Wrap
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontBody
                }
            }
        }
    }
}
