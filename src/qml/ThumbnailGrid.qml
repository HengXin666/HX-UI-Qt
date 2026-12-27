// ThumbnailGrid: a virtualised grid of image thumbnails (a folder, an album, an episode list).
//   ThumbnailGrid { anchors.fill: parent; model: files; cellSize: 160; onActivated: i => open(i) }
// Model rows carry an image url, a title and an optional badge ("GIF", "12P"); the role names are
// sourceRole / titleRole / badgeRole (showSubtitles adds a second, fainter line from subtitleRole). Images load asynchronously, decoded at the cell's size (sourceSize, in
// 32 px steps times the screen's device pixel ratio), behind a placeholder, and fade in once ready.
// Columns stretch to fill the width; aspect is the thumbnail's height / width; fillMode crops by default;
// compactRole names a role whose true rows (file type icons among photos) draw at half size, centred.
// Keys: arrows, Home / End, PageUp / PageDown move the current cell; Shift extends the selection from the
// anchor, Ctrl moves without selecting (Ctrl+Space toggles), Ctrl+A selects all; Enter emits activated(index).
// Mouse: click selects, Ctrl+click toggles, Shift+click selects a range, double click activates.
// selection is the sorted list of selected rows (cleared when the model resets); select(i, modifiers),
// clearSelection(), selectAll(), isSelected(i).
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
    readonly property var selection: priv.list
    readonly property int selectionCount: priv.list.length
    signal activated(int index)

    function isSelected(i) { return priv.map[i] === true; }
    function clearSelection() { priv.set([]); }
    function selectAll() {
        const all = [];
        for (let i = 0; i < count; ++i)
            all.push(i);
        priv.set(multiSelect ? all : (currentIndex >= 0 ? [currentIndex] : []));
    }
    function select(i, modifiers) {
        if (i < 0 || i >= count)
            return;
        const mods = modifiers || 0;
        if (multiSelect && (mods & Qt.ShiftModifier)) {
            const a = priv.anchor >= 0 ? priv.anchor : i, out = (mods & Qt.ControlModifier) ? priv.list.slice() : [];
            for (let k = Math.min(a, i); k <= Math.max(a, i); ++k)
                if (out.indexOf(k) < 0)
                    out.push(k);
            priv.set(out);
        } else if (multiSelect && (mods & Qt.ControlModifier)) {
            priv.set(isSelected(i) ? priv.list.filter(k => k !== i) : priv.list.concat([i]));
            priv.anchor = i;
        } else {
            priv.set([i]);
            priv.anchor = i;
        }
        currentIndex = i;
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
    currentIndex: -1
    B.ScrollBar.vertical: ScrollBar {}

    QtObject {
        id: priv
        property var list: []
        property var map: ({})
        property int anchor: -1
        function set(rows) {
            const m = {};
            rows.forEach(r => m[r] = true);
            map = m;
            list = rows.slice().sort((a, b) => a - b);
        }
    }
    onModelChanged: { priv.set([]); priv.anchor = -1; }
    onCountChanged: if (priv.list.length && priv.list[priv.list.length - 1] >= count) priv.set(priv.list.filter(k => k < count))

    Keys.onPressed: event => {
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
            select(cur, event.modifiers | Qt.ControlModifier);
            event.accepted = true;
            return;
        case Qt.Key_A:
            if (event.modifiers & Qt.ControlModifier) {
                selectAll();
                event.accepted = true;
            }
            return;
        default:
            return;
        }
        event.accepted = true;
        if (currentIndex < 0)
            to = 0;
        to = Math.max(0, Math.min(last, to));
        if (event.modifiers & Qt.ShiftModifier)
            select(to, Qt.ShiftModifier);
        else if (event.modifiers & Qt.ControlModifier)
            currentIndex = to;
        else
            select(to, 0);
        positionViewAtIndex(to, GridView.Contain);
    }

    delegate: Item {
        id: cell
        required property var model
        required property int index
        // a JS array row arrives as modelData; a ListModel / C++ model row as named roles on `model`
        readonly property var row: model.modelData !== undefined && model.modelData !== null && typeof model.modelData === "object"
                                   ? model.modelData : model
        readonly property bool current: root.currentIndex === index
        readonly property bool selected: priv.map[index] === true
        readonly property bool compact: root.compactRole !== "" && !!row[root.compactRole]
        readonly property string badge: row[root.badgeRole] !== undefined && row[root.badgeRole] !== null ? String(row[root.badgeRole]) : ""
        width: root.cellWidth
        height: root.cellHeight

        Rectangle {
            id: frame
            x: root.spacing / 2
            y: root.spacing / 2
            width: cell.width - root.spacing
            height: Math.round(width * root.aspect)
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
                source: cell.row[root.sourceRole] || ""
                asynchronous: true
                cache: true
                fillMode: cell.compact ? Image.PreserveAspectFit : root.fillMode
                // decode small: the cell's size in 32 px steps, so a window resize does not re-decode every image
                sourceSize: Qt.size(Math.ceil(frame.width * Screen.devicePixelRatio / 32) * 32,
                                    Math.ceil(frame.height * Screen.devicePixelRatio / 32) * 32)
                opacity: status === Image.Ready ? 1 : 0
                // a 0 ms Animator never lands, so reduced motion skips the Behavior instead
                Behavior on opacity { enabled: !Theme.reducedMotion; OpacityAnimator { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            }
            Rectangle {
                anchors.fill: parent
                color: cell.selected ? Theme.brandSoft : hover.hovered ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }
            Rectangle {
                visible: cell.badge.length > 0
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.space1 + 2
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
            Rectangle {
                visible: cell.selected
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: Theme.space1 + 2
                width: 20
                height: 20
                radius: 10
                color: Theme.brand
                Icon { anchors.centerIn: parent; name: "check"; size: 13; strokeWidth: 3; color: Theme.brandForeground }
            }
        }
        // current cell: brand ring, softer when the grid is not focused
        Rectangle {
            anchors.fill: frame
            anchors.margins: -3
            radius: frame.radius + 3
            color: "transparent"
            border.width: 2
            border.color: root.activeFocus ? Theme.brand : Theme.ring
            visible: cell.current
        }
        Text {
            visible: root.showTitles
            anchors.top: frame.bottom
            anchors.topMargin: Theme.space1 + 2
            x: frame.x
            width: frame.width
            text: cell.row[root.titleRole] || ""
            color: cell.current || cell.selected ? Theme.foreground : Theme.mutedForeground
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideMiddle
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            visible: root.showTitles && root.showSubtitles
            anchors.top: frame.bottom
            anchors.topMargin: Theme.space1 + 2 + Theme.fontSmall + Theme.space1
            x: frame.x
            width: frame.width
            text: cell.row[root.subtitleRole] || ""
            color: Theme.textFaint
            font.pixelSize: Theme.fontCaption
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }
        HoverHandler { id: hover }
        MouseArea {
            anchors.fill: parent
            onClicked: mouse => {
                root.forceActiveFocus(Qt.MouseFocusReason);
                root.select(cell.index, mouse.modifiers);
            }
            onDoubleClicked: root.activated(cell.index)
        }
    }
}
