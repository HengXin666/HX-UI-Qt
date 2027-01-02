// SearchPicker: an anchored, searchable floating list for picking one item out of many (thousands: model-driven and
// virtualised, searched by the caller). It opens beside its anchor: below when the list fits, else on the roomier
// side with a shorter list, so the anchor stays in view. Typing emits searchChanged(text) `debounce` ms after the
// last key (run the query server-side), Up / Down move, Enter picks (the first row when none is highlighted), Esc
// closes; scrolling to the end emits loadMore() while hasMore.
//   SearchPicker {
//       id: picker
//       model: api.results          // QAbstractItemModel or ListModel (a JS array of objects works, without sections)
//       textRole: "name"; sectionRole: "section"; keyRole: "name"; currentKey: rule.target
//       loading: api.loading; hasMore: api.hasMore; errorText: api.error
//       placeholderText: "搜索组 / 节点"
//       trailing: Component { LatencyPill { property var row; size: "sm"; quiet: true; enabled: false
//                                           delay: row ? row.delay : 0 } }
//       onSearchChanged: text => api.query = text
//       onLoadMore: api.loadMore()
//       onPicked: (index, row) => rule.retarget(row.name)   // row: the row's roles, read it in the handler
//   }
//   Button { id: chip; onClicked: picker.openAt(chip) }
// Slots: header / footer (Components above the search line and below the list); leading / trailing (per row: a
// `property var row` on the slot's root gets the row's roles, `property bool current` whether it is the current one).
// currentRole: a bool role marking the current row, instead of keyRole == currentKey. edge: Qt.AlignLeft (default)
// lines the left edges up with the anchor, Qt.AlignRight the right edges. place() is the placement, without opening;
// setQuery(text) types into the search line.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.Popup {
    id: root
    property var model: null
    property string textRole: "text"
    property string sectionRole: ""
    property string keyRole: ""
    property var currentKey: undefined
    property string currentRole: ""
    property string placeholderText: qsTr("搜索")
    property string emptyText: qsTr("没有匹配的结果")
    property string errorText: ""
    property bool loading: false
    property bool hasMore: false
    property int debounce: 200
    property bool closeOnPick: true
    property Component leading: null
    property Component trailing: null
    property Component header: null
    property Component footer: null
    property int preferredWidth: 380
    property int preferredHeight: 460
    property int minimumHeight: 240
    property int rowHeight: Theme.controlHeight
    property int edge: Qt.AlignLeft
    property int margin: 8                     // kept from the overlay's edges
    property int gap: 4                        // between the anchor and the picker
    property bool upward: false                // set by openAt: the picker sits above its anchor
    readonly property string query: field.text
    readonly property alias currentIndex: list.currentIndex
    readonly property alias count: list.count
    readonly property ListView listView: list
    readonly property bool arrayModel: Array.isArray(model)
    signal searchChanged(string text)
    signal loadMore()
    signal picked(int index, var row)

    // Where the picker goes for an anchor rectangle `a` ({x, y, width, height}) inside `bounds` ({width, height}):
    // { x, y, height, upward }. Below when `preferredHeight` fits; else the roomier side, never under minimumHeight.
    function place(a, bounds) {
        const want = Math.min(preferredHeight, bounds.height - 2 * margin);
        const below = bounds.height - (a.y + a.height + gap) - margin, above = a.y - gap - margin;
        const down = below >= want || (above < want && below >= above);
        const h = Math.max(Math.min(minimumHeight, want), Math.min(want, down ? below : above));
        const left = edge === Qt.AlignRight ? a.x + a.width - width : a.x;
        const clamp = (v, lo, hi) => Math.max(lo, Math.min(v, hi));
        return { x: Math.round(clamp(left, margin, bounds.width - width - margin)),
                 y: Math.round(clamp(down ? a.y + a.height + gap : a.y - gap - h, margin, bounds.height - h - margin)),
                 height: Math.round(h), upward: !down };
    }
    // Opens beside `anchor` with an empty search line (searchChanged("") when it held text). The placement is
    // taken again once open and when the window resizes, so an anchor whose layout had not settled still lines up.
    property Item anchorItem: null
    function openAt(anchor) {
        anchorItem = anchor;
        reposition();
        clearQuery();
        list.currentIndex = -1;
        list.positionViewAtBeginning();
        open();
    }
    function reposition() {
        if (!parent || !anchorItem)
            return;
        const p = anchorItem.mapToItem(parent, 0, 0);
        const r = place({ x: p.x, y: p.y, width: anchorItem.width, height: anchorItem.height }, { width: parent.width, height: parent.height });
        x = r.x; y = r.y; height = r.height; upward = r.upward;
    }
    property bool _quiet: false
    function clearQuery() {
        debouncer.stop();
        if (field.text.length) {
            _quiet = true;
            field.text = "";
            _quiet = false;
            searchChanged("");
        }
    }
    // Types `text` into the search line (searchChanged follows after `debounce` ms, as for typing).
    function setQuery(text) { field.text = text; }
    function rowAt(i) {
        if (arrayModel)
            return i >= 0 && i < model.length ? model[i] : null;
        const it = list.itemAtIndex(i);
        return it ? it.row : null;
    }
    function pick(i) {
        if (i < 0 || i >= list.count)
            return;
        if (!arrayModel && !list.itemAtIndex(i))
            list.positionViewAtIndex(i, ListView.Contain);
        const row = rowAt(i);
        if (!row)
            return;
        picked(i, row);
        if (closeOnPick)
            close();
    }
    function move(step) {
        if (list.count === 0)
            return;
        const last = list.count - 1;
        if (step > 0 && list.currentIndex >= last && hasMore && !loading)
            loadMore();
        list.currentIndex = Math.max(0, Math.min(last, list.currentIndex < 0 && step < 0 ? 0 : list.currentIndex + step));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }
    function checkMore() {
        if (visible && hasMore && !loading && list.count > 0 && list.height > 0 && list.atYEnd)
            loadMore();
    }

    parent: B.Overlay.overlay
    width: preferredWidth
    height: preferredHeight                    // openAt sets it to the room beside the anchor
    padding: Theme.space3
    modal: false
    focus: true
    closePolicy: B.Popup.CloseOnEscape | B.Popup.CloseOnPressOutside
    transformOrigin: upward ? Item.Bottom : Item.Top
    background: PopupSurface { radius: Theme.skinValue("popupRadius", Theme.radiusLg) }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast; easing.type: Easing.OutCubic }
        NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.durFast } }
    onOpened: { reposition(); field.forceActiveFocus(); }
    Connections {
        target: root.visible ? root.parent : null
        function onWidthChanged() { root.reposition(); }
        function onHeightChanged() { root.reposition(); }
    }
    onHasMoreChanged: Qt.callLater(checkMore)
    onOpenedChanged: if (opened) Qt.callLater(checkMore)
    onLoadingChanged: Qt.callLater(checkMore)

    Timer {
        id: debouncer
        interval: Math.max(0, root.debounce)
        onTriggered: root.searchChanged(field.text)
    }

    contentItem: ColumnLayout {
        spacing: Theme.space2
        Loader {
            Layout.fillWidth: true
            active: root.header !== null
            visible: active
            sourceComponent: root.header
        }
        TextField {
            id: field
            Layout.fillWidth: true
            size: "sm"
            iconName: "search"
            placeholderText: root.placeholderText
            Accessible.role: Accessible.EditableText
            Accessible.name: root.placeholderText
            onTextChanged: {
                list.currentIndex = -1;
                if (root._quiet)
                    return;
                if (root.debounce <= 0)
                    root.searchChanged(text);
                else
                    debouncer.restart();
            }
            Keys.onUpPressed: root.move(-1)
            Keys.onDownPressed: root.move(1)
            Keys.onReturnPressed: root.pick(Math.max(0, list.currentIndex))
            Keys.onEnterPressed: root.pick(Math.max(0, list.currentIndex))
            Keys.onEscapePressed: root.close()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                    const step = Math.max(1, Math.floor(list.height / root.rowHeight));
                    root.move(event.key === Qt.Key_PageDown ? step : -step);
                    event.accepted = true;
                }
            }
            IconButton {
                visible: field.text.length > 0
                iconName: "x"
                size: 22
                iconSize: 13
                tip: qsTr("清除")
                focusPolicy: Qt.NoFocus
                onClicked: { field.clear(); field.forceActiveFocus(); }
            }
        }
        Item { // the list, and the states shown over it when it is empty
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                id: list
                anchors.fill: parent
                clip: true
                model: root.model
                currentIndex: -1
                boundsBehavior: Flickable.StopAtBounds
                HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
                keyNavigationEnabled: false
                highlightMoveDuration: 0
                reuseItems: true
                cacheBuffer: root.rowHeight * 8
                B.ScrollBar.vertical: ScrollBar {}
                section.property: root.sectionRole
                section.delegate: Text {
                    required property string section
                    width: ListView.view.width
                    height: section.length ? implicitHeight : 0
                    visible: section.length > 0
                    topPadding: Theme.space2
                    bottomPadding: 2
                    leftPadding: Theme.space2
                    text: section
                    color: Theme.textFaint
                    font.pixelSize: Theme.fontCaption
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                delegate: SearchPickerRow { picker: root }
                onAtYEndChanged: root.checkMore()
                onCountChanged: Qt.callLater(root.checkMore)
                footer: Item {
                    width: ListView.view ? ListView.view.width : 0
                    height: root.hasMore || (root.loading && list.count > 0) ? root.rowHeight : 0
                    Spinner { anchors.centerIn: parent; size: 14; running: root.loading && list.count > 0; visible: running }
                }
            }
            Spinner {
                objectName: "searchPickerLoading"
                anchors.centerIn: parent
                size: 18
                running: list.count === 0 && root.loading
                visible: running
            }
            EmptyState {
                objectName: "searchPickerEmpty"
                anchors.centerIn: parent
                width: parent.width
                visible: list.count === 0 && !root.loading
                iconName: root.errorText !== "" ? "circle-alert" : "search"
                title: root.errorText !== "" ? qsTr("读不到结果") : root.emptyText
                text: root.errorText
            }
        }
        Loader {
            Layout.fillWidth: true
            active: root.footer !== null
            visible: active
            sourceComponent: root.footer
        }
    }
}
