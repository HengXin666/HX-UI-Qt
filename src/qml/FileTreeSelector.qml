// FileTreeSelector: pick which files of a torrent, archive or folder to download: a checkable tree with sizes,
// tri-state folders, 全选 / 全不选 / 反选 and the selected count and size.
//   FileTreeSelector { files: torrent.files }   // [{ path: "Show/S01E01.mkv", size: 1.4e9 }, ...] or plain paths
//   ... onAccepted: engine.setWanted(selector.checkedFiles)                       // file indices, ascending
// A TreeList over a FileTreeModel (C++): folders from the paths, listed first; a folder's box is checked, partly
// checked or empty from the files under it, and checking it checks them all. Every file starts checked; set
// checkedFiles to restore a choice. Keys: the TreeList's arrows, Space toggles the current row, Ctrl+A selects all,
// Ctrl+I inverts. Trees up to expandLimit files open fully, bigger ones show their first level.
// `sortBySize: true` lists the largest first at every level (a folder by the total under it, among the files)
// instead of folders first (FileTreeModel.sortOrder LargestFirst); switching keeps open folders and the current row.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property alias files: fileModel.files
    property alias checkedFiles: fileModel.checkedFiles
    readonly property alias model: fileModel
    readonly property int selectedCount: fileModel.selectedCount
    readonly property real selectedSize: fileModel.selectedSize
    property bool sortBySize: false
    property int expandLimit: 200
    property bool toolbar: true
    property int rowHeight: 30
    spacing: Theme.space2

    // focus that came from a click shows no ring until a key is used
    property bool pointerFocus: false
    function focusByPointer() { pointerFocus = true; tree.forceActiveFocus(Qt.MouseFocusReason); }
    function expandIfSmall() { if (fileModel.fileCount <= expandLimit) tree.expandRecursively(); }
    Component.onCompleted: Qt.callLater(expandIfSmall)

    FileTreeModel {
        id: fileModel
        sortOrder: root.sortBySize ? FileTreeModel.LargestFirst : FileTreeModel.FoldersFirst
        onFilesChanged: Qt.callLater(root.expandIfSmall)
    }

    RowLayout {
        visible: root.toolbar
        Layout.fillWidth: true
        spacing: Theme.space1
        Button { objectName: "allButton"; size: "sm"; variant: "ghost"; text: "全选"; onClicked: fileModel.selectAll() }
        Button { objectName: "noneButton"; size: "sm"; variant: "ghost"; text: "全不选"; onClicked: fileModel.selectNone() }
        Button { objectName: "invertButton"; size: "sm"; variant: "ghost"; text: "反选"; onClicked: fileModel.invert() }
        Item { Layout.fillWidth: true }
        Text {
            objectName: "summary"
            text: "已选 " + fileModel.selectedCount + " / " + fileModel.fileCount + " 个文件 · "
                  + HxUtil.formatBytes(fileModel.selectedSize) + " / " + HxUtil.formatBytes(fileModel.totalSize)
            color: Theme.mutedForeground
            font.pixelSize: Theme.fontSmall
            font.features: { "tnum": 1 }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitHeight: 240
        FocusRing { shown: tree.activeFocus && !root.pointerFocus; anchors.margins: -2; radius: Theme.radiusMd + 2 }

        TreeList {
            id: tree
            anchors.fill: parent
            model: fileModel
            rowHeight: root.rowHeight
            indentWidth: 18
            focus: false
            onActiveFocusChanged: if (!activeFocus) root.pointerFocus = false
            Keys.onSpacePressed: { root.pointerFocus = false; fileModel.toggle(currentIndex.valid ? currentIndex : index(0, 0)); }
            Keys.onPressed: e => {
                root.pointerFocus = false;
                if (!(e.modifiers & Qt.ControlModifier)) return;
                if (e.key === Qt.Key_A) { fileModel.selectAll(); e.accepted = true; }
                else if (e.key === Qt.Key_I) { fileModel.invert(); e.accepted = true; }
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
                required property real size
                required property int checkState
                required property bool isFolder
                required property int fileCount
                readonly property string kind: isFolder ? "" : HxUtil.fileKind(display)
                readonly property var kindIcon: ({ video: "file-play", audio: "file-music", image: "file-image",
                    archive: "file-archive", document: "file-text", code: "file-code", app: "app-window", disc: "disc", torrent: "magnet" })
                implicitWidth: tree.width
                implicitHeight: tree.rowHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    radius: Theme.radiusSm
                    color: node.current ? Theme.brandSoft : rowHover.hovered ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }
                HoverHandler { id: rowHover }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { root.focusByPointer(); tree.activateRow(node.row); }
                    onDoubleClicked: if (node.hasChildren) tree.toggleExpanded(node.row); else fileModel.toggle(tree.index(node.row, 0))
                }
                RowLayout {
                    x: 8 + node.depth * tree.indentWidth
                    width: parent.width - x - Theme.space3
                    height: parent.height
                    spacing: 6
                    Item {
                        implicitWidth: 16
                        implicitHeight: parent.height
                        Icon {
                            anchors.centerIn: parent
                            visible: node.hasChildren
                            name: "chevron-right"
                            size: 14
                            color: Theme.textFaint
                            rotation: node.expanded ? 90 : 0
                            Behavior on rotation { NumberAnimation { duration: Theme.durFast } }
                        }
                        MouseArea { anchors.fill: parent; enabled: node.hasChildren; onClicked: tree.toggleExpanded(node.row) }
                    }
                    Rectangle {
                        objectName: "checkBox"
                        readonly property bool on: node.checkState !== Qt.Unchecked
                        implicitWidth: 16
                        implicitHeight: 16
                        radius: 4
                        color: on ? Theme.brand : "transparent"
                        border.width: on ? 0 : 1.5
                        border.color: boxArea.containsMouse ? Theme.ring : Theme.borderStrong
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        Icon {
                            anchors.centerIn: parent
                            visible: parent.on
                            name: node.checkState === Qt.PartiallyChecked ? "minus" : "check"
                            size: 12
                            color: Theme.brandForeground
                        }
                        MouseArea {
                            id: boxArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            onClicked: { root.focusByPointer(); fileModel.toggle(tree.index(node.row, 0)); }
                        }
                    }
                    Icon {
                        name: node.isFolder ? (node.expanded ? "folder-open" : "folder") : (node.kindIcon[node.kind] || "file")
                        size: 16
                        color: node.isFolder ? Theme.brand : Theme.mutedForeground
                    }
                    Text {
                        Layout.fillWidth: true
                        text: node.display
                        elide: Text.ElideMiddle
                        color: node.checkState === Qt.Unchecked ? Theme.textFaint : Theme.foreground
                        font.pixelSize: Theme.fontBody
                    }
                    Text {
                        visible: node.isFolder
                        text: node.fileCount + " 项"
                        color: Theme.textFaint
                        font.pixelSize: Theme.fontCaption
                    }
                    Text {
                        Layout.minimumWidth: 64
                        horizontalAlignment: Text.AlignRight
                        text: HxUtil.formatBytes(node.size)
                        color: node.checkState === Qt.Unchecked ? Theme.textFaint : Theme.mutedForeground
                        font.pixelSize: Theme.fontSmall
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }
    }
}
