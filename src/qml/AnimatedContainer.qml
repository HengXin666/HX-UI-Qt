// AnimatedContainer: holds any content and eases its own size to the content's implicit size, so a panel that
// gains or loses rows, a menu that opens a submenu in place, or a palette that drills into a sub-list glides to
// its new height (and width) instead of cutting. slide(direction) also plays a level change: the content slides in
// from the side it came from (+1 deeper: from the right, -1 back: from the left) and fades up, as a StackView push.
//   AnimatedContainer {
//       id: box
//       width: 320                      // fixed width: only the height eases (animateWidth: false is implied)
//       Column { width: box.width; Repeater { model: rows; MenuItem {} } }
//   }
//   box.slide(1)                        // after swapping the content for a deeper level
// The first child is the content; its implicit size (or, without one, its set size) is the target; it is clipped while
// the container is smaller. Springy by default (Theme.easeSpring over Theme.durBase); `spring: false` eases without
// overshoot. Nothing runs at rest; under reduced motion (Theme.dur* = 0) the size and level land on the end state.
// While hidden (a closed menu) the size lands at once, so it opens at its real size.
// settled is true once the size has reached the content's (tests, screenshots).
import QtQuick

Item {
    id: root
    default property alias contentData: holder.data
    readonly property Item content: holder.children.length > 0 ? holder.children[0] : null
    property bool animateWidth: true
    property bool animateHeight: true
    property bool spring: true
    property int duration: Theme.durBase
    // the content's natural size: its implicit size, or its set size when it has none
    readonly property real contentWidth: !content ? 0 : content.implicitWidth > 0 ? content.implicitWidth : content.width
    readonly property real contentHeight: !content ? 0 : content.implicitHeight > 0 ? content.implicitHeight : content.height
    readonly property bool settled: Math.abs(implicitWidth - contentWidth) < 0.5 && Math.abs(implicitHeight - contentHeight) < 0.5
                                    && !slideAnim.running

    implicitWidth: contentWidth
    implicitHeight: contentHeight
    clip: !settled

    Behavior on implicitWidth {
        enabled: root.animateWidth && root.duration > 0 && root.visible
        NumberAnimation {
            duration: root.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.spring ? Theme.easeSpring : Theme.easeOut
        }
    }
    Behavior on implicitHeight {
        enabled: root.animateHeight && root.duration > 0 && root.visible
        NumberAnimation {
            duration: root.duration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.spring ? Theme.easeSpring : Theme.easeOut
        }
    }

    // a level change: the new content comes in from the side it lies on and fades up
    function slide(direction) {
        if (root.duration <= 0 || !direction)
            return;
        slideFrom.value = direction > 0 ? Math.min(48, root.width * 0.25) : -Math.min(48, root.width * 0.25);
        slideAnim.restart();
    }
    QtObject { id: slideFrom; property real value: 0 }

    Item {
        id: holder
        width: root.width
        height: root.height
        transform: Translate { id: shift }
    }
    ParallelAnimation {
        id: slideAnim
        NumberAnimation { target: shift; property: "x"; from: slideFrom.value; to: 0; duration: root.duration
                          easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        NumberAnimation { target: holder; property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
    }
}
