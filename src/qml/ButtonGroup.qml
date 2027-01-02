// ButtonGroup: a row of connected buttons (media controls, view modes) in the Material 3 "expressive" manner: the
// pressed button widens and squares its corners while its neighbours give up the room (total width constant), on
// Theme springs. Under Theme.mergeFx the buttons are one liquid shape (MergeGroup): a bridge grows between the pressed
// button and its neighbours as they squeeze, and breaks as they part; Theme.prismFx rims the current one with a
// chromatic edge. Under solid / frosted: separate flat quiet buttons, the same widths.
//   ButtonGroup { model: ["skip-back", { icon: "play", tip: "播放" }, "skip-forward"]; onClicked: i => ... }
//   ButtonGroup { model: [{ text: "日" }, { text: "周" }, { text: "月" }]; currentIndex: 1 }
// model items: an icon name, or { icon, text, tip }. currentIndex (-1: none) lights one button. clicked(index).
// Keyboard: Tab focus, Left / Right move the focused button, Space / Enter click it.
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    property var model: []
    property int currentIndex: -1
    property string size: "md" // sm | md | lg
    property real grow: 1.3    // width factor of the pressed button
    property int gap: 4
    signal clicked(int index)

    readonly property int h: size === "sm" ? Theme.controlHeightSm : size === "lg" ? Theme.controlHeightLg : Theme.controlHeight
    readonly property int pressedIndex: _pressed
    property int _pressed: -1
    property int _focus: 0
    readonly property real _baseSum: { let t = 0; for (let i = 0; i < repeater.count; ++i) { const it = repeater.itemAt(i); if (it) t += it.base; } return t; }
    implicitHeight: h
    implicitWidth: row.implicitWidth
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.5

    Keys.onLeftPressed: _focus = Math.max(0, _focus - 1)
    Keys.onRightPressed: _focus = Math.min(repeater.count - 1, _focus + 1)
    Keys.onSpacePressed: root.clicked(_focus)
    Keys.onReturnPressed: root.clicked(_focus)

    // the liquid body: every button's shape in one smooth union (bridges between buttons that come close)
    MergeGroup {
        objectName: "groupMerge"
        anchors.fill: parent
        visible: Theme.mergeFx
        smoothness: root.gap * 2.6
        fill: Theme.muted
        rimWidth: 0
        shapes: {
            const out = [];
            for (let i = 0; i < repeater.count; ++i) {
                const it = repeater.itemAt(i);
                if (it)
                    out.push({ x: row.x + it.x, y: 0, w: it.width, h: root.h, r: it.rad });
            }
            return out;
        }
    }
    Row {
        id: row
        spacing: root.gap
        height: root.h
        Repeater {
            id: repeater
            model: root.model
            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool isObj: typeof modelData !== "string"
                readonly property string iconName: isObj ? (modelData.icon || "") : modelData
                readonly property string label: isObj ? (modelData.text || "") : ""
                readonly property bool current: index === root.currentIndex
                readonly property bool down: index === root._pressed
                readonly property real base: Math.max(root.h * 1.3, content.implicitWidth + 24)
                // the pressed one takes `grow`, the others share what is left, so the row keeps its width
                readonly property real factor: root._pressed < 0 ? 1 : down ? root.grow
                    : Math.max(0.4, (root._baseSum - repeater.itemAt(root._pressed).base * root.grow) / Math.max(1, root._baseSum - repeater.itemAt(root._pressed).base))
                readonly property real rad: radS.value
                SpringValue { id: widthS; target: cell.base * cell.factor; preset: Theme.springSnappy }
                SpringValue { id: radS; target: cell.down ? root.h * 0.26 : root.h / 2; preset: Theme.springSnappy }
                width: widthS.value
                height: root.h
                Rectangle { // flat body (also the lit current one on top of the liquid body)
                    anchors.fill: parent
                    radius: cell.rad
                    visible: !Theme.mergeFx || cell.current
                    color: cell.current ? Theme.primary : area.containsMouse ? Theme.hover : Theme.muted
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }
                Ripple { id: rip; anchors.fill: parent; radius: cell.rad; color: cell.current ? Theme.primaryForeground : Theme.textPrimary }
                PrismEdge { anchors.fill: parent; radius: cell.rad; visible: cell.current && Theme.prismFx; phase: cell.x / 30 }
                FocusRing { shown: root.activeFocus && root._focus === cell.index; radius: cell.rad + 3 }
                RowLayout {
                    id: content
                    anchors.centerIn: parent
                    spacing: 6
                    Icon { visible: cell.iconName !== ""; name: cell.iconName; size: root.size === "sm" ? 14 : 16; color: txt.color }
                    Text {
                        id: txt
                        visible: cell.label !== ""
                        text: cell.label
                        font.pixelSize: root.size === "sm" ? Theme.fontSmall : Theme.fontBody
                        font.weight: Font.Medium
                        color: cell.current ? Theme.primaryForeground : Theme.textPrimary
                    }
                }
                Tooltip { text: cell.isObj ? (cell.modelData.tip || "") : ""; shown: area.containsMouse && text.length > 0 }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Theme.clickCursor
                    onPressed: m => { root._pressed = cell.index; rip.press(m.x, m.y); }
                    onReleased: { root._pressed = -1; rip.release(); }
                    onCanceled: { root._pressed = -1; rip.release(); }
                    onClicked: { root._focus = cell.index; root.clicked(cell.index); }
                }
            }
        }
    }
}
