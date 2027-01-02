// TabBar: a row of tabs with a sliding ink underline (Theme easing), for switching views inside a card or page (editor
// files, detail sections). Lighter than SegmentedControl, and fits many tabs.
//   TabBar { model: ["Merge", { text: "Script", icon: "code", dot: true }]; currentIndex: 0; onActivated: i => ... }
// model items: strings or { text, icon, dot, count }; `dot` marks unsaved / attention, `count` a number.
// Clicking sets currentIndex and emits activated(index). Keyboard: Left / Right.
// A hairline runs under the whole bar (line: false hides it). Flat under every material (Codex: no track).
// lens: true (opt-in) with Theme.lensFx swaps the underline for a glass lens that springs to the current tab and
// magnifies its label (GlassLens on Theme.springBouncy): the "lens tabs" of a liquid-glass app.
//   TabBar { lens: true; model: ["概览", "日志", "设置"] }
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    property var model: []
    property int currentIndex: 0
    property bool line: true
    property bool lens: false
    readonly property bool lensOn: lens && Theme.lensFx
    signal activated(int index)

    implicitHeight: Theme.controlHeight + 4
    implicitWidth: row.implicitWidth
    activeFocusOnTab: true

    function select(i) {
        if (i < 0 || i >= repeater.count || i === currentIndex)
            return;
        currentIndex = i;
        activated(i);
    }
    Keys.onLeftPressed: select(currentIndex - 1)
    Keys.onRightPressed: select(currentIndex + 1)

    Rectangle { visible: root.line; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.divider }
    Row {
        id: row
        height: parent.height
        spacing: Theme.space1
        Repeater {
            id: repeater
            model: root.model
            delegate: Item {
                id: tab
                required property var modelData
                required property int index
                readonly property bool isObj: typeof modelData !== "string"
                readonly property bool current: index === root.currentIndex
                width: content.implicitWidth + 20
                height: row.height
                Rectangle {
                    anchors.fill: parent
                    anchors.bottomMargin: 4
                    radius: Theme.radiusSm
                    color: area.containsMouse && !tab.current ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    Ripple { id: rip; anchors.fill: parent; radius: parent.radius }
                }
                RowLayout {
                    id: content
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -2
                    spacing: 6
                    Icon { visible: tab.isObj && !!tab.modelData.icon; name: tab.isObj ? (tab.modelData.icon || "") : ""; size: 14; color: label.color; alignText: label }
                    Text {
                        id: label
                        text: tab.isObj ? (tab.modelData.text || "") : tab.modelData
                        font.pixelSize: Theme.fontBody
                        font.weight: tab.current ? Font.Medium : Font.Normal
                        color: tab.current || area.containsMouse ? Theme.textPrimary : Theme.textSecondary
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    }
                    Text {
                        visible: tab.isObj && tab.modelData.count !== undefined
                        text: tab.isObj && tab.modelData.count !== undefined ? tab.modelData.count : ""
                        color: Theme.textFaint
                        font.pixelSize: Theme.fontCaption
                        font.features: { "tnum": 1 }
                    }
                    Rectangle {
                        visible: tab.isObj && !!tab.modelData.dot
                        implicitWidth: 6; implicitHeight: 6; radius: 3
                        color: Theme.warning
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Theme.clickCursor
                    onClicked: { root.forceActiveFocus(); root.select(tab.index); }
                    onPressed: m => rip.press(m.x, m.y)
                    onReleased: rip.release()
                    onCanceled: rip.release()
                }
            }
        }
    }
    Rectangle {
        id: bar
        readonly property Item cur: repeater.count > root.currentIndex ? repeater.itemAt(root.currentIndex) : null
        x: cur ? cur.x + 8 : 0
        width: cur ? cur.width - 16 : 0
        height: 2
        radius: 1
        visible: !root.lensOn
        anchors.bottom: parent.bottom
        color: Theme.textPrimary
        Behavior on x { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        Behavior on width { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
    }
    SpringValue { id: lensX; target: bar.cur ? bar.cur.x : 0; preset: Theme.springBouncy }
    SpringValue { id: lensW; target: bar.cur ? bar.cur.width : 0; preset: Theme.springBouncy; onRunningChanged: if (!running) root._sliding = false }
    // the lens springs only for a change of tab; a relayout moves it at once
    property bool _sliding: false
    onCurrentIndexChanged: { _sliding = true; Qt.callLater(() => { if (!lensX.running) _sliding = false; }); }
    Connections {
        target: bar
        function onCurChanged() { root._snapLens(); }
        function onXChanged() { root._snapLens(); }
        function onWidthChanged() { root._snapLens(); }
    }
    function _snapLens() {
        if (!_sliding && bar.cur) {
            lensX.snap(bar.cur.x);
            lensW.snap(bar.cur.width);
        }
    }
    GlassLens {
        objectName: "tabLens"
        z: -1 // under the labels: the selected label is drawn by itself at full contrast over the glass
        visible: root.lensOn && bar.cur !== null
        source: null // a glass bead (tint + lit rim) on the tab's own hover rect; nothing re-drawn over the text
        x: lensX.value
        y: 0
        width: lensW.value
        height: bar.cur ? bar.cur.height - 4 : 0 // = the tab's hover / press rect (bottomMargin 4)
        radius: Theme.radiusSm
        // squash: the lens flattens a little while it travels fast, and rounds again as it lands
        scale: 1 + Math.min(0.08, Math.abs(lensX.velocity) / 9000)
        magnification: 1.15
        moving: root._sliding
        tint: Theme.elevated
    }
    FocusRing { shown: root.activeFocus; radius: Theme.radiusSm }
}
