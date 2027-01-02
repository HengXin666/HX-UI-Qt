// Toolbar: a row (or column) of actions with a single Tab stop, as WAI-ARIA toolbar. Left / Right (Up / Down when
// vertical), Home and End move the focus between its buttons and segmented controls, wrapping at the ends; Tab
// leaves the toolbar. A search field keeps its own Tab stop and its arrows (they move the text cursor). The toolbar
// only lays out: its children carry their own look, the container fill is `fill`.
// Port of HX-UI 2.33.0 src/components/ui/toolbar.tsx (Toolbar, toolbar.tsx:11-36; the Radix Toolbar roving focus).
//   Toolbar {
//       Accessible.name: "待办"
//       SegmentedControl { size: "sm"; model: ["列表", "看板"] }   // ToolbarToggleGroup
//       ToolbarSeparator {}
//       SearchField { size: "sm"; placeholderText: "搜索" }       // ToolbarSearch
//       ToolbarSpacer {}
//       ToolbarButton { variant: "default"; text: "新建" }
//   }
// variant: default (bare) | outline (hairline, rounded, Theme.background) | muted (rounded, Theme.muted)
// (toolbar.tsx:23-32; `fill` stands for --hx-toolbar-bg). orientation: Qt.Horizontal | Qt.Vertical. A child that
// should not take part in the arrows sets `property bool toolbarSkip: true`. Groups (toolbar.tsx:38-41) are plain
// Row / RowLayout children: the arrows walk into them in order. The toolbar does not wrap (HX-UI's flex-wrap).
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    property string variant: "default" // default | outline | muted
    property int orientation: Qt.Horizontal
    readonly property bool vertical: orientation === Qt.Vertical
    property color fill: variant === "outline" ? Theme.background : Theme.muted // --hx-toolbar-bg
    property int spacing: Theme.space1 // gap-1
    property bool loop: true // the arrows wrap from the last item to the first (Radix loop)
    readonly property int padding: variant === "default" ? 0 : Theme.space1 // p-1
    default property alias content: grid.data
    readonly property alias layout: grid
    property var stops: []      // the items the arrows move between, in order
    property int current: 0     // the stop that holds the toolbar's Tab stop

    implicitWidth: grid.implicitWidth + 2 * padding
    implicitHeight: grid.implicitHeight + 2 * padding
    Accessible.role: Accessible.ToolBar

    // focus capabilities before the toolbar took the Tab stop off an item: item -> focusPolicy | activeFocusOnTab
    property var _own: new Map()
    function _textInput(it) { return "cursorPosition" in it && "selectAll" in it; }
    function _focusable(it) {
        if (!it || !it.visible || !it.enabled || it.toolbarSkip === true || _textInput(it))
            return false;
        if (_own.has(it))
            return true;
        return "focusPolicy" in it ? (it.focusPolicy & Qt.TabFocus) !== 0 : it.activeFocusOnTab === true;
    }
    function _collect(item, out) {
        for (const c of item.children) {
            if (_focusable(c))
                out.push(c);
            else if (c.visible && !_textInput(c) && c.toolbarSkip !== true)
                _collect(c, out);
        }
    }
    // Finds the stops again and gives the Tab stop to `current` alone (call after adding or hiding items).
    function rescan() {
        const found = [];
        _collect(grid, found);
        for (const it of stops)
            if (found.indexOf(it) < 0)
                _give(it, true);
        stops = found;
        current = Math.max(0, Math.min(current, found.length - 1));
        for (let i = 0; i < found.length; ++i)
            _give(found[i], i === current);
    }
    function _give(it, tab) {
        if (!_own.has(it))
            _own.set(it, "focusPolicy" in it ? it.focusPolicy : it.activeFocusOnTab);
        const own = _own.get(it);
        if ("focusPolicy" in it)
            it.focusPolicy = tab ? own : own & ~Qt.TabFocus;
        else
            it.activeFocusOnTab = tab ? own : false;
    }
    function indexOfFocus() {
        const f = Window.activeFocusItem;
        for (let i = 0; i < stops.length; ++i)
            for (let p = f; p; p = p.parent)
                if (p === stops[i])
                    return i;
        return -1;
    }
    // Moves the focus to stop `i` (the keyboard's way: the focus ring shows) and makes it the Tab stop.
    function focusStop(i) {
        if (i < 0 || i >= stops.length)
            return;
        current = i;
        stops[i].forceActiveFocus(Qt.TabFocusReason); // first: an item cannot drop its Tab stop while it has the focus
        for (let k = 0; k < stops.length; ++k)
            _give(stops[k], k === i);
    }

    Component.onCompleted: Qt.callLater(rescan)
    // a click (or Tab) on an item makes it the Tab stop, as Radix does
    readonly property Item focusedItem: Window.activeFocusItem
    onFocusedItemChanged: {
        const i = indexOfFocus();
        if (i >= 0 && i !== current) {
            current = i;
            for (let k = 0; k < stops.length; ++k)
                _give(stops[k], k === i);
        }
    }
    Keys.onPressed: event => {
        const prev = vertical ? Qt.Key_Up : Qt.Key_Left, next = vertical ? Qt.Key_Down : Qt.Key_Right;
        if (event.key !== prev && event.key !== next && event.key !== Qt.Key_Home && event.key !== Qt.Key_End)
            return;
        rescan();
        const i = indexOfFocus(), n = stops.length;
        if (i < 0 || n === 0)
            return; // the focus is in a search field or outside: not ours
        let to = event.key === Qt.Key_Home ? 0 : event.key === Qt.Key_End ? n - 1 : i + (event.key === next ? 1 : -1);
        if (to < 0 || to >= n)
            to = loop ? (to + n) % n : i;
        focusStop(to);
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        visible: root.variant !== "default"
        radius: Theme.radiusLg // rounded-lg
        color: root.fill
        border.width: root.variant === "outline" ? Theme.hairline : 0
        border.color: Theme.border
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
    }
    GridLayout {
        id: grid
        readonly property bool vertical: root.vertical // read by ToolbarSpacer / ToolbarSeparator
        anchors.fill: parent
        anchors.margins: root.padding
        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        rowSpacing: root.spacing
        columnSpacing: root.spacing
        onChildrenChanged: Qt.callLater(root.rescan)
    }
}
