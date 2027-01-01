// InlineRuns: one line of rich chat text built from runs: plain text, bold text and inline mono code chips
// (a muted rounded fill behind monospace digits, e.g. "PID 1468043"). Use it where Text's rich text can't pad a
// code span. Runs wrap as whole runs when the line is too narrow.
//   InlineRuns { runs: [ { text: "端口 5173", bold: true }, { text: ":  PID " }, { code: "1468043" }, { text: " (node)" } ] }
// Run keys: text (with bold / color) or code. Not focusable.
import QtQuick

Flow {
    id: root
    property var runs: []
    property int textSize: Theme.fontBody
    property color textColor: Theme.textPrimary
    property int lineHeight: 30
    spacing: 0

    Repeater {
        model: root.runs
        delegate: Item {
            id: run
            required property var modelData
            readonly property bool code: modelData.code !== undefined
            width: code ? chip.width + 4 : label.implicitWidth
            height: root.lineHeight
            Rectangle {
                id: chip
                visible: run.code
                x: 2
                anchors.verticalCenter: parent.verticalCenter
                width: codeText.implicitWidth + 8
                height: 20
                radius: 4
                color: Theme.muted
                Text {
                    id: codeText
                    anchors.centerIn: parent
                    text: run.code ? run.modelData.code : ""
                    color: root.textColor
                    font.family: Theme.fontMono
                    font.pixelSize: root.textSize - 1
                }
            }
            Text {
                id: label
                visible: !run.code
                anchors.verticalCenter: parent.verticalCenter
                text: run.code ? "" : run.modelData.text
                color: run.modelData.color !== undefined ? run.modelData.color : root.textColor
                font.pixelSize: root.textSize
                font.weight: run.modelData.bold ? Font.DemiBold : Font.Normal
                // body ink sits a touch below bold ink (Open Vetta: ~95 %)
                opacity: run.modelData.bold || run.modelData.color !== undefined ? 1 : 0.94
            }
        }
    }
}
