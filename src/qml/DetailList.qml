// DetailList: a virtualised list with an icon, a name and sortable columns (files, tracks, downloads).
//   DetailList { model: files; iconRole: "icon"; titleRole: "name"
//                columns: [ { role: "sizeText", title: "大小", width: 90, align: "right", sortKey: "size" },
//                           { role: "modifiedText", title: "修改时间", width: 140, sortKey: "modified" } ]
//                titleSortKey: "name"; sortKey: "name"; ascending: true
//                onSortRequested: (key, asc) => model.sortBy(key, asc); onActivated: i => open(i) }
// The first column is the icon (an image url from iconRole, else a Lucide name from iconNameRole) and the
// title; it takes the width left over. dimRole rows are drawn faded (hidden files). Selection and keys work as in
// ThumbnailGrid: click selects, Ctrl+click toggles, Shift+click and Shift+arrows extend, Ctrl+A selects all, Enter
// emits activated(index); selection is the sorted list of selected rows, setSelection(rows) sets it in one pass. dragData: optional function(rows)
// returning a mimeData object ({ "text/uri-list": "..." }); dragging a selected row drags the selection out
// (dragActions, Copy | Link by default).
// File manager parts, all off or unseen until used (same in ThumbnailGrid):
//   contextRequested(index, x, y): right click or the Menu key / Shift+F10; index -1 on empty space; x, y in the
//     view, so `menu.popup(list, x, y)`. A right click on an unselected row selects it first.
//   rename: renameIndex = i (or F2 with renamable: true) opens an editor over the name with the part before the
//     extension selected (the whole name for folderRole rows); Enter or leaving commits renameCommitted(index,
//     text) when the text changed, Esc cancels; renameIndex goes back to -1.
//   typeAheadRole: "name" turns on type-to-jump: letters typed within a second jump to the next row starting with them.
//   spaceSelects: false leaves a plain Space to the host (Keys.onSpacePressed: preview.toggle()); Ctrl+Space toggles.
//   acceptDrops: true takes url drops: a folderRole row under the pointer is highlighted (dropIndex) and gets
//     dropOnIndex(index, urls, action); elsewhere index is -1 (into this folder).
//   columnWidths: [w0, w1, ...] overrides the columns' widths; the header grips (resizableColumns) set it, so
//     save it from onColumnWidthsChanged and give it back at start-up.
//   keyRole: "path" keeps the selection, the current row and an open rename on the same keys across model resets,
//     re-sorts, inserts and removes (one C++ pass per change).
import QtQuick
import QtQuick.Controls.Basic as B

ListView {
    id: root
    property var columns: []
    property color headerColor: Theme.background // the pinned header's fill: match the surface the list sits on (Theme.card in a Card)
    property string iconRole: "icon"
    property string iconNameRole: "iconName"
    property string titleRole: "title"
    property string dimRole: "dim"
    property string titleTitle: qsTr("名称")
    property string titleSortKey: ""
    property string sortKey: ""
    property bool ascending: true
    property int rowHeight: 30
    property bool multiSelect: true
    property var dragData: null
    property int dragActions: Qt.CopyAction | Qt.LinkAction
    property string keyRole: ""
    property string typeAheadRole: ""
    property string folderRole: ""
    property bool renamable: false
    property bool spaceSelects: true // false: a plain Space goes on to the host (preview); Ctrl+Space still toggles
    property int renameIndex: -1
    property bool acceptDrops: false
    property var columnWidths: []
    property bool resizableColumns: true
    readonly property int dropIndex: priv.dropIndex
    readonly property var selection: kit.list
    readonly property int selectionCount: kit.list.length
    property bool draggingOut: false // a drag from this list is in flight (its own rows are no drop target)
    readonly property alias kit: kit
    signal activated(int index)
    signal sortRequested(string key, bool ascending)
    signal contextRequested(int index, real x, real y)
    property var contextMenu: null // a Menu opened where contextRequested fires (the rows are selected first)
    onContextRequested: (i, px, py) => { if (contextMenu) contextMenu.popup(root, px, py); }
    signal renameCommitted(int index, string text)
    signal dropOnIndex(int index, var urls, int action)

    function isSelected(i) { return kit.map[i] === true; }
    function clearSelection() { kit.set([]); }
    function selectAll() { kit.selectAll(); }
    function select(i, modifiers) { kit.select(i, modifiers); }
    // exactly these rows, in one pass: put a kept selection back after the model moved rows (select() per row
    // copies and re-sorts the selection each time, quadratic for thousands of rows); rows outside the model are dropped
    function setSelection(rows) {
        const n = count;
        kit.set(rows.filter(r => r >= 0 && r < n).sort((a, b) => a - b).filter((r, k, all) => k === 0 || r !== all[k - 1]));
    }
    function requestSort(key) {
        if (key)
            sortRequested(key, key === sortKey ? !ascending : true);
    }
    function columnWidth(i) { return columnWidths[i] > 0 ? columnWidths[i] : (columns[i].width || 100); }
    function setColumnWidth(i, w) {
        const out = columns.map((c, k) => columnWidths[k] > 0 ? columnWidths[k] : 0);
        out[i] = w < 0 ? 0 : Math.round(Math.max(40, Math.min(w, width - (fixedWidth - columnWidth(i)) - 120)));
        columnWidths = out;
    }
    function isFolder(i) { return !!folderRole && i >= 0 && !!kit.valueAt(i, folderRole); }
    // a row's top in content coordinates: its delegate's own y (a ListView does not always start row 0 at 0)
    function rowY(i) { const it = itemAtIndex(i); return it ? it.y : i * rowHeight; }
    function placeEditor() { if (renameIndex >= 0) editor.y = rowY(renameIndex) + 3; }
    function moveRename(row) {
        if (row < 0) {
            editor.finish(false);
            return;
        }
        priv.moving = true;
        renameIndex = row;
        priv.moving = false;
        placeEditor();
    }
    function contextAt(px, py, fromKey) {
        let i = fromKey ? currentIndex : (py < (headerItem ? headerItem.height : 0) ? -2 : indexAt(px + contentX, py + contentY));
        if (i === -2)
            return;
        if (i >= 0 && !fromKey && !isSelected(i))
            select(i, 0);
        if (fromKey) {
            if (i >= 0) {
                positionViewAtIndex(i, ListView.Contain);
                px = 40;
                py = rowY(i) - contentY + rowHeight;
            } else {
                px = 24;
                py = (headerItem ? headerItem.height : 0) + 8;
            }
        }
        contextRequested(i, px, py);
    }

    readonly property real fixedWidth: columns.reduce((s, c, k) => s + columnWidth(k), 0)
    readonly property real titleWidth: Math.max(80, width - fixedWidth)
    clip: true
    focus: true
    activeFocusOnTab: true
    keyNavigationEnabled: false
    highlightFollowsCurrentItem: false
    boundsBehavior: Flickable.StopAtBounds
    HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
    reuseItems: true
    currentIndex: -1
    cacheBuffer: rowHeight * 10
    headerPositioning: ListView.OverlayHeader
    B.ScrollBar.vertical: ScrollBar {}

    ItemViewKit { id: kit; view: root; multiSelect: root.multiSelect; keyRole: root.keyRole; typeAheadRole: root.typeAheadRole }
    QtObject {
        id: priv
        property int dropIndex: -1
        property bool moving: false
        property string original: ""
    }
    onModelChanged: kit.modelReplaced()
    onCountChanged: kit.countChanged()
    onOriginYChanged: Qt.callLater(placeEditor) // rows moved, or the grid reflowed: after the relayout
    onRenameIndexChanged: {
        if (priv.moving)
            return;
        if (renameIndex < 0 || renameIndex >= count) {
            editor.finish(false);
            return;
        }
        positionViewAtIndex(renameIndex, ListView.Contain);
        placeEditor();
        priv.original = String(kit.valueAt(renameIndex, titleRole) ?? "");
        editor.begin(priv.original, !isFolder(renameIndex));
    }

    Keys.onPressed: event => {
        const last = count - 1;
        const plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            contextAt(0, 0, true);
            event.accepted = true;
            return;
        }
        if (last < 0)
            return;
        const page = Math.max(1, Math.floor(height / rowHeight) - 1);
        const cur = Math.max(0, currentIndex);
        let to = -1;
        switch (event.key) {
        case Qt.Key_Up: to = cur - 1; break;
        case Qt.Key_Down: to = currentIndex < 0 ? 0 : cur + 1; break;
        case Qt.Key_Home: to = 0; break;
        case Qt.Key_End: to = last; break;
        case Qt.Key_PageUp: to = cur - page; break;
        case Qt.Key_PageDown: to = cur + page; break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (currentIndex >= 0)
                activated(currentIndex);
            event.accepted = true;
            return;
        case Qt.Key_Space:
            if (plain && kit.typed !== "" && kit.typeAhead(" "))
                event.accepted = true;
            else if (spaceSelects || (event.modifiers & Qt.ControlModifier)) {
                select(cur, event.modifiers | Qt.ControlModifier);
                event.accepted = true;
            } // else left to the host (Keys.onSpacePressed on an ancestor: Quick Look)
            return;
        case Qt.Key_A:
            if (event.modifiers & Qt.ControlModifier) {
                selectAll();
                event.accepted = true;
                return;
            }
            if (plain && kit.typeAhead(event.text))
                event.accepted = true;
            return;
        case Qt.Key_F2:
            if (renamable && currentIndex >= 0) {
                renameIndex = currentIndex;
                event.accepted = true;
            }
            return;
        default:
            if (plain && kit.typeAhead(event.text))
                event.accepted = true;
            return;
        }
        event.accepted = true;
        to = Math.max(0, Math.min(last, to));
        if (event.modifiers & Qt.ShiftModifier)
            select(to, Qt.ShiftModifier);
        else if (event.modifiers & Qt.ControlModifier)
            currentIndex = to;
        else
            select(to, 0);
        positionViewAtIndex(to, ListView.Contain);
    }

    header: DetailListHeader { view: root }
    delegate: DetailListRow { view: root }

    InlineRename {
        id: editor
        parent: root.contentItem // content coordinates, so it scrolls with its row
        x: 32 // y: placeEditor()
        width: root.titleWidth - 38
        height: root.rowHeight - 6
        onCommitted: text => {
            const i = root.renameIndex, changed = text.trim() !== "" && text !== priv.original;
            root.renameIndex = -1;
            if (hadFocus)
                root.forceActiveFocus(Qt.OtherFocusReason);
            if (changed)
                root.renameCommitted(i, text);
        }
        onCanceled: {
            root.renameIndex = -1;
            if (hadFocus)
                root.forceActiveFocus(Qt.OtherFocusReason);
        }
    }
    TapHandler {
        parent: root // not the content item, so empty space below the rows counts too
        acceptedButtons: Qt.RightButton
        // eventPoint.position is in the content item here; take the view's own coordinates from the scene
        onTapped: eventPoint => {
            const p = root.mapFromItem(null, eventPoint.scenePosition.x, eventPoint.scenePosition.y);
            root.contextAt(p.x, p.y, false);
        }
    }
    DropArea {
        parent: root
        anchors.fill: parent
        enabled: root.acceptDrops
        function target(d) {
            const i = d.y < (root.headerItem ? root.headerItem.height : 0) ? -1 : root.indexAt(d.x + root.contentX, d.y + root.contentY);
            return i >= 0 && root.isFolder(i) && !(root.draggingOut && root.isSelected(i)) ? i : -1;
        }
        onEntered: drag => { drag.accepted = drag.hasUrls; priv.dropIndex = drag.accepted ? target(drag) : -1; }
        onPositionChanged: drag => priv.dropIndex = target(drag)
        onExited: priv.dropIndex = -1
        onDropped: drop => {
            const i = target(drop);
            priv.dropIndex = -1;
            drop.accept(drop.proposedAction);
            root.dropOnIndex(i, drop.urls, drop.proposedAction);
        }
    }
}
