// VerticalTabBar: a column of tabs (icon + title) for many open folders or documents, à la a browser's
// vertical tabs. Model driven: the bar never changes the model, it asks the owner through signals.
//   VerticalTabBar {
//       model: tabs                          // ListModel, QAbstractItemModel or an array of objects
//       titleRole: "title"; iconRole: "icon" // tipRole: "path" for a fuller tooltip (default: the title)
//       currentIndex: 0
//       onActivated: i => openTab(i)
//       onCloseRequested: i => tabs.remove(i)
//       onMoved: (from, to) => tabs.move(from, to, 1)
//       onNewRequested: tabs.append({ title: "新标签", icon: "folder" })
//   }
// Mouse: click activates, middle click or the hover × closes, drag reorders (the rows make room, moved(from, to)
// on drop), the trailing + row asks for a new tab. Keyboard (bar focused): Up / Down, Home / End,
// Ctrl+Up / Ctrl+Down move the current tab, Delete closes it; Ctrl+Tab / Ctrl+Shift+Tab switch window-wide
// (`switchShortcuts: false` when two bars share a window). Long titles elide and show a Tooltip.
// Bind currentIndex and write it back in onActivated (and onMoved, with indexAfterMove(current, from, to)) to keep
// the binding; if the owner does not, the bar sets it. After a close the owner picks the next current tab.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as B

FocusScope {
    id: root
    property var model
    property int currentIndex: 0
    property string titleRole: "title"
    property string iconRole: "icon"
    property string tipRole: ""
    property bool closable: true
    property bool reorderable: true
    property bool showNew: true
    property string newText: "新建标签"
    property bool switchShortcuts: true
    property int rowHeight: 34
    readonly property int count: list.count
    signal activated(int index)
    signal closeRequested(int index)
    signal moved(int from, int to)
    signal newRequested()

    // drag state: the row being dragged and the slot it would drop into (-1 when idle)
    property int dragFrom: -1
    property int dragTo: -1
    property bool kbd: true // last input was the keyboard: the focus ring shows
    readonly property int step: rowHeight + list.spacing

    implicitWidth: 220
    implicitHeight: list.contentHeight
    activeFocusOnTab: true

    // the owner writes the new index back in its handler, so a bound currentIndex keeps its binding;
    // only when it did not does the bar set it itself
    function select(i) {
        if (i < 0 || i >= list.count || i === currentIndex)
            return;
        activated(i);
        if (currentIndex !== i) currentIndex = i;
    }
    function indexAfterMove(i, from, to) {
        if (i === from) return to;
        if (from < i && to >= i) return i - 1;
        if (from > i && to <= i) return i + 1;
        return i;
    }
    function move(from, to) {
        if (from === to || from < 0 || to < 0 || from >= list.count || to >= list.count)
            return;
        const cur = indexAfterMove(currentIndex, from, to);
        moved(from, to);
        if (currentIndex !== cur) currentIndex = cur;
    }
    function close(i) {
        if (closable && i >= 0 && i < list.count)
            closeRequested(i);
    }
    function value(m, role) {
        if (!role || !m) return undefined;
        const v = m[role];
        return v !== undefined ? v : (m.modelData && typeof m.modelData === "object" ? m.modelData[role] : undefined);
    }

    Keys.onPressed: ev => {
        kbd = true;
        const ctrl = ev.modifiers & Qt.ControlModifier;
        if (ev.key === Qt.Key_Up) ctrl && reorderable ? move(currentIndex, currentIndex - 1) : select(currentIndex - 1);
        else if (ev.key === Qt.Key_Down) ctrl && reorderable ? move(currentIndex, currentIndex + 1) : select(currentIndex + 1);
        else if (ev.key === Qt.Key_Home) select(0);
        else if (ev.key === Qt.Key_End) select(list.count - 1);
        else if (ev.key === Qt.Key_Delete) close(currentIndex);
        else return;
        ev.accepted = true;
    }
    onActiveFocusChanged: if (!activeFocus) kbd = true
    onCurrentIndexChanged: if (currentIndex >= 0 && currentIndex < list.count) list.positionViewAtIndex(currentIndex, ListView.Contain)

    Shortcut {
        enabled: root.switchShortcuts && root.visible && list.count > 1
        sequences: [StandardKey.NextChild]
        onActivated: root.select((root.currentIndex + 1) % list.count)
    }
    Shortcut {
        enabled: root.switchShortcuts && root.visible && list.count > 1
        sequences: [StandardKey.PreviousChild]
        onActivated: root.select((root.currentIndex - 1 + list.count) % list.count)
    }

    ListView {
        id: list
        anchors.fill: parent
        model: root.model
        spacing: 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // the mouse drags tabs, so the view itself only scrolls by wheel and scroll bar
        interactive: false
        B.ScrollBar.vertical: ScrollBar {}
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: ev => {
                const d = ev.pixelDelta.y !== 0 ? ev.pixelDelta.y : ev.angleDelta.y / 120 * root.step * 2;
                list.contentY = Math.max(0, Math.min(list.contentHeight - list.height, list.contentY - d));
            }
        }

        delegate: Item {
            id: tab
            required property var model
            required property int index
            readonly property string title: root.value(model, root.titleRole) ?? ""
            readonly property string iconName: root.value(model, root.iconRole) ?? ""
            readonly property string tip: root.value(model, root.tipRole) ?? ""
            readonly property bool current: index === root.currentIndex
            readonly property bool dragged: index === root.dragFrom
            readonly property bool hot: hover.hovered && root.dragFrom < 0

            width: ListView.view.width
            height: root.rowHeight
            z: dragged ? 2 : 0
            Accessible.role: Accessible.PageTab
            Accessible.name: title
            Accessible.selected: current

            // dragged row follows the pointer; rows between its old and new slot shift by one step to make room
            transform: Translate {
                y: tab.dragged ? drag.activeTranslation.y
                 : root.dragFrom < 0 ? 0
                 : tab.index > root.dragFrom && tab.index <= root.dragTo ? -root.step
                 : tab.index < root.dragFrom && tab.index >= root.dragTo ? root.step : 0
                Behavior on y {
                    enabled: !tab.dragged && root.dragFrom >= 0
                    NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusSm
                color: tab.current ? Theme.brandSoft : (tab.dragged ? Theme.card : (press.pressed || tab.hot) ? Theme.hover : "transparent")
                border.width: tab.dragged ? 1 : 0
                border.color: Theme.borderStrong
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
                Rectangle {
                    width: 3
                    height: tab.current ? parent.height * 0.5 : 0
                    radius: 2
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.brand
                    Behavior on height { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
                }
                FocusRing { shown: tab.current && root.activeFocus && root.kbd; radius: Theme.radiusSm + 3 }
            }
            Icon {
                id: icon
                visible: tab.iconName !== ""
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                name: tab.iconName
                size: 16
                color: tab.current ? Theme.brand : (tab.hot ? Theme.foreground : Theme.mutedForeground)
            }
            Text {
                id: label
                anchors.left: icon.visible ? icon.right : parent.left
                anchors.leftMargin: icon.visible ? 8 : 10
                anchors.right: closeButton.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                text: tab.title
                color: tab.current ? Theme.brand : (tab.hot ? Theme.foreground : Theme.sidebarForeground)
                font.pixelSize: Theme.fontBody
                font.weight: tab.current ? Font.Medium : Font.Normal
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }
            // the × keeps its slot when hidden, so the title never reflows on hover
            IconButton {
                id: closeButton
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: root.closable ? size : 0
                size: 22
                iconSize: 13
                iconName: "x"
                focusPolicy: Qt.NoFocus
                visible: root.closable
                enabled: tab.hot
                opacity: tab.hot ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                Accessible.name: "关闭 " + tab.title
                onClicked: root.close(tab.index)
            }

            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                id: press
                acceptedButtons: Qt.LeftButton
                onPressedChanged: if (pressed) { root.kbd = false; root.forceActiveFocus(); }
                onTapped: root.select(tab.index)
            }
            TapHandler {
                acceptedButtons: Qt.MiddleButton
                onTapped: root.close(tab.index)
            }
            Tooltip {
                text: tab.tip !== "" ? tab.tip : tab.title
                shown: tab.hot && !closeButton.hovered && (label.truncated || tab.tip !== "")
            }
            DragHandler {
                id: drag
                target: null
                // once dragging, an enclosing Flickable (a scrolling Page) may not steal the pointer
                grabPermissions: PointerHandler.CanTakeOverFromAnything
                enabled: root.reorderable && list.count > 1
                xAxis.enabled: false
                onActiveChanged: {
                    if (active) {
                        root.kbd = false;
                        root.dragTo = tab.index;
                        root.dragFrom = tab.index;
                        return;
                    }
                    const from = root.dragFrom, to = root.dragTo;
                    root.dragFrom = -1; // rows land at once: the model move below lays them out for real
                    root.dragTo = -1;
                    root.move(from, to);
                }
                onActiveTranslationChanged: if (active)
                    root.dragTo = Math.max(0, Math.min(list.count - 1, tab.index + Math.round(activeTranslation.y / root.step)))
            }
        }

        footer: Item {
            width: ListView.view.width
            height: root.showNew ? root.rowHeight + list.spacing : 0
            visible: root.showNew
            B.AbstractButton {
                id: add
                y: list.spacing
                width: parent.width
                height: root.rowHeight
                hoverEnabled: true
                focusPolicy: Qt.StrongFocus
                text: root.newText
                Accessible.name: text
                onClicked: root.newRequested()
                background: Rectangle {
                    radius: Theme.radiusSm
                    color: add.pressed ? Theme.pressed : add.hovered ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    FocusRing { shown: add.visualFocus; radius: Theme.radiusSm + 3 }
                }
                contentItem: Row {
                    leftPadding: 10
                    spacing: 8
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "plus"; size: 16; color: add.hovered ? Theme.foreground : Theme.mutedForeground }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: add.text
                        color: add.hovered ? Theme.foreground : Theme.mutedForeground
                        font.pixelSize: Theme.fontBody
                    }
                }
            }
        }
    }
}
