// SegmentedControl: pick one of a few options (quiet: borderless soft track); a lighter thumb slides to the current one (Theme easing).
//   SegmentedControl { model: ["规则", "全局", "直连"]; currentIndex: 0; onActivated: i => mode = i }
// model items may be strings or { text, icon } objects. Keyboard: Left / Right move the selection.
// Theme.material "liquid" turns the track into a LiquidGlass capsule (LiquidSurface); frosted / solid keep it flat.
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    property var model: []
    property int currentIndex: 0
    property string size: "md" // sm | md
    signal activated(int index)

    readonly property int h: size === "sm" ? Theme.controlHeightSm : Theme.controlHeight
    implicitHeight: h
    implicitWidth: row.implicitWidth + 6
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.5

    function select(i) {
        if (i < 0 || i >= repeater.count || i === currentIndex)
            return;
        currentIndex = i;
        activated(i);
    }
    Keys.onLeftPressed: select(currentIndex - 1)
    Keys.onRightPressed: select(currentIndex + 1)

    LiquidSurface {
        id: track
        anchors.fill: parent
        radius: Theme.radiusMd
        color: Theme.hover // a barely-there track
        FocusRing { shown: root.activeFocus; radius: (track.liquid ? track.liquidRadius : Theme.radiusMd) + 3 }
    }
    Rectangle {
        id: thumb
        readonly property Item cur: repeater.count > root.currentIndex ? repeater.itemAt(root.currentIndex) : null
        x: cur ? row.x + cur.x : 3
        y: 3
        width: cur ? cur.width : 0
        height: root.h - 6
        radius: track.liquid ? height / 2 : Math.max(2, Theme.radiusMd - 3)
        color: Theme.pressed // Codex: the selected block is one quiet tonal step, no border, no shadow
        // a short spring: the block overshoots a hair and settles (HX-UI-KT Motion.snappy; springs only on indicators)
        Behavior on x { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeSpring } }
        Behavior on width { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeSpring } }
    }
    Row {
        id: row
        x: 3
        y: 3
        height: root.h - 6
        Repeater {
            id: repeater
            model: root.model
            delegate: Item {
                id: seg
                required property var modelData
                required property int index
                readonly property string label: typeof modelData === "string" ? modelData : (modelData.text || "")
                readonly property string iconName: typeof modelData === "string" ? "" : (modelData.icon || "")
                readonly property bool current: index === root.currentIndex
                width: content.implicitWidth + (root.size === "sm" ? 18 : 24)
                height: row.height
                Ripple { id: rip; anchors.fill: parent; radius: thumb.radius }
                RowLayout {
                    id: content
                    anchors.centerIn: parent
                    spacing: 6
                    Icon { visible: seg.iconName !== ""; name: seg.iconName; size: 14; color: label.color; alignText: label }
                    Text {
                        id: label
                        text: seg.label
                        visible: text.length > 0
                        font.pixelSize: root.size === "sm" ? Theme.fontSmall : Theme.fontBody
                        font.weight: seg.current ? Font.Medium : Font.Normal
                        color: seg.current || area.containsMouse ? Theme.textPrimary : Theme.textSecondary
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Theme.clickCursor
                    onClicked: { root.forceActiveFocus(); root.select(seg.index); }
                    onPressed: m => rip.press(m.x, m.y)
                    onReleased: rip.release()
                    onCanceled: rip.release()
                }
            }
        }
    }
}
