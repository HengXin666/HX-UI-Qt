// ProgressBar: thin rounded bar. value 0..1; indeterminate slides a segment (only while visible).
//   ProgressBar { value: updater.progress; tone: "brand" }
import QtQuick

Item {
    id: root
    property real value: 0
    property bool indeterminate: false
    property string tone: "brand" // brand | success | warning | danger
    property int thickness: 4
    readonly property color fill: tone === "success" ? Theme.success : tone === "warning" ? Theme.warning
                                : tone === "danger" ? Theme.destructive : Theme.brand
    implicitWidth: 200
    implicitHeight: thickness

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Theme.accent
        clip: true
        Rectangle {
            visible: !root.indeterminate
            height: parent.height
            radius: height / 2
            width: parent.width * Math.max(0, Math.min(1, root.value))
            color: root.fill
            Behavior on width { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        }
        Rectangle {
            id: seg
            visible: root.indeterminate
            height: parent.height
            radius: height / 2
            width: parent.width * 0.3
            color: root.fill
            XAnimator on x {
                from: -seg.width
                to: track.width
                duration: 1200
                loops: Animation.Infinite
                running: root.indeterminate && root.visible && !Theme.reducedMotion
            }
        }
    }
}
