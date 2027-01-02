// TaskPanel: running file jobs (copy / move / delete) with progress, pause / resume, cancel and undo.
//   TaskPanel {
//       model: jobs            // roles: title, progress (0..1, -1 = unknown), detail ("32 MB/s · 剩余 12 秒"),
//                              //        state ("running" | "paused" | "done" | "failed"), canUndo (bool)
//       summary: "2 个任务进行中"; overallProgress: 0.42   // the header line; the host knows its totals
//       onPauseRequested: i => jobs.pause(i)              // also resumeRequested, cancelRequested, undoRequested
//   }
// The host owns the jobs: the panel only shows the model and asks. A progress tick is a role change, so the
// row's bindings update in place and no delegate is made again. collapsed folds it to one summary line
// (Space / Enter on the header). Done rows offer 撤销 when canUndo, finished rows a dismiss (cancelRequested).
// Optional role iconName replaces the state glyph (e.g. "copy", "trash").
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var model
    property string summary: view.count + " 个任务"
    property real overallProgress: -1   // -1 = hide the header bar
    property bool collapsed: false
    property int maxListHeight: 320     // the list scrolls past this
    readonly property int count: view.count
    signal pauseRequested(int index)
    signal resumeRequested(int index)
    signal cancelRequested(int index)
    signal undoRequested(int index)
    spacing: 0

    B.AbstractButton {
        id: header
        Layout.fillWidth: true
        implicitHeight: 40
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        leftPadding: Theme.space3
        rightPadding: Theme.space3
        onClicked: root.collapsed = !root.collapsed
        Accessible.role: Accessible.Button
        Accessible.name: root.summary
        background: Rectangle {
            Ripple { anchors.fill: parent; radius: parent.radius; control: header }
            radius: Theme.radiusMd
            color: header.hovered ? Theme.hover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            FocusRing { shown: header.visualFocus; radius: Theme.radiusMd + 3 }
        }
        contentItem: RowLayout {
            spacing: Theme.space3
            Icon { name: "layers"; size: 16; color: Theme.mutedForeground }
            Text {
                text: root.summary
                color: Theme.foreground
                font.pixelSize: Theme.fontBody
                font.weight: Font.Medium
                elide: Text.ElideRight
                Layout.fillWidth: !headBar.visible
            }
            ProgressBar {
                id: headBar
                visible: root.overallProgress >= 0
                value: root.overallProgress
                Layout.fillWidth: true
                Layout.minimumWidth: 60
            }
            Text {
                visible: headBar.visible
                text: Math.round(root.overallProgress * 100) + "%"
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontSmall
                font.family: Theme.fontMono
            }
            Icon {
                name: "chevron-down"
                size: 16
                color: Theme.mutedForeground
                rotation: root.collapsed ? 0 : 180
                Behavior on rotation { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            }
        }
    }

    Item {
        id: clipper
        Layout.fillWidth: true
        implicitHeight: root.collapsed ? 0 : Math.min(view.contentHeight, root.maxListHeight)
        visible: implicitHeight > 0.5
        clip: true
        opacity: root.collapsed ? 0 : 1
        Behavior on implicitHeight { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

        ListView {
            id: view
            width: parent.width
            height: Math.min(contentHeight, root.maxListHeight)
            model: root.model
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
            B.ScrollBar.vertical: ScrollBar {}
            displaced: Transition { NumberAnimation { property: "y"; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast } }

            delegate: Item {
                id: row
                objectName: "taskRow"
                required property int index
                required property var model
                readonly property string st: model.state || "running"
                readonly property real prog: model.progress === undefined ? -1 : model.progress
                readonly property bool live: st === "running" || st === "paused"
                readonly property color tone: st === "failed" ? Theme.destructive : st === "done" ? Theme.success
                                            : st === "paused" ? Theme.warning : Theme.brand
                width: ListView.view.width
                implicitHeight: col.implicitHeight + 2 * Theme.space2
                height: implicitHeight

                HoverHandler { id: hover }
                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space1
                    anchors.rightMargin: Theme.space1
                    radius: Theme.radiusMd
                    color: hover.hovered ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space2
                    spacing: Theme.space3

                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: Theme.space2
                        implicitWidth: 28; implicitHeight: 28
                        color: "transparent"
                        Icon {
                            anchors.centerIn: parent
                            size: 15
                            color: row.tone
                            name: row.model.iconName ? row.model.iconName
                                : row.st === "done" ? "circle-check" : row.st === "failed" ? "circle-x"
                                : row.st === "paused" ? "pause" : "copy"
                        }
                    }

                    ColumnLayout {
                        id: col
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 5
                        Text {
                            Layout.fillWidth: true
                            text: row.model.title || ""
                            color: Theme.foreground
                            font.pixelSize: Theme.fontBody
                            elide: Text.ElideMiddle
                        }
                        ProgressBar {
                            Layout.fillWidth: true
                            visible: row.live
                            thickness: 4
                            tone: row.st === "paused" ? "warning" : "brand"
                            indeterminate: row.st === "running" && row.prog < 0
                            value: Math.max(0, row.prog)
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: row.st === "paused" && !row.model.detail ? "已暂停" : (row.model.detail || "")
                            color: row.st === "failed" ? Theme.destructive : Theme.mutedForeground
                            font.pixelSize: Theme.fontCaption
                            font.family: row.live ? Theme.fontMono : Theme.fontSans
                            elide: Text.ElideRight
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        Button {
                            objectName: "undoButton"
                            visible: row.st === "done" && !!row.model.canUndo
                            size: "sm"; variant: "ghost"; iconName: "rotate-ccw"; text: "撤销"
                            onClicked: root.undoRequested(row.index)
                        }
                        IconButton {
                            objectName: "pauseButton"
                            visible: row.live
                            size: 28
                            iconName: row.st === "paused" ? "play" : "pause"
                            tip: row.st === "paused" ? "继续" : "暂停"
                            onClicked: row.st === "paused" ? root.resumeRequested(row.index) : root.pauseRequested(row.index)
                        }
                        IconButton {
                            objectName: "cancelButton"
                            size: 28
                            iconName: "x"
                            variant: row.live ? "destructive-ghost" : "ghost"
                            tip: row.live ? "取消" : "移除"
                            onClicked: root.cancelRequested(row.index)
                        }
                    }
                }
            }
        }
    }
}
