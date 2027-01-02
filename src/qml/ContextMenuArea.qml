// ContextMenuArea: opens a Menu at the pointer on a right click, and under its target on the Menu key or
// Shift+F10 while the target has focus (the menu then starts on its first item; Up / Down / Return / Esc as usual).
// It takes only the right button, so clicks, drags and the cursor of what it covers stay as they were.
//   Item { id: row
//       ContextMenuArea { anchors.fill: parent; menu: rowMenu; onOpening: (x, y) => list.currentIndex = index } }
//   Menu { id: rowMenu; MenuItem { text: "复制"; iconName: "copy"; shortcut: "Ctrl+C" } MenuItem { text: "删除"; danger: true } }
// opening(x, y) fires first, in this item's coordinates, so the owner selects the row before the menu shows.
// For a text input give `textTarget` and no menu: a built-in 剪切 / 复制 / 粘贴 / 删除 / 全选 menu acts on it.
//   TextField { ContextMenuArea { anchors.fill: parent; textTarget: parent } }
// keyTarget (default: the parent) is the item whose focus enables the keyboard shortcuts.
import QtQuick

Item {
    id: root
    property var menu: null
    property Item textTarget: null
    property Item keyTarget: parent
    readonly property var effectiveMenu: menu ? menu : textTarget ? textMenu.createObject(root) : null
    signal opening(real x, real y)

    function openAt(px, py, fromKey) {
        const m = effectiveMenu;
        if (!m || !enabled)
            return;
        opening(px, py);
        if (m.popup) {
            m.popup(root, px, py);
            if (fromKey && m.count > 0)
                m.currentIndex = 0;
        } else if (m.openAt) { // a MenuPopup drawn in place
            const p = root.mapToItem(m.parent, px, py);
            m.openAt(p.x, p.y);
        }
    }

    TapHandler {
        id: tap
        acceptedButtons: Qt.RightButton
        gesturePolicy: TapHandler.WithinBounds
        // on release (a press would land the release on the first item); a long hold opens it too
        onTapped: eventPoint => root.openAt(eventPoint.position.x, eventPoint.position.y, false)
        onLongPressed: root.openAt(point.position.x, point.position.y, false)
    }
    Shortcut {
        sequences: ["Menu", "Shift+F10"]
        enabled: root.enabled && root.keyTarget !== null && root.keyTarget.activeFocus && root.effectiveMenu !== null
        onActivated: root.openAt(Math.min(24, root.width / 2), Math.min(root.height, Theme.controlHeight), true)
    }

    // Qt 6.9+ gives TextField / TextArea a default context menu (QContextMenuEvent, on press); it would open beside
    // ours. An item over the input that connects ContextMenu.requested accepts the event before the input sees it.
    // ContextMenu does not exist under Qt 6.8, where the snippet fails to compile and nothing is needed.
    Component.onCompleted: {
        if (!textTarget)
            return;
        try {
            Qt.createQmlObject("import QtQuick; import QtQuick.Controls; Item { anchors.fill: parent; ContextMenu.onRequested: {} }",
                               root, "ContextMenuArea.qt69");
        } catch (e) {}
    }

    Component {
        id: textMenu
        Menu {
            readonly property Item t: root.textTarget
            readonly property bool editable: t && !t.readOnly
            readonly property bool hasSel: t && t.selectedText.length > 0
            MenuItem { text: "剪切"; iconName: "scissors"; shortcut: "Ctrl+X"; enabled: editable && hasSel; onTriggered: t.cut() }
            MenuItem { text: "复制"; iconName: "copy"; shortcut: "Ctrl+C"; enabled: hasSel; onTriggered: t.copy() }
            MenuItem { text: "粘贴"; iconName: "clipboard"; shortcut: "Ctrl+V"; enabled: editable && t.canPaste; onTriggered: t.paste() }
            MenuItem { text: "删除"; iconName: "x"; enabled: editable && hasSel; onTriggered: t.remove(t.selectionStart, t.selectionEnd) }
            MenuSeparator {}
            MenuItem { text: "全选"; iconName: "text-cursor-input"; shortcut: "Ctrl+A"; enabled: t && t.length > 0; onTriggered: { t.forceActiveFocus(); t.selectAll(); } }
        }
    }
}
