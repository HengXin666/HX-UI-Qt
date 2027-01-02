// ThumbnailCell: one cell of ThumbnailGrid: the thumbnail behind a placeholder (fades in once decoded), badge,
// selection tick, current-cell ring, drop-target highlight and the title lines; click / Ctrl / Shift select, double
// click activates, and with view.dragData dragging a cell drags the selection out. view.cellActionIcon: a round
// button at the top right while hovered; view.checkMode: an empty tick on every cell, a click toggles it.
//   ThumbnailGrid { delegate: ThumbnailCell { view: root } }   (ThumbnailGrid sets this itself)
import QtQuick

Item {
    id: cell
    required property var model
    required property int index
    required property Item view
    // a JS array row arrives as modelData; a ListModel / C++ model row as named roles on `model`
    readonly property var row: model.modelData !== undefined && model.modelData !== null && typeof model.modelData === "object"
                               ? model.modelData : model
    readonly property bool current: view.currentIndex === index
    readonly property bool selected: view.kit.map[index] === true
    readonly property bool dropTarget: view.dropIndex === index
    readonly property bool compact: view.compactRole !== "" && !!row[view.compactRole]
    readonly property bool showAction: view.cellActionIcon !== "" && hover.hovered
    readonly property string badge: row[view.badgeRole] !== undefined && row[view.badgeRole] !== null ? String(row[view.badgeRole]) : ""
    width: view.cellWidth
    height: view.cellHeight
    // a pooled delegate comes back for another row: its colours / fades land at once instead of animating from the
    // row it showed before (a scroll would flash old selections and thumbnails)
    property bool settled: true
    GridView.onPooled: settled = false
    GridView.onReused: Qt.callLater(() => cell.settled = true)

    Rectangle {
        id: frame
        x: cell.view.spacing / 2
        y: cell.view.spacing / 2
        width: cell.width - cell.view.spacing
        height: Math.round(width * cell.view.aspect)
        radius: Theme.radiusMd
        color: Theme.muted
        clip: true

        Icon {
            anchors.centerIn: parent
            visible: thumb.status !== Image.Ready
            name: thumb.status === Image.Error ? "image-off" : "image"
            size: Math.min(28, frame.height / 3)
            color: Theme.textFaint
        }
        Image {
            id: thumb
            anchors.fill: parent
            anchors.margins: cell.compact ? frame.width / 4 : 0
            source: cell.row[cell.view.sourceRole] || ""
            asynchronous: true
            cache: true
            fillMode: cell.compact ? Image.PreserveAspectFit : cell.view.fillMode
            // decode small: the cell's size in 32 px steps, so a window resize does not re-decode every image
            sourceSize: Qt.size(Math.ceil(frame.width * Screen.devicePixelRatio / 32) * 32,
                                Math.ceil(frame.height * Screen.devicePixelRatio / 32) * 32)
            opacity: status === Image.Ready ? 1 : 0
            // a 0 ms Animator never lands, so reduced motion skips the Behavior instead
            Behavior on opacity { enabled: cell.settled && !Theme.reducedMotion; OpacityAnimator { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        }
        Rectangle {
            anchors.fill: parent
            color: cell.selected || cell.dropTarget ? Theme.brandSoft : hover.hovered ? Theme.hover : "transparent"
            Behavior on color { enabled: cell.settled; ColorAnimation { duration: Theme.durFast } }
        }
        // the badge, the selection tick and the subtitle exist only while shown: a grid makes every visible cell at
        // once when a folder opens, and each unused piece (the tick is a Shape) was most of a cell's cost
        Loader {
            active: cell.badge.length > 0
            anchors.right: parent.right
            anchors.rightMargin: cell.showAction ? 2 * Theme.space1 + 24 : Theme.space1 + 2
            anchors.top: parent.top
            anchors.topMargin: Theme.space1 + 2
            sourceComponent: Rectangle {
                height: 18
                width: badgeText.implicitWidth + 10
                radius: Theme.radiusSm - 2
                color: Theme.popover
                opacity: 0.92
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: cell.badge
                    color: Theme.popoverForeground
                    font.pixelSize: Theme.fontCaption
                    font.weight: Font.Medium
                }
            }
        }
        Loader {
            active: cell.selected || cell.view.checkMode
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: Theme.space1 + 2
            sourceComponent: Rectangle {
                width: 20
                height: 20
                radius: 10
                color: cell.selected ? Theme.brand : Theme.popover
                opacity: cell.selected ? 1 : 0.85
                border.width: cell.selected ? 0 : 1.5
                border.color: Theme.popoverForeground
                Icon { anchors.centerIn: parent; visible: cell.selected; name: "check"; size: 13; strokeWidth: 3; color: Theme.brandForeground }
            }
        }
    }
    // current cell: brand ring, softer when the grid is not focused; a drop target gets the brand ring too
    Rectangle {
        anchors.fill: frame
        anchors.margins: -3
        radius: frame.radius + 3
        color: "transparent"
        border.width: 2
        border.color: cell.view.activeFocus || cell.dropTarget ? Theme.brand : Theme.ring
        visible: cell.current || cell.dropTarget
    }
    Text {
        visible: cell.view.showTitles && cell.view.renameIndex !== cell.index
        anchors.top: frame.bottom
        anchors.topMargin: Theme.space1 + 2
        x: frame.x
        width: frame.width
        text: cell.row[cell.view.titleRole] || ""
        color: cell.current || cell.selected ? Theme.textPrimary : Theme.textSecondary
        font.pixelSize: Theme.fontSmall
        elide: Text.ElideMiddle
        horizontalAlignment: Text.AlignHCenter
    }
    Loader {
        active: cell.view.showTitles && cell.view.showSubtitles
        anchors.top: frame.bottom
        anchors.topMargin: Theme.space1 + 2 + Theme.fontSmall + Theme.space1
        x: frame.x
        width: frame.width
        sourceComponent: Text {
            text: cell.row[cell.view.subtitleRole] || ""
            color: Theme.textFaint
            font.pixelSize: Theme.fontCaption
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }
    }
    HoverHandler { id: hover }
    Ripple { id: cellRip; anchors.fill: parent; radius: Theme.radiusMd }
    MouseArea {
        id: area
        anchors.fill: parent
        drag.target: cell.view.dragData ? dragProxy : null
        onCanceled: cellRip.release()
        onPressed: mouse => {
            cellRip.press(mouse.x, mouse.y);
            // with dragData a press on an unselected cell selects it, so a drag carries it
            if (cell.view.dragData && !cell.selected && mouse.modifiers === Qt.NoModifier)
                cell.view.select(cell.index, 0);
        }
        onClicked: mouse => {
            cell.view.forceActiveFocus(Qt.MouseFocusReason);
            cell.view.select(cell.index, cell.view.checkMode ? mouse.modifiers | Qt.ControlModifier : mouse.modifiers);
        }
        onReleased: {
            cellRip.release();
            dragProxy.Drag.drop();
            dragProxy.x = 0;
            dragProxy.y = 0;
        }
        onDoubleClicked: if (!cell.view.checkMode) cell.view.activated(cell.index)
    }
    Loader {
        id: actionLoader
        active: cell.showAction
        // after the MouseArea, so its clicks are its own
        anchors.right: frame.right
        anchors.top: frame.top
        anchors.margins: Theme.space1
        sourceComponent: Item {
            width: 24
            height: 24
            Rectangle { anchors.fill: parent; radius: width / 2; color: Theme.popover; opacity: 0.92 }
            IconButton {
                anchors.fill: parent
                size: 24
                iconSize: 14
                round: true
                variant: "destructive-ghost"
                focusPolicy: Qt.NoFocus // the grid keeps the keys; the host gives the action a key (Delete)
                iconName: cell.view.cellActionIcon
                tip: cell.view.cellActionTip
                objectName: "cellAction"
                onClicked: cell.view.cellActionTriggered(cell.index)
            }
        }
    }
    Item {
        id: dragProxy
        width: 1
        height: 1
        Drag.active: area.drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: cell.view.dragActions
        Drag.mimeData: cell.view.dragData && area.drag.active ? cell.view.dragData(cell.view.selection) : ({})
        Drag.onActiveChanged: cell.view.draggingOut = Drag.active
    }
}
