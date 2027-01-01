// TreeList: a lazily expanded tree over a QAbstractItemModel (folders, outlines, settings groups).
//   TreeList { model: folders; rootIndex: folders.index(home)
//              iconSource: (index, label, expanded) => ""      // optional image url per row
//              onActivated: index => open(index) }
// Rows show a chevron, an icon (iconSource's url, else Lucide folder / folder-open when iconName is "" and
// the row has children, else iconName) and the model's display text. reveal(index) expands the parents,
// scrolls to the row and makes it current; currentIndex is that QModelIndex. Click selects and emits
// activated; the chevron (or double click) toggles. Keys: Up / Down move, Right expands or steps in, Left
// collapses or steps out, Enter / Space activate. Rows are reused; nothing animates while idle.
import QtQuick
import QtQuick.Controls.Basic as B

TreeView {
    id: root
    property var iconSource: null
    property string iconName: ""
    property int rowHeight: 28
    property int indentWidth: 14
    readonly property var currentIndex: selectionModel.currentIndex
    signal activated(var index)
    property var contextMenu: null // a Menu for a right click / Menu key on a row; the row is made current first

    function reveal(index) {
        if (!index || !index.valid)
            return;
        expandToIndex(index);
        forceLayout();
        const row = rowAtIndex(index);
        if (row < 0)
            return;
        selectionModel.setCurrentIndex(index, ItemSelectionModel.ClearAndSelect);
        positionViewAtRow(row, TableView.AlignVCenter); // the revealed row with its neighbours, not at an edge
    }
    function activateRow(row) {
        const idx = index(row, 0);
        selectionModel.setCurrentIndex(idx, ItemSelectionModel.ClearAndSelect);
        activated(idx);
    }

    clip: true
    focus: true
    activeFocusOnTab: true
    keyNavigationEnabled: false
    pointerNavigationEnabled: false
    reuseItems: true
    boundsBehavior: Flickable.StopAtBounds
    HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
    selectionModel: ItemSelectionModel {}
    rowHeightProvider: () => rowHeight
    columnWidthProvider: () => width
    B.ScrollBar.vertical: ScrollBar {}

    Keys.onPressed: event => {
        const row = Math.max(0, rowAtIndex(currentIndex));
        switch (event.key) {
        case Qt.Key_Up: if (row > 0) activateRow(row - 1); break;
        case Qt.Key_Down: if (row < rows - 1) activateRow(row + 1); break;
        case Qt.Key_Right:
            if (!isExpanded(row)) expand(row); else if (row < rows - 1 && depth(row + 1) > depth(row)) activateRow(row + 1);
            break;
        case Qt.Key_Left:
            if (isExpanded(row)) { collapse(row); break; }
            for (let r = row - 1; r >= 0; --r)
                if (depth(r) < depth(row)) { activateRow(r); break; }
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space: activated(currentIndex); break;
        default: return;
        }
        positionViewAtRow(rowAtIndex(currentIndex), TableView.Contain);
        event.accepted = true;
    }

    delegate: Item {
        id: node
        required property TreeView treeView
        required property bool isTreeNode
        required property bool expanded
        required property bool hasChildren
        required property int depth
        required property int row
        required property bool current
        required property string display
        readonly property url icon: root.iconSource ? (root.iconSource(treeView.index(row, 0), display, expanded) || "") : ""
        implicitWidth: root.width
        implicitHeight: root.rowHeight
        property bool settled: true // a reused row takes its new state at once, not animated from the old row's
        TableView.onPooled: settled = false
        TableView.onReused: Qt.callLater(() => node.settled = true)

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            radius: Theme.radiusMd
            color: node.current ? Theme.selected : hover.hovered ? Theme.hover : "transparent"
            Behavior on color { enabled: node.settled; ColorAnimation { duration: Theme.durFast } }
        }
        Ripple { id: nodeRip; anchors.fill: parent; radius: Theme.radiusMd }
        MouseArea {
            anchors.fill: parent
            onPressed: m => nodeRip.press(m.x, m.y)
            onReleased: nodeRip.release()
            onCanceled: nodeRip.release()
            onClicked: { root.forceActiveFocus(Qt.MouseFocusReason); root.activateRow(node.row); }
            onDoubleClicked: root.toggleExpanded(node.row)
        }
        ContextMenuArea { anchors.fill: parent; menu: root.contextMenu; keyTarget: node.current ? root : null; onOpening: root.activateRow(node.row) }
        Row {
            x: 8 + node.depth * root.indentWidth
            height: parent.height
            spacing: 4
            Item {
                width: 16
                height: parent.height
                Icon {
                    anchors.centerIn: parent
                    visible: node.hasChildren
                    name: "chevron-right"
                    size: 14
                    color: Theme.textFaint
                    rotation: node.expanded ? 90 : 0
                    Behavior on rotation { enabled: node.settled; NumberAnimation { duration: Theme.durFast } }
                }
                MouseArea { anchors.fill: parent; enabled: node.hasChildren; onClicked: root.toggleExpanded(node.row) }
            }
            Image {
                visible: node.icon.toString() !== ""
                width: 16
                height: 16
                anchors.verticalCenter: parent.verticalCenter
                source: node.icon
                sourceSize: Qt.size(32, 32)
                asynchronous: true
            }
            Icon {
                visible: node.icon.toString() === ""
                anchors.verticalCenter: parent.verticalCenter
                name: root.iconName !== "" ? root.iconName : (node.expanded ? "folder-open" : "folder")
                size: 16
                color: node.current ? Theme.textPrimary : Theme.textSecondary
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: root.width - x - 8 - node.depth * root.indentWidth - 40
                text: node.display
                elide: Text.ElideRight
                color: node.current ? Theme.textPrimary : Theme.textSecondary
                font.pixelSize: Theme.fontBody
            }
        }
        HoverHandler { id: hover }
    }
}
