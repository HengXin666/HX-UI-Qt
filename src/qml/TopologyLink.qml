// TopologyLink: one ribbon of a TopologyGraph, a filled cubic band from the right edge of its source node to
// the left edge of its target, width ∝ value. TopologyGraph creates these from its layout; not used alone.
//   TopologyLink { x0: 148; y0: 40; x1: 320; y1: 90; band: 12; color0: Theme.brand; color1: Theme.info }
// flowing: dots run along the centre line (looped PathAnimations, created only while flowing; they run only while
// the link is visible and reduced motion is off, so a hidden or cached page never animates)
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property real x0
    property real y0
    property real x1
    property real y1
    property real band: 1
    property color color0: Theme.brand
    property color color1: color0
    property bool gradient: true
    property real strength: 0.4 // fill opacity: resting, lit or dimmed, set by the graph
    property bool flowing: false
    readonly property bool hovered: hover.hovered
    signal clicked()

    // thin links: the ribbon takes `weight` of its slot (value still reads as width), centred in the slot
    property real weight: 0.45
    readonly property real w: Math.max(1.5, band * weight)
    readonly property real mid: (x0 + x1) / 2

    Behavior on x0 { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
    Behavior on y0 { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
    Behavior on x1 { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
    Behavior on y1 { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
    Behavior on band { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
    Behavior on strength { NumberAnimation { duration: Theme.durFast } }

    Shape {
        id: ribbon
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        containsMode: Shape.FillContains
        opacity: root.strength
        ShapePath {
            strokeColor: "transparent"
            strokeWidth: 0
            fillColor: root.color0
            fillGradient: root.gradient ? grad : null
            startX: root.x0
            startY: root.y0 - root.w / 2
            PathCubic {
                x: root.x1; y: root.y1 - root.w / 2
                control1X: root.mid; control1Y: root.y0 - root.w / 2
                control2X: root.mid; control2Y: root.y1 - root.w / 2
            }
            PathLine { x: root.x1; y: root.y1 + root.w / 2 }
            PathCubic {
                x: root.x0; y: root.y0 + root.w / 2
                control1X: root.mid; control1Y: root.y1 + root.w / 2
                control2X: root.mid; control2Y: root.y0 + root.w / 2
            }
            PathLine { x: root.x0; y: root.y0 - root.w / 2 }
        }
        LinearGradient {
            id: grad
            x1: root.x0; y1: 0
            x2: root.x1; y2: 0
            GradientStop { position: 0; color: root.color0 }
            GradientStop { position: 1; color: root.color1 }
        }
        HoverHandler { id: hover; cursorShape: Theme.clickCursor }
        TapHandler { onTapped: root.clicked() }
    }

    Loader {
        anchors.fill: parent
        active: root.flowing && !Theme.reducedMotion
        sourceComponent: Item {
            opacity: Math.min(0.9, root.strength * 2)
            Path {
                id: track
                startX: root.x0
                startY: root.y0
                PathCubic {
                    x: root.x1; y: root.y1
                    control1X: root.mid; control1Y: root.y0
                    control2X: root.mid; control2Y: root.y1
                }
            }
            Repeater {
                model: 2
                delegate: Rectangle {
                    id: dot
                    required property int index
                    x: root.x0 - width / 2
                    y: root.y0 - height / 2
                    width: Math.min(5, Math.max(3, root.w / 3))
                    height: width
                    radius: width / 2
                    color: Theme.foreground
                    SequentialAnimation {
                        running: root.visible && !Theme.reducedMotion
                        PauseAnimation { duration: dot.index * Theme.durSlow * 3 / 2 }
                        PathAnimation {
                            target: dot
                            path: track
                            anchorPoint: Qt.point(dot.width / 2, dot.height / 2)
                            duration: Theme.durSlow * 3
                            loops: Animation.Infinite
                        }
                    }
                }
            }
        }
    }
}
