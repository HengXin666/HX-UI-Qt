// SearchField: TextField with a search icon, a clear button and Esc to clear.
//   SearchField { placeholderText: "搜索节点"; onTextChanged: filter = text }
// focusField() focuses and selects it (bind a Ctrl+F Shortcut to it).
import QtQuick

TextField {
    id: root
    iconName: "search"
    placeholderText: qsTr("搜索")
    function focusField() { forceActiveFocus(); selectAll(); }
    Keys.onEscapePressed: event => {
        if (text.length) { clear(); event.accepted = true; } else { event.accepted = false; }
    }
    IconButton {
        visible: root.text.length > 0
        iconName: "x"
        size: 22
        iconSize: 13
        tip: qsTr("清除")
        focusPolicy: Qt.NoFocus
        onClicked: { root.clear(); root.forceActiveFocus(); }
    }
}
