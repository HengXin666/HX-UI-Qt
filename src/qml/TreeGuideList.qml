// TreeGuideList: a list hanging off a heading with a thin vertical guide line and ├ / └ elbows into each item
// (chat answers: "已终止的进程列表" and its ports). Items are InlineRuns runs arrays, one per row.
//   TreeGuideList {
//       items: [ [ { text: "端口 5173", bold: true }, { text: ": PID " }, { code: "1468043" } ],
//                [ { text: "端口 5177", bold: true }, { text: ": 未被占用" } ] ]
//   }
// Rows are rowHeight tall; the guide sits guideX px in and the text starts indent px in. Not focusable.
import QtQuick

Column {
    id: root
    property var items: []
    property int rowHeight: 30
    property int guideX: 9
    property int indent: 28
    property color guideColor: Theme.borderStrong

    Repeater {
        model: root.items
        delegate: Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool last: index === root.items.length - 1
            width: root.width
            height: root.rowHeight
            // the vertical guide: full height, or down to the elbow on the last row (└)
            Rectangle {
                x: root.guideX
                width: 1
                height: row.last ? row.height / 2 : row.height
                color: root.guideColor
            }
            Rectangle {
                x: root.guideX
                y: row.height / 2
                width: root.indent - root.guideX - 6
                height: 1
                color: root.guideColor
            }
            InlineRuns {
                x: root.indent
                width: row.width - x
                runs: row.modelData
                lineHeight: root.rowHeight
            }
        }
    }
}
