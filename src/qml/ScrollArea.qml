// ScrollArea: a scrolling region for any content, with the library's scroll feel in one place: eased wheel that
// speeds up on a fast spin, 1:1 touchpad, middle-button autoscroll (HxSmoothScroll) and a scroll bar that stays
// shown while the content overflows. Children go into a body as wide as the area (as tall, with `horizontal`);
// the content size follows their extent.
//   ScrollArea { anchors.fill: parent; ColumnLayout { width: parent.width; ... } }
// For a ListView / GridView attach the same parts yourself:
//   ListView { HxSmoothScroll.duration: Theme.durBase; B.ScrollBar.vertical: ScrollBar {} }
import QtQuick
import QtQuick.Controls.Basic as B

Flickable {
    id: root
    default property alias content: body.data
    property bool horizontal: false // also scroll sideways when the content is wider than the area
    property bool autoHideBars: false // true: bars show only while scrolling or hovered
    readonly property alias body: body
    readonly property alias verticalBar: vbar
    readonly property alias horizontalBar: hbar

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: horizontal ? Flickable.AutoFlickIfNeeded : Flickable.VerticalFlick
    contentWidth: body.width
    contentHeight: body.height
    HxSmoothScroll.duration: Theme.durBase
    B.ScrollBar.vertical: ScrollBar { id: vbar; autoHide: root.autoHideBars }
    B.ScrollBar.horizontal: ScrollBar { id: hbar; autoHide: root.autoHideBars; visible: root.horizontal }

    Item {
        id: body
        width: root.horizontal ? Math.max(root.width, childrenRect.x + childrenRect.width) : root.width
        height: childrenRect.y + childrenRect.height
    }
}
