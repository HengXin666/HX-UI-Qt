// DetailListRow: one row of DetailList: icon and title, then the columns; selection, hover, current-row ring and
// the drop-target highlight; click / Ctrl / Shift select, double click activates, dragging drags the selection out.
//   DetailList { delegate: DetailListRow { view: root } }   (DetailList sets this itself)
import QtQuick

Item {
    id: line
    required property var model
    required property int index
    required property Item view
    readonly property bool current: view.currentIndex === index
    readonly property bool selected: view.kit.map[index] === true
    readonly property bool dropTarget: view.dropIndex === index
    readonly property bool dim: !!model[view.dimRole]
    width: view.width
    height: view.rowHeight
    // a pooled delegate comes back for another row: its colours / fades land at once instead of animating from the
    // row it showed before (a scroll would flash old selections and thumbnails)
    property bool settled: true
    ListView.onPooled: settled = false
    ListView.onReused: Qt.callLater(() => line.settled = true)

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        radius: Theme.radiusMd
        color: line.dropTarget ? Theme.accentSoft : line.selected ? Theme.selected : hover.hovered ? Theme.hover : "transparent"
        border.width: line.dropTarget ? 1.5 : line.current && line.view.activeFocus ? 1 : 0
        border.color: Theme.focusRing
        Behavior on color { enabled: line.settled; ColorAnimation { duration: Theme.durFast } }
        Ripple { id: rip; anchors.fill: parent; radius: parent.radius; strength: 0.06 }
    }
    Row {
        anchors.fill: parent
        opacity: line.dim ? 0.55 : 1
        Item {
            width: line.view.titleWidth
            height: parent.height
            Image {
                id: icon
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                source: line.model[line.view.iconRole] || ""
                sourceSize: Qt.size(36, 36)
                asynchronous: true
                fillMode: Image.PreserveAspectFit
            }
            Icon {
                anchors.centerIn: icon
                visible: icon.source.toString() === ""
                name: line.model[line.view.iconNameRole] || "file"
                size: 16
                color: Theme.textSecondary
            }
            Text {
                anchors.left: icon.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                visible: line.view.renameIndex !== line.index
                text: line.model[line.view.titleRole] || ""
                elide: Text.ElideMiddle
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
            }
        }
        Repeater {
            model: line.view.columns
            delegate: Text {
                required property var modelData
                required property int index
                width: line.view.columnWidth(index)
                height: line.height
                leftPadding: 12
                rightPadding: 12
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: modelData.align === "right" ? Text.AlignRight : Text.AlignLeft
                text: line.model[modelData.role] !== undefined ? String(line.model[modelData.role]) : ""
                elide: Text.ElideRight
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSmall
                font.features: { "tnum": 1 }
            }
        }
    }
    HoverHandler { id: hover }
    MouseArea {
        id: area
        anchors.fill: parent
        drag.target: line.view.dragData ? dragProxy : null
        onPressed: mouse => {
            rip.press(mouse.x - 4, mouse.y);
            line.view.forceActiveFocus(Qt.MouseFocusReason);
            if (!line.selected || mouse.modifiers !== Qt.NoModifier)
                line.view.select(line.index, mouse.modifiers);
            else
                line.view.currentIndex = line.index;
        }
        onCanceled: rip.release()
        onReleased: mouse => {
            rip.release();
            if (!drag.active && line.selected && mouse.modifiers === Qt.NoModifier && line.view.selectionCount > 1)
                line.view.select(line.index, 0);
            dragProxy.Drag.drop();
            dragProxy.x = 0;
            dragProxy.y = 0;
        }
        onDoubleClicked: line.view.activated(line.index)
    }
    Item {
        id: dragProxy
        width: 1
        height: 1
        Drag.active: area.drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: line.view.dragActions
        Drag.mimeData: line.view.dragData && area.drag.active ? line.view.dragData(line.view.selection) : ({})
        Drag.onActiveChanged: line.view.draggingOut = Drag.active
    }
}
