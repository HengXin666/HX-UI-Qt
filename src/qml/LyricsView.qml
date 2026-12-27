// LyricsView: synced lyrics. The line being sung is bright, the lines after it dim; when the song reaches the next
// line the rows slide up to it. A click on a line asks to seek there.
//   LyricsView { lines: [{ time: 12.4, text: "..." }, ...]; position: player.position; rows: 2
//                onSeekRequested: s => player.seek(s) }
// lines: sorted by time, in seconds; an empty text is an instrumental gap. position: seconds. The view only needs a
// new position when a line starts: a host that extrapolates the position itself can wake once at `nextTime`
// (seconds, -1 after the last line) instead of on every frame. `current` is -1 before the first line, which then
// waits dim on the first row. anchor "top" keeps the current line on the first row, "center" in the middle.
// color / dimColor default to the app theme; on the black island pass white and a translucent white.
import QtQuick

Item {
    id: root
    property var lines: []
    property real position: 0
    property int rows: 3
    property string anchor: "top"
    property int fontSize: Theme.fontBody
    property int rowHeight: Math.round(fontSize * 1.6)
    property int horizontalAlignment: Text.AlignLeft
    property color color: Theme.foreground
    property color dimColor: Theme.mutedForeground
    property bool seekable: true
    readonly property int current: priv.indexAt(position)
    readonly property real nextTime: current + 1 < lines.length ? Number(lines[current + 1].time) : -1
    signal seekRequested(real seconds)

    implicitWidth: 320
    implicitHeight: rows * rowHeight
    clip: true

    QtObject {
        id: priv
        // last line whose time has come, by binary search; -1 before the first
        function indexAt(t) {
            let lo = 0, hi = root.lines.length - 1, found = -1;
            while (lo <= hi) {
                const mid = (lo + hi) >> 1;
                if (Number(root.lines[mid].time) <= t) {
                    found = mid;
                    lo = mid + 1;
                } else {
                    hi = mid - 1;
                }
            }
            return found;
        }
    }

    ListView {
        id: list
        anchors.fill: parent
        interactive: false
        model: root.lines
        currentIndex: Math.max(0, root.current)
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: root.anchor === "center" ? Math.round((height - root.rowHeight) / 2) : 0
        preferredHighlightEnd: preferredHighlightBegin + root.rowHeight
        highlightFollowsCurrentItem: true
        highlightMoveVelocity: -1
        highlightMoveDuration: Theme.durBase
        delegate: Text {
            id: line
            required property var modelData
            required property int index
            readonly property bool sung: index === root.current
            width: list.width
            height: root.rowHeight
            text: modelData.text || ""
            color: sung ? root.color : root.dimColor
            font.pixelSize: root.fontSize
            font.weight: sung ? Font.DemiBold : Font.Normal
            horizontalAlignment: root.horizontalAlignment
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            Accessible.role: Accessible.StaticText
            Behavior on color { ColorAnimation { duration: Theme.durBase } }
            TapHandler {
                enabled: root.seekable && line.text !== ""
                cursorShape: Qt.PointingHandCursor
                onTapped: root.seekRequested(Number(line.modelData.time))
            }
        }
    }
}
