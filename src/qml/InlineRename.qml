// InlineRename: the in-place name editor DetailList and ThumbnailGrid lay over a row (internal).
//   InlineRename { id: editor; onCommitted: text => ...; onCanceled: ... }   editor.begin("夜景.png", true)
// begin(name, selectBase) shows it with the name, selecting the part before the last dot (the whole name when
// selectBase is false, e.g. a folder). Enter or focus leaving commits, Esc cancels; hadFocus tells a key from a
// click away. Arrows and paging keys stay inside the field so the view behind does not move.
import QtQuick

Rectangle {
    id: root
    property alias text: input.text
    property int horizontalAlignment: TextInput.AlignLeft
    property bool open: false
    property bool hadFocus: false // the editor had the keyboard when it closed (Enter / Esc rather than a click away)
    signal committed(string text)
    signal canceled()

    function begin(name, selectBase) {
        input.text = name;
        open = true;
        visible = true;
        input.forceActiveFocus(Qt.OtherFocusReason);
        const dot = name.lastIndexOf(".");
        input.select(0, selectBase && dot > 0 ? dot : name.length);
    }
    function finish(commit) {
        if (!open)
            return;
        open = false;
        hadFocus = input.activeFocus;
        input.focus = false; // else the hidden field stays its view's focused child and keeps the keys
        visible = false;
        if (commit)
            committed(input.text);
        else
            canceled();
    }

    visible: false
    z: 10
    onWidthChanged: if (open) input.ensureVisible(0) // opened before its view was laid out: show the name from its start
    radius: Theme.radiusSm
    color: Theme.dark ? Theme.muted : Theme.card
    border.width: 1
    border.color: Theme.brand
    Rectangle { // focus halo, as TextField
        anchors.fill: parent
        anchors.margins: -3
        radius: parent.radius + 3
        color: "transparent"
        border.width: 3
        border.color: Theme.brandSoft
    }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: root.horizontalAlignment
        clip: true
        color: Theme.foreground
        selectionColor: Theme.brandSoft
        selectedTextColor: Theme.foreground
        selectByMouse: true
        font.pixelSize: Theme.fontBody
        onActiveFocusChanged: if (!activeFocus) root.finish(true)
        Keys.onReturnPressed: root.finish(true)
        Keys.onEnterPressed: root.finish(true)
        Keys.onEscapePressed: root.finish(false)
        Keys.onTabPressed: root.finish(true)
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Up: case Qt.Key_Down: case Qt.Key_PageUp: case Qt.Key_PageDown: case Qt.Key_F2: case Qt.Key_Menu:
                event.accepted = true;
            }
        }
    }
}
