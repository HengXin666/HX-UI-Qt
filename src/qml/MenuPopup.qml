// MenuPopup: a black context menu fed by a model, drawn inside its parent item rather than as a popup window, so
// it also works on surfaces that cannot open popups (a layer-shell island). Submenus open in place with a back row.
//   MenuPopup {
//       id: menu
//       model: [ { id: 1, label: "打开", icon: "external-link" }, { separator: true },
//                { id: 2, label: "静音", toggle: "checkmark", checked: true },
//                { id: 3, label: "更多", children: [ { id: 4, label: "关于" } ] } ]
//       onTriggered: entry => console.log(entry.id)
//   }
//   TapHandler { acceptedButtons: Qt.RightButton; onTapped: e => menu.openAt(e.position.x, e.position.y) }
// Entry keys: id, label (a "_" before a letter is a mnemonic and is dropped), icon (Lucide) or iconSource (url),
// enabled (default true), separator, toggle ("checkmark" | "radio"), checked, shortcut, children (a submenu).
// Signals: triggered(entry), submenuOpened(entry) (load or refresh its children, e.g. dbusmenu AboutToShow),
// closed(). Keys: Up / Down, Return, Left or Escape (back, then close), Right (open submenu).
// Under Theme.liquidFx it springs out of the point it opened at (scale 0.5 -> 1 on Theme.springBouncy).
// A submenu unfolds level by level: the menu's height springs to the new level (AnimatedContainer) while the rows
// slide in from the side they came from.
// Black and white in both themes, like IslandShape (`fill` #000000, a 10 % white hairline `edge`, white text); the hover tint is 12 % white.
import QtQuick

Item {
    id: root
    property var model: []
    property color fill: "#000000"
    property color edge: Qt.rgba(1, 1, 1, 0.1) // hairline, so a menu over a black island keeps its outline
    property int minWidth: 200
    property int maxWidth: 320
    readonly property bool opened: visible
    property var stack: []        // submenus opened, deepest last
    property int current: -1
    property var entries: []      // the level shown: the model or the deepest submenu's children
    signal triggered(var entry)
    signal submenuOpened(var entry)
    signal closed()

    visible: false
    width: Math.min(maxWidth, Math.max(minWidth, column.implicitWidth))
    height: box.implicitHeight + 12
    transformOrigin: Item.TopLeft

    // the model was replaced (a submenu's children arrived): follow the open submenus into it by id
    onModelChanged: {
        let list = model || []
        const next = []
        for (const e of stack) {
            const found = list.find(c => c.id === e.id && c.children)
            if (!found)
                break
            next.push(found)
            list = found.children
        }
        stack = next
        sync()
    }
    property int depth: 0
    onStackChanged: {
        sync()
        if (visible && stack.length !== depth)
            box.slide(stack.length - depth)
        depth = stack.length
    }
    function sync() { entries = stack.length ? (stack[stack.length - 1].children || []) : (model || []) }
    function clean(label) { return (label || "").replace(/_([^_])/g, "$1").replace(/__/g, "_") }
    function selectable(e) { return !!e && !e.separator && e.enabled !== false }

    function openAt(px, py) {
        stack = []
        current = -1
        const area = parent ? parent : root
        x = Math.max(4, Math.min(px, area.width - width - 4))
        y = Math.max(4, Math.min(py, area.height - height - 4))
        visible = true
        forceActiveFocus()
        if (!Theme.reducedMotion) {
            opacity = 0
            scale = Theme.liquidFx ? 0.5 : 0.96
            ;(Theme.liquidFx ? springOpen : openAnim).restart()
        }
    }
    function close() {
        if (!visible)
            return
        visible = false
        stack = []
        closed()
    }
    function activate(i) {
        const e = entries[i]
        if (!selectable(e))
            return
        if (e.children && e.children.length !== undefined) {
            stack = stack.concat([e])
            current = -1
            submenuOpened(e)
            return
        }
        triggered(e)
        close()
    }
    function back() {
        if (stack.length)
            stack = stack.slice(0, stack.length - 1)
        else
            close()
    }
    function move(d) {
        const n = entries.length
        for (let k = 1; k <= n; ++k) {
            const i = (current + d * k + n * 2) % n
            if (selectable(entries[i])) {
                current = i
                return
            }
        }
    }

    ParallelAnimation {
        id: openAnim
        OpacityAnimator { target: root; to: 1; duration: Theme.durFast }
        ScaleAnimator { target: root; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }

    // liquid material: the menu springs out of the point it opened at and settles with a wobble (Theme.springBouncy)
    ParallelAnimation {
        id: springOpen
        OpacityAnimator { target: root; to: 1; duration: Theme.durFast }
        SpringAnimation { target: root; property: "scale"; to: 1; spring: Theme.springBouncy.spring; damping: Theme.springBouncy.damping; epsilon: 0.002 }
    }

    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onReturnPressed: activate(current)
    Keys.onEnterPressed: activate(current)
    Keys.onRightPressed: if (current >= 0 && entries[current].children) activate(current)
    Keys.onLeftPressed: back()
    Keys.onEscapePressed: back()

    Repeater { // soft shadow, as IslandShape
        model: 8
        Rectangle {
            required property int index
            readonly property real spread: 2 + index * 2.5
            x: -spread; y: -spread + 4 + index
            width: root.width + 2 * spread; height: root.height + 2 * spread
            radius: 16 + spread
            color: Qt.rgba(0, 0, 0, 0.04)
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: root.fill
        border.width: Theme.hairline
        border.color: root.edge
    }

    AnimatedContainer {
        id: box
        x: 6
        y: 6
        width: root.width - 12
        animateWidth: false
        Column {
            id: column
            width: box.width
            MenuPopupRow {
                visible: root.stack.length > 0
                width: column.width
                label: root.stack.length ? root.clean(root.stack[root.stack.length - 1].label) : ""
                icon: "chevron-left"
                header: true
                onClicked: root.back()
            }
            Repeater {
                model: root.entries
                MenuPopupRow {
                    required property var modelData
                    required property int index
                    width: column.width
                    separator: !!modelData.separator
                    label: root.clean(modelData.label)
                    icon: modelData.icon || ""
                    iconSource: modelData.iconSource || ""
                    enabled: modelData.enabled !== false
                    toggle: modelData.toggle || ""
                    checked: !!modelData.checked
                    shortcut: modelData.shortcut || ""
                    submenu: !!modelData.children && modelData.children.length !== undefined
                    highlighted: root.current === index
                    onHoveredChanged: if (hovered) root.current = index
                    onClicked: root.activate(index)
                }
            }
        }
    }
}
