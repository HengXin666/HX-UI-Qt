// SegmentedControl: pick one of a few options (quiet: borderless soft track); a lighter thumb slides to the current one (Theme easing).
//   SegmentedControl { model: ["规则", "全局", "直连"]; currentIndex: 0; onActivated: i => mode = i }
// model items may be strings or { text, icon } objects. Keyboard: Left / Right move the selection; past the first or
// last option the key goes on to the parent (a Toolbar moves the focus to its neighbour).
// Theme.material "liquid" turns the track into a LiquidGlass capsule (LiquidSurface); frosted / solid keep it flat.
// Effects (on under the liquid material, each switchable in Theme): Theme.mergeFx turns the thumb into a liquid
// drop (MergeGroup of a fast lead and a slower trailing capsule on Theme springs, which stretch and fuse as it
// slides); Theme.lensFx puts a GlassLens on the lead that magnifies the label under it; Theme.prismFx rims the lens
// with a chromatic liquid-metal edge (PrismEdge) whose colours turn as it moves. Off: the flat sliding block.
// style "plain" is Codex's mode switch (Local / Worktree / Cloud): no track and no block, the hovered option gets a
// pill, the chosen one is told by its brighter label alone. Theme.segmentStyle is the chrome's pick for such switches:
//   SegmentedControl { style: Theme.segmentStyle; model: ["本地", "工作树", "云端"] }   // plain under Codex's chrome
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    property var model: []
    property int currentIndex: 0
    property string size: "md" // sm | md
    property string style: "track" // track | plain (Codex: no track, hover pill, brighter chosen label)
    readonly property bool plain: style === "plain"
    signal activated(int index)

    readonly property int h: size === "sm" ? Theme.controlHeightSm : Theme.controlHeight
    implicitHeight: h
    implicitWidth: row.implicitWidth + (plain ? 0 : 6)
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.5

    function select(i) {
        if (i < 0 || i >= repeater.count || i === currentIndex)
            return false;
        currentIndex = i;
        activated(i);
        return true;
    }
    Keys.onLeftPressed: event => event.accepted = currentIndex > 0 && select(currentIndex - 1)
    Keys.onRightPressed: event => event.accepted = currentIndex < repeater.count - 1 && select(currentIndex + 1)

    // material skins (HX-UI quiet.css:102-150, multica.css:60-64): quiet sinks a capsule well with a capsule
    // thumb in the skin's thumb colour and shadow; multica lifts the chosen segment in the canvas colour
    readonly property color well: Theme.skinValue("well", "transparent")
    readonly property real corner: Theme.controlPill ? h / 2 : Theme.radiusMd
    LiquidSurface {
        id: track
        anchors.fill: parent
        visible: !root.plain
        radius: root.corner
        color: root.well.a > 0 ? root.well : Theme.hover // a barely-there track
        Rectangle { // quiet: the well's 6 % ink edge
            anchors.fill: parent
            visible: root.well.a > 0
            radius: parent.radius
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.06)
        }
    }
    readonly property bool fx: Theme.mergeFx || Theme.lensFx || Theme.prismFx
    SpringValue { id: leadX; target: thumb.tx; preset: Theme.springSnappy }
    SpringValue { id: leadW; target: thumb.tw; preset: Theme.springSnappy }
    SpringValue { id: trailX; target: thumb.tx; preset: Theme.springGentle }
    SpringValue { id: trailW; target: thumb.tw; preset: Theme.springGentle; onRunningChanged: if (!running) root._sliding = false }
    // the springs run only for a change of selection; a relayout (fonts, width) moves the thumb at once
    property bool _sliding: false
    onCurrentIndexChanged: { _sliding = true; Qt.callLater(() => { if (!trailX.running) _sliding = false; }); }
    function _snap() {
        if (_sliding)
            return;
        leadX.snap(thumb.tx); trailX.snap(thumb.tx); leadW.snap(thumb.tw); trailW.snap(thumb.tw);
    }
    MergeGroup {
        objectName: "segmentedMerge"
        anchors.fill: parent
        visible: Theme.mergeFx && !root.plain
        smoothness: thumb.height * 0.6
        fill: Theme.pressed
        rimWidth: 0
        shapes: [ { x: leadX.value, y: 3, w: leadW.value, h: thumb.height, r: thumb.height / 2 },
                  { x: trailX.value, y: 3 + thumb.height * 0.12, w: trailW.value, h: thumb.height * 0.76, r: thumb.height * 0.38 } ]
    }
    FocusRing { shown: root.activeFocus; radius: (root.plain ? root.h / 2 : track.liquid ? track.liquidRadius : root.corner) + 3 }
    Rectangle {
        id: thumb
        readonly property Item cur: repeater.count > root.currentIndex ? repeater.itemAt(root.currentIndex) : null
        readonly property real tx: cur ? row.x + cur.x : 3
        readonly property real tw: cur ? cur.width : 0
        onTxChanged: root._snap()
        onTwChanged: root._snap()
        visible: !root.plain && !root.fx
        x: cur ? row.x + cur.x : 3
        y: 3
        width: cur ? cur.width : 0
        height: root.h - 6
        radius: track.liquid || Theme.controlPill ? height / 2 : Math.max(2, Theme.radiusMd - 3)
        color: Theme.skinValue("thumb", Theme.pressed) // Codex: the selected block is one quiet tonal step, no border, no shadow
        ShadowLayers { anchors.fill: parent; radius: parent.radius; layers: Theme.skinShadow("thumbShadow") }
        // a short spring: the block overshoots a hair and settles (HX-UI-KT Motion.snappy; springs only on indicators)
        Behavior on x { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeSpring } }
        Behavior on width { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeSpring } }
    }
    Row {
        id: row
        z: 1
        x: root.plain ? 0 : 3
        y: root.plain ? 0 : 3
        height: root.plain ? root.h : root.h - 6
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
                Rectangle { // plain: the hover pill
                    anchors.fill: parent
                    visible: root.plain
                    radius: height / 2
                    color: Theme.pressed
                    opacity: area.containsMouse ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                }
                Ripple { id: rip; anchors.fill: parent; radius: root.plain ? height / 2 : thumb.radius }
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
                        color: seg.current ? Theme.textPrimary : area.containsMouse ? (root.plain ? Theme.textSecondary : Theme.textPrimary)
                             : root.plain ? Theme.textFaint : Theme.textSecondary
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
    GlassLens {
        id: segLens
        objectName: "segmentedLens"
        z: 0 // under the labels (Row z 1): the current label is drawn by itself, full contrast, never through glass
        visible: Theme.lensFx && !root.plain
        source: null // a glass bead (tint + lit rim) in the thumb's exact rect, nothing re-drawn over the text
        x: leadX.value; y: 3
        width: leadW.value; height: thumb.height
        radius: thumb.radius
        magnification: 1.12
        moving: root._sliding
        tint: Theme.elevated
    }
    PrismEdge {
        objectName: "segmentedPrism"
        z: 3
        visible: Theme.prismFx && !root.plain
        x: leadX.value; y: 3
        width: leadW.value; height: thumb.height
        phase: leadX.value / 45 + leadX.velocity / 900
    }
}
