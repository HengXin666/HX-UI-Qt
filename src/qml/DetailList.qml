// DetailList: a virtualised list with an icon, a name and sortable columns (files, tracks, downloads).
//   DetailList { model: files; iconRole: "icon"; titleRole: "name"
//                columns: [ { role: "sizeText", title: "大小", width: 90, align: "right", sortKey: "size" },
//                           { role: "modifiedText", title: "修改时间", width: 140, sortKey: "modified" } ]
//                titleSortKey: "name"; sortKey: "name"; ascending: true
//                onSortRequested: (key, asc) => model.sortBy(key, asc); onActivated: i => open(i) }
// The first column is the icon (an image url from iconRole, else a Lucide name from iconNameRole) and the
// title; it takes the width left over.
// dimRole rows are drawn faded (hidden files). Selection and keys work as in ThumbnailGrid: click selects,
// Ctrl+click toggles, Shift+click and Shift+arrows extend, Ctrl+A selects all, Enter emits activated(index);
// selection is the sorted list of selected rows. dragData: optional function(rows) returning a mimeData
// object ({ "text/uri-list": "..." }); dragging a selected row then drags the selection out of the window.
import QtQuick
import QtQuick.Controls.Basic as B

ListView {
    id: root
    property var columns: []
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
    readonly property var selection: priv.list
    readonly property int selectionCount: priv.list.length
    signal activated(int index)
    signal sortRequested(string key, bool ascending)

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
    function requestSort(key) {
        if (key)
            sortRequested(key, key === sortKey ? !ascending : true);
    }

    readonly property real fixedWidth: columns.reduce((s, c) => s + (c.width || 100), 0)
    clip: true
    focus: true
    activeFocusOnTab: true
    keyNavigationEnabled: false
    highlightFollowsCurrentItem: false
    boundsBehavior: Flickable.StopAtBounds
    reuseItems: true
    currentIndex: -1
    cacheBuffer: rowHeight * 10
    headerPositioning: ListView.OverlayHeader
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
        to = Math.max(0, Math.min(last, to));
        if (event.modifiers & Qt.ShiftModifier)
            select(to, Qt.ShiftModifier);
        else if (event.modifiers & Qt.ControlModifier)
            currentIndex = to;
        else
            select(to, 0);
        positionViewAtIndex(to, ListView.Contain);
    }

    header: Rectangle {
        z: 2
        width: root.width
        height: 30
        color: Theme.background
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
        Row {
            anchors.fill: parent
            Repeater {
                model: [{ title: root.titleTitle, sortKey: root.titleSortKey, width: root.width - root.fixedWidth }].concat(root.columns)
                delegate: Item {
                    id: head
                    required property var modelData
                    readonly property bool sorted: !!modelData.sortKey && modelData.sortKey === root.sortKey
                    width: modelData.width || 100
                    height: parent.height
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: head.modelData.align === "right" ? undefined : parent.left
                        anchors.right: head.modelData.align === "right" ? parent.right : undefined
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 4
                        Text {
                            text: head.modelData.title || ""
                            color: head.sorted || headArea.containsMouse ? Theme.foreground : Theme.mutedForeground
                            font.pixelSize: Theme.fontSmall
                            font.weight: Font.Medium
                        }
                        Icon {
                            visible: head.sorted
                            anchors.verticalCenter: parent.verticalCenter
                            name: root.ascending ? "arrow-up" : "arrow-down"
                            size: 12
                            color: Theme.brand
                        }
                    }
                    MouseArea {
                        id: headArea
                        anchors.fill: parent
                        enabled: !!head.modelData.sortKey
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.requestSort(head.modelData.sortKey)
                    }
                }
            }
        }
    }

    delegate: Item {
        id: line
        required property var model
        required property int index
        readonly property bool current: root.currentIndex === index
        readonly property bool selected: priv.map[index] === true
        readonly property bool dim: !!model[root.dimRole]
        width: root.width
        height: root.rowHeight

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            radius: Theme.radiusSm
            color: line.selected ? Theme.brandSoft : hover.hovered ? Theme.hover : "transparent"
            border.width: line.current && root.activeFocus ? 1 : 0
            border.color: Theme.ring
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Row {
            anchors.fill: parent
            opacity: line.dim ? 0.55 : 1
            Item {
                width: root.width - root.fixedWidth
                height: parent.height
                Image {
                    id: icon
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    source: line.model[root.iconRole] || ""
                    sourceSize: Qt.size(36, 36)
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                }
                Icon {
                    anchors.centerIn: icon
                    visible: icon.source.toString() === ""
                    name: line.model[root.iconNameRole] || "file"
                    size: 16
                    color: Theme.mutedForeground
                }
                Text {
                    anchors.left: icon.right
                    anchors.leftMargin: 8
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.model[root.titleRole] || ""
                    elide: Text.ElideMiddle
                    color: Theme.foreground
                    font.pixelSize: Theme.fontBody
                }
            }
            Repeater {
                model: root.columns
                delegate: Text {
                    required property var modelData
                    width: modelData.width || 100
                    height: line.height
                    leftPadding: 12
                    rightPadding: 12
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: modelData.align === "right" ? Text.AlignRight : Text.AlignLeft
                    text: line.model[modelData.role] !== undefined ? String(line.model[modelData.role]) : ""
                    elide: Text.ElideRight
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontSmall
                    font.features: { "tnum": 1 }
                }
            }
        }
        HoverHandler { id: hover }
        MouseArea {
            id: area
            anchors.fill: parent
            drag.target: root.dragData ? dragProxy : null
            onPressed: mouse => {
                root.forceActiveFocus(Qt.MouseFocusReason);
                if (!line.selected || mouse.modifiers !== Qt.NoModifier)
                    root.select(line.index, mouse.modifiers);
                else
                    root.currentIndex = line.index;
            }
            onReleased: mouse => {
                if (!drag.active && line.selected && mouse.modifiers === Qt.NoModifier && root.selectionCount > 1)
                    root.select(line.index, 0);
                dragProxy.Drag.drop();
                dragProxy.x = 0;
                dragProxy.y = 0;
            }
            onDoubleClicked: root.activated(line.index)
        }
        Item {
            id: dragProxy
            width: 1
            height: 1
            Drag.active: area.drag.active
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction | Qt.LinkAction
            Drag.mimeData: root.dragData && area.drag.active ? root.dragData(root.selection) : ({})
        }
    }
}
