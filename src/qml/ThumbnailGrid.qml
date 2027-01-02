// ThumbnailGrid: a virtualised grid of image thumbnails (a folder, an album, an episode list).
//   ThumbnailGrid { anchors.fill: parent; model: files; cellSize: 160; onActivated: i => open(i) }
// Model rows carry an image url, a title and an optional badge ("GIF", "12P"); the role names are
// sourceRole / titleRole / badgeRole (showSubtitles adds a second, fainter line from subtitleRole). Images load
// asynchronously, decoded at the cell's size (sourceSize, in 32 px steps times the screen's device pixel ratio),
// behind a placeholder, and fade in once ready.
// Columns stretch to fill the width; aspect is the thumbnail's height / width; fillMode crops by default;
// compactRole names a role whose true rows (file type icons among photos) draw at half size, centred.
// Keys: arrows, Home / End, PageUp / PageDown move the current cell; Shift extends the selection from the
// anchor, Ctrl moves without selecting (Ctrl+Space toggles), Ctrl+A selects all; Enter emits activated(index).
// Mouse: click selects, Ctrl+click toggles, Shift+click selects a range, double click activates.
// selection is the sorted list of selected rows (cleared when the model resets); select(i, modifiers),
// setSelection(rows) (exactly those rows, one pass), clearSelection(), selectAll(), isSelected(i). dragData / dragActions drag the selection out, as in DetailList.
// File manager parts, off or unseen until used, as in DetailList: contextRequested(index, x, y) (right click,
// Menu key, Shift+F10; -1 on empty space), renameIndex / renamable (F2) + renameCommitted(index, text) with the
// editor under the thumbnail, typeAheadRole, acceptDrops + folderRole + dropOnIndex(index, urls, action), keyRole,
// spaceSelects: false (a plain Space goes on to the host, e.g. Keys.onSpacePressed: preview.toggle()).
// The rename editor and keyboard context position assume the default left-to-right flow.
// Row actions: cellActionIcon (a Lucide name; "" = off) puts a small round button at a cell's top right while the
// mouse is over it (the badge moves to its left); pressing it emits cellActionTriggered(index), e.g. 从列表移除.
// checkMode (a 选择 mode): every cell shows an empty tick, a plain click or Space toggles it, Shift+click adds a
// range, arrows move without selecting, double click does not activate (Enter still does), and a right click
// leaves the selection as it is.
import QtQuick
import QtQuick.Controls.Basic as B

GridView {
    id: root
    property int cellSize: 160
    property real aspect: 0.75
    property int spacing: Theme.space2
    property bool showTitles: true
    property int fillMode: Image.PreserveAspectCrop
    property string sourceRole: "source"
    property string titleRole: "title"
    property bool showSubtitles: false
    property string subtitleRole: "subtitle"
    property string badgeRole: "badge"
    property string compactRole: "" // rows where this role is true draw their image at half size, centred (file icons)
    property bool multiSelect: true
    property var dragData: null
    property int dragActions: Qt.CopyAction | Qt.LinkAction
    property string keyRole: ""
    property string typeAheadRole: ""
    property string folderRole: ""
    property bool renamable: false
    property string cellActionIcon: ""
    property string cellActionTip: ""
    property bool checkMode: false
    property bool spaceSelects: true // false: a plain Space goes on to the host (preview); Ctrl+Space still toggles
    property int renameIndex: -1
    property bool acceptDrops: false
    readonly property int dropIndex: priv.dropIndex
    readonly property var selection: kit.list
    readonly property int selectionCount: kit.list.length
    property bool draggingOut: false
    readonly property alias kit: kit
    signal activated(int index)
    signal contextRequested(int index, real x, real y)
    property var contextMenu: null // a Menu opened where contextRequested fires (the rows are selected first)
    onContextRequested: (i, px, py) => { if (contextMenu) contextMenu.popup(root, px, py); }
    signal renameCommitted(int index, string text)
    signal dropOnIndex(int index, var urls, int action)
    signal cellActionTriggered(int index)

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
    function isFolder(i) { return !!folderRole && i >= 0 && !!kit.valueAt(i, folderRole); }
    // a cell's corner in content coordinates: its delegate's own position when it has one
    function cellX(i) { const it = itemAtIndex(i); return it ? it.x : (i % columns) * cellWidth; }
    function cellY(i) { const it = itemAtIndex(i); return it ? it.y : Math.floor(i / columns) * cellHeight; }
    function placeEditor() {
        if (renameIndex < 0)
            return;
        editor.x = cellX(renameIndex) + spacing / 2;
        editor.y = cellY(renameIndex) + spacing / 2 + (showTitles ? editor.frameHeight + Theme.space1 : editor.frameHeight - editor.height - Theme.space1);
    }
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
        let i = fromKey ? currentIndex : indexAt(px + contentX, py + contentY);
        if (i >= 0 && !fromKey && !checkMode && !isSelected(i))
            select(i, 0);
        if (fromKey) {
            if (i >= 0)
                positionViewAtIndex(i, GridView.Contain);
            px = i >= 0 ? cellX(i) + cellWidth / 2 - contentX : 24;
            py = i >= 0 ? cellY(i) + cellHeight * 0.6 - contentY : 24;
        }
        contextRequested(i, px, py);
    }

    readonly property int columns: Math.max(1, Math.floor((width - leftMargin - rightMargin) / (cellSize + spacing)))
    readonly property int titleHeight: (showTitles ? Theme.fontSmall + Theme.space3 : 0)
                                       + (showTitles && showSubtitles ? Theme.fontCaption + Theme.space1 : 0)
    cellWidth: Math.floor((width - leftMargin - rightMargin) / columns)
    cellHeight: Math.round((cellWidth - spacing) * aspect) + titleHeight + spacing
    cacheBuffer: cellHeight * 2 // decode about two rows ahead in each direction
    reuseItems: true
    clip: true
    focus: true
    activeFocusOnTab: true
    keyNavigationEnabled: false // handled below, so Shift / Ctrl can shape the selection
    highlightFollowsCurrentItem: false
    boundsBehavior: Flickable.StopAtBounds
    HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
    currentIndex: -1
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
    onCellWidthChanged: if (renameIndex >= 0) Qt.callLater(() => { // laid out again: keep the cell in view
        if (renameIndex >= 0) { positionViewAtIndex(renameIndex, GridView.Contain); placeEditor(); }
    })
    onRenameIndexChanged: {
        if (priv.moving)
            return;
        if (renameIndex < 0 || renameIndex >= count) {
            editor.finish(false);
            return;
        }
        positionViewAtIndex(renameIndex, GridView.Contain);
        placeEditor();
        priv.original = String(kit.valueAt(renameIndex, titleRole) ?? "");
        editor.begin(priv.original, !isFolder(renameIndex));
    }

    Keys.onPressed: event => {
        const plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            contextAt(0, 0, true);
            event.accepted = true;
            return;
        }
        const last = count - 1;
        if (last < 0)
            return;
        const rows = Math.max(1, Math.floor(height / cellHeight));
        const cur = Math.max(0, currentIndex);
        let to = -1;
        switch (event.key) {
        case Qt.Key_Left: to = cur - 1; break;
        case Qt.Key_Right: to = cur + 1; break;
        case Qt.Key_Up: to = cur - columns; break;
        case Qt.Key_Down: to = cur + columns; break;
        case Qt.Key_Home: to = 0; break;
        case Qt.Key_End: to = last; break;
        case Qt.Key_PageUp: to = cur - columns * rows; break;
        case Qt.Key_PageDown: to = cur + columns * rows; break;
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
            } else if (plain && kit.typeAhead(event.text)) {
                event.accepted = true;
            }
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
        if (currentIndex < 0)
            to = 0;
        to = Math.max(0, Math.min(last, to));
        if (event.modifiers & Qt.ShiftModifier)
            select(to, checkMode ? Qt.ShiftModifier | Qt.ControlModifier : Qt.ShiftModifier);
        else if (checkMode || (event.modifiers & Qt.ControlModifier))
            currentIndex = to;
        else
            select(to, 0);
        positionViewAtIndex(to, GridView.Contain);
    }

    delegate: ThumbnailCell { view: root }

    InlineRename {
        id: editor
        parent: root.contentItem // content coordinates, so it scrolls with its row
        readonly property real frameHeight: Math.round((root.cellWidth - root.spacing) * root.aspect)
        // x, y: placeEditor()
        width: root.cellWidth - root.spacing
        height: Theme.fontSmall + 12
        horizontalAlignment: TextInput.AlignHCenter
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
        parent: root // not the content item, so empty space after the last cell counts too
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
            const i = root.indexAt(d.x + root.contentX, d.y + root.contentY);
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
