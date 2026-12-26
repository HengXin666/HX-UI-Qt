// SeekBar: a horizontal media seek bar: played part, buffered ranges, chapter marks, hover time, drag to seek.
//   SeekBar { Layout.fillWidth: true; position: player.position; duration: player.duration
//             buffered: [{ start: 0, end: 95 }]; chapters: [{ time: 90, title: "OP" }, 1320]
//             onSeekRequested: s => player.seek(s) }
// Times are seconds. seekRequested(seconds) fires on press and live while dragging (`pressed` is true then);
// during a drag the bar shows the dragged time, not `position`. Hovering shows a time card above the cursor
// (with the chapter's title); previewDelegate puts a Component above it, e.g. a thumbnail frame: its root may
// declare `property real time` and `property string chapter`, kept up to date. formatTime(seconds) makes the
// card text (default h:mm:ss through HxUtil.formatDuration). Keys: Left / Right step by `step`, Shift x6,
// Home / End. The same bar works as a plain slider (duration: 1, step: 0.05, formatTime: v => ...).
import QtQuick

Item {
    id: root
    property real position: 0
    property real duration: 0
    property var buffered: [] // [{ start, end }] in seconds
    property var chapters: [] // [seconds] or [{ time, title }]
    property real step: 5
    property Component previewDelegate: null
    property var formatTime: s => HxUtil.formatDuration(s, root.duration)
    property bool showTooltip: true
    property color fillColor: Theme.brand
    readonly property bool pressed: area.pressed
    readonly property bool hovered: area.containsMouse
    readonly property real hoverTime: priv.timeAt(area.mouseX)
    readonly property real shownPosition: area.pressed ? priv.dragTime : position
    signal seekRequested(real seconds)

    implicitWidth: 320
    implicitHeight: 20
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.45

    QtObject {
        id: priv
        property real dragTime: 0
        property bool mouseFocus: false
        readonly property real thickness: area.containsMouse || area.pressed || root.activeFocus ? 6 : 4
        function frac(t) { return root.duration > 0 ? Math.max(0, Math.min(1, t / root.duration)) : 0; }
        function timeAt(x) { return root.duration > 0 ? Math.max(0, Math.min(1, x / Math.max(1, root.width))) * root.duration : 0; }
        function chapterTime(c) { return typeof c === "number" ? c : (c && c.time !== undefined ? Number(c.time) : NaN); }
        function chapterAt(t) {
            let title = "";
            for (let i = 0; i < root.chapters.length; ++i) {
                const c = root.chapters[i], ct = chapterTime(c);
                if (ct <= t && typeof c === "object" && c.title)
                    title = c.title;
            }
            return title;
        }
        function seek(t) {
            dragTime = Math.max(0, Math.min(root.duration, t));
            root.seekRequested(dragTime);
        }
    }

    Item {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: priv.thickness
        Behavior on height { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theme.muted
            border.color: Theme.border
            clip: true
            Repeater {
                model: root.buffered
                delegate: Rectangle {
                    required property var modelData
                    x: priv.frac(modelData.start) * track.width
                    width: Math.max(0, priv.frac(modelData.end) * track.width - x)
                    height: track.height
                    color: Theme.borderStrong
                }
            }
            Rectangle {
                width: priv.frac(root.shownPosition) * track.width
                height: track.height
                radius: height / 2
                color: root.fillColor
            }
            Repeater {
                model: root.duration > 0 ? root.chapters : []
                delegate: Rectangle {
                    required property var modelData
                    readonly property real t: priv.chapterTime(modelData)
                    visible: t > 0 && t < root.duration
                    x: Math.round(priv.frac(t) * track.width) - 1
                    width: 2
                    height: track.height
                    color: Theme.background
                }
            }
        }
        Rectangle {
            id: knob
            readonly property bool shown: area.containsMouse || area.pressed || root.activeFocus
            x: priv.frac(root.shownPosition) * track.width - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            radius: 7
            color: root.fillColor
            border.width: 2
            border.color: Theme.background
            scale: shown ? 1 : 0
            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            FocusRing { shown: root.activeFocus && !priv.mouseFocus; radius: width / 2 + 3 }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -4
        anchors.bottomMargin: -4
        hoverEnabled: true
        preventStealing: true
        enabled: root.duration > 0
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => {
            priv.mouseFocus = true;
            root.forceActiveFocus(Qt.MouseFocusReason);
            priv.seek(priv.timeAt(mouse.x));
        }
        onPositionChanged: mouse => { if (pressed) priv.seek(priv.timeAt(mouse.x)); }
    }

    onActiveFocusChanged: if (!activeFocus) priv.mouseFocus = false
    Keys.onPressed: event => {
        if (root.duration <= 0)
            return;
        const big = (event.modifiers & Qt.ShiftModifier) ? 6 : 1;
        if (event.key === Qt.Key_Left) priv.seek(root.position - root.step * big);
        else if (event.key === Qt.Key_Right) priv.seek(root.position + root.step * big);
        else if (event.key === Qt.Key_Home) priv.seek(0);
        else if (event.key === Qt.Key_End) priv.seek(root.duration);
        else return;
        event.accepted = true;
    }

    // hover card (and the optional preview above it), kept inside the bar's width
    Column {
        id: tip
        readonly property real cursorX: area.pressed ? priv.frac(priv.dragTime) * root.width : area.mouseX
        visible: root.showTooltip && (area.containsMouse || area.pressed)
        x: Math.max(0, Math.min(root.width - width, cursorX - width / 2))
        y: -height - Theme.space2
        z: 10
        spacing: Theme.space1
        Loader {
            id: preview
            anchors.horizontalCenter: parent.horizontalCenter
            active: root.previewDelegate !== null && tip.visible
            sourceComponent: root.previewDelegate
            onLoaded: {
                if (item.time !== undefined)
                    item.time = Qt.binding(() => area.pressed ? priv.dragTime : root.hoverTime);
                if (item.chapter !== undefined)
                    item.chapter = Qt.binding(() => priv.chapterAt(area.pressed ? priv.dragTime : root.hoverTime));
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: tipText.implicitWidth + 14
            height: tipText.implicitHeight + 8
            radius: Theme.radiusSm - 2
            color: Theme.popover
            border.color: Theme.borderStrong
            Text {
                id: tipText
                anchors.centerIn: parent
                readonly property real t: area.pressed ? priv.dragTime : root.hoverTime
                readonly property string chapter: priv.chapterAt(t)
                text: root.formatTime(t) + (chapter.length ? "  ·  " + chapter : "")
                color: Theme.popoverForeground
                font.pixelSize: Theme.fontSmall
                font.features: { "tnum": 1 }
            }
        }
    }
}
