// OptionSelect: a select fed by an array of options: a trigger showing the chosen label (or a placeholder) that
// opens a list under it (above when there is no room below). Values keep their type: "" is a real option distinct
// from none (null), and 1 and "1" are different values. Options sharing a `group` are listed together under its
// name, in the order the groups first appear (option-select-model.ts:35-49).
// Port of HX-UI 2.33.0 src/components/ui/option-select.tsx:23-118 and option-select-model.ts (OptionSelect, "业务特化"),
// drawn as its select.tsx (SelectTrigger / SelectContent / SelectItem / SelectLabel / SelectSeparator).
//   OptionSelect {
//       placeholderText: "选择文件夹"; iconName: "folder"
//       options: [ { value: "", label: "全部" }, { value: 1, label: "收件箱", group: "系统" },
//                  { value: 2, label: "草稿", group: "系统", disabled: true }, { value: 7, label: "工作", group: "标签" } ]
//       value: filter.folder                      // null = nothing chosen
//       onActivated: v => filter.folder = v       // the value, its own type
//   }
// Option keys: value (string or number), label (text; the value when left out), disabled, textValue (what
// type-ahead matches when it differs from the label), group. A pick sets `value` and emits activated(value).
// size: sm | md | lg (Theme.controlHeightSm / controlHeight / controlHeightLg; HX-UI sm / default / lg).
// Keys: Space, Enter, Up or Down open it; in the list Up / Down (skipping disabled options), Home / End, Enter or
// Space pick, Esc closes; typing jumps to the option that starts with the letters typed (on the closed trigger it
// picks it, as Radix Select). openPopup() / closePopup(); `opened` follows the list.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: root
    property var options: []
    property var value: null
    property string placeholderText: ""
    property string size: "md" // sm | md | lg
    property string iconName: ""
    property int maxPopupHeight: 320
    property int gap: 4 // translate-y-1 between the trigger and the list
    readonly property bool opened: popup.opened
    readonly property int currentIndex: indexOf(value)
    readonly property var currentOption: currentIndex >= 0 ? options[currentIndex] : null
    readonly property var rows: flatten(groupOptions(options)) // what the list shows, groups spelled out
    property int highlighted: -1 // row of `rows` under the keyboard or the pointer
    readonly property ListView listView: list
    signal activated(var value)

    // options -> [{ group, options: [{ option, index }] }] in the order groups first appear; no group = one nameless group
    function groupOptions(opts) {
        const out = [], at = new Map();
        (opts || []).forEach((o, i) => {
            let g = at.get(o.group);
            if (!g) {
                g = { group: o.group, options: [] };
                at.set(o.group, g);
                out.push(g);
            }
            g.options.push({ option: o, index: i });
        });
        return out;
    }
    function flatten(groups) {
        const out = [];
        groups.forEach((g, i) => {
            if (g.group !== undefined) {
                if (i > 0)
                    out.push({ kind: "separator" });
                out.push({ kind: "label", text: String(g.group) });
            }
            for (const e of g.options)
                out.push({ kind: "option", option: e.option, index: e.index });
        });
        return out;
    }
    function indexOf(v) {
        if (v === null || v === undefined)
            return -1;
        return (options || []).findIndex(o => o.value === v);
    }
    function labelOf(o) { return o ? String(o.label ?? o.value) : ""; }
    // a row's height: an option (py-1.5), a group name, the separator (my-1 h-px)
    function rowHeight(r) { return !r ? 0 : r.kind === "option" ? Theme.controlHeightSm : r.kind === "label" ? 28 : 2 * Theme.space1 + 1; }
    readonly property real rowsHeight: rows.reduce((sum, r) => sum + rowHeight(r), 0)
    function selectable(r) { return !!r && r.kind === "option" && !r.option.disabled; }
    function rowOf(optionIndex) { return rows.findIndex(r => r.kind === "option" && r.index === optionIndex); }

    // Picks option `i` of `options` (not a disabled one): sets value, closes, emits activated.
    function pick(i) {
        const o = (options || [])[i];
        if (!o || o.disabled)
            return;
        closePopup();
        value = o.value;
        activated(o.value);
    }
    function openPopup() {
        if (!enabled || popup.opened || rows.length === 0)
            return;
        const at = rowOf(currentIndex);
        highlighted = selectable(rows[at]) ? at : rows.findIndex(selectable);
        popup.place();
        popup.open();
    }
    function closePopup() {
        if (popup.opened)
            popup.close();
    }
    function move(step) {
        for (let i = highlighted + step; i >= 0 && i < rows.length; i += step)
            if (selectable(rows[i])) {
                highlighted = i;
                list.positionViewAtIndex(i, ListView.Contain);
                return;
            }
    }
    function moveTo(first) {
        let i = first ? rows.findIndex(selectable) : rows.length - 1;
        while (!first && i >= 0 && !selectable(rows[i]))
            --i;
        highlighted = i;
        list.positionViewAtIndex(Math.max(0, highlighted), ListView.Contain);
    }
    // type-ahead: the letters typed within a second, matched from the row after the current one (a repeated single
    // letter walks through the options that start with it)
    property string _typed: ""
    Timer { id: typedReset; interval: 1000; onTriggered: root._typed = "" }
    function typeAhead(ch) {
        _typed = (_typed + ch).toLowerCase();
        typedReset.restart();
        const same = _typed.split("").every(c => c === _typed[0]);
        const needle = same ? _typed[0] : _typed;
        const from = popup.opened ? highlighted : rowOf(currentIndex);
        const n = rows.length;
        for (let k = needle.length > 1 && !same ? 0 : 1; k <= n; ++k) {
            const r = rows[(Math.max(from, 0) + k) % n];
            if (selectable(r) && String(r.option.textValue ?? labelOf(r.option)).toLowerCase().startsWith(needle))
                return rows.indexOf(r);
        }
        return -1;
    }
    function _typeKey(event) {
        if (event.text.length !== 1 || event.text < " " || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier)))
            return false;
        if (event.text === " " && _typed === "")
            return false;
        const r = typeAhead(event.text);
        if (r >= 0) {
            if (popup.opened) {
                highlighted = r;
                list.positionViewAtIndex(r, ListView.Contain);
            } else {
                pick(rows[r].index);
            }
        }
        return true;
    }

    readonly property int h: size === "sm" ? Theme.controlHeightSm : size === "lg" ? Theme.controlHeightLg : Theme.controlHeight
    implicitHeight: h
    implicitWidth: 200
    leftPadding: size === "lg" ? 14 : Theme.space3 // px-3, lg px-3.5
    rightPadding: leftPadding
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.5
    font.pixelSize: Theme.fontBody // text-sm
    Accessible.role: Accessible.ComboBox
    Accessible.name: text !== "" ? text : placeholderText
    Accessible.description: labelOf(currentOption)
    property double _closedAt: 0 // a press on the trigger closes the open list first; its click must not reopen it
    onClicked: popup.opened ? closePopup() : Date.now() - _closedAt > 250 ? openPopup() : undefined
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up || event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || (event.key === Qt.Key_Space && _typed === "")) {
            openPopup();
            event.accepted = true;
        } else {
            event.accepted = _typeKey(event);
        }
    }

    background: Rectangle {
        radius: Theme.radiusMd
        color: root.hovered && !popup.opened ? Theme.hover : "transparent" // dark:hover:bg-input/50
        border.width: 1
        border.color: root.visualFocus || popup.opened ? Theme.focusRing : Theme.input
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
        Ripple { anchors.fill: parent; radius: parent.radius; control: root }
        FocusRing { shown: root.visualFocus; radius: Theme.radiusMd + 3 }
    }
    contentItem: RowLayout {
        spacing: Theme.space2 // gap-2
        Icon {
            visible: root.iconName !== ""
            name: root.iconName
            size: 15
            color: Theme.textSecondary
            alignText: valueText
        }
        Text {
            id: valueText
            objectName: "optionSelectValue"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.currentOption ? root.labelOf(root.currentOption) : root.placeholderText
            color: root.currentOption ? Theme.textPrimary : Theme.textSecondary // data-[placeholder]:text-muted-foreground
            font: root.font
            elide: Text.ElideRight
            maximumLineCount: 1
        }
        Icon {
            name: "chevron-down"
            size: 16 // size-4
            color: Theme.textPrimary
            opacity: 0.5
            rotation: popup.opened ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
        }
    }
    HoverHandler { cursorShape: Theme.clickCursor }

    B.Popup {
        id: popup
        objectName: "optionSelectPopup"
        property bool upward: false
        parent: B.Overlay.overlay
        padding: Theme.space1 // p-1
        width: Math.max(root.width, 128) // min-w-[8rem], the trigger's width
        height: Math.min(root.maxPopupHeight, root.rowsHeight + 2 * padding, room)
        property real room: root.maxPopupHeight
        modal: false
        focus: true
        closePolicy: B.Popup.CloseOnEscape | B.Popup.CloseOnPressOutside
        transformOrigin: upward ? Item.Bottom : Item.Top
        // below the trigger when the list fits, else on the roomier side; kept inside the overlay
        function place() {
            if (!parent)
                return;
            const p = root.mapToItem(parent, 0, 0), m = 8;
            const want = Math.min(root.maxPopupHeight, root.rowsHeight + 2 * padding);
            const below = parent.height - (p.y + root.height + root.gap) - m, above = p.y - root.gap - m;
            upward = below < want && above > below;
            room = Math.max(root.h * 2, upward ? above : below);
            const hh = Math.min(want, room);
            x = Math.round(Math.max(m, Math.min(p.x, parent.width - width - m)));
            y = Math.round(upward ? p.y - root.gap - hh : p.y + root.height + root.gap);
        }
        background: PopupSurface { radius: Theme.radiusMd; elevation: 1 } // rounded-md border bg-popover shadow-md
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.95; to: 1; duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.durFast } }
        onAboutToShow: root._typed = ""
        onAboutToHide: root._typed = ""
        onOpened: {
            list.forceActiveFocus();
            list.positionViewAtIndex(Math.max(0, root.highlighted), ListView.Contain);
        }
        onClosed: {
            root._closedAt = Date.now();
            if (root.enabled && root.visible)
                root.forceActiveFocus();
        }

        contentItem: ListView {
            id: list
            objectName: "optionSelectList"
            clip: true
            model: root.rows
            boundsBehavior: Flickable.StopAtBounds
            HxSmoothScroll.duration: Theme.durBase
            B.ScrollBar.vertical: ScrollBar {}
            delegate: OptionSelectRow { select: root }
            Accessible.role: Accessible.List
            Keys.onUpPressed: root.move(-1)
            Keys.onDownPressed: root.move(1)
            Keys.onReturnPressed: if (root.selectable(root.rows[root.highlighted])) root.pick(root.rows[root.highlighted].index)
            Keys.onEnterPressed: if (root.selectable(root.rows[root.highlighted])) root.pick(root.rows[root.highlighted].index)
            Keys.onEscapePressed: root.closePopup()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                    root.moveTo(event.key === Qt.Key_Home);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Space && root._typed === "") {
                    if (root.selectable(root.rows[root.highlighted]))
                        root.pick(root.rows[root.highlighted].index);
                    event.accepted = true;
                } else {
                    event.accepted = root._typeKey(event);
                }
            }
        }
    }
}
