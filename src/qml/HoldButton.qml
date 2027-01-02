// HoldButton: hold to confirm (unlock, delete, send): while it is held a liquid rises inside the capsule, its
// surface a travelling wave; let go early and it drains back. Full after `holdTime`, it emits confirmed() and stays
// full until released. The label is drawn twice, the copy over the liquid in its contrasting ink. Keyboard: hold
// Space. Reduced motion: the liquid still rises (it is the hold's progress) but with a flat, still surface.
//   HoldButton { text: "按住解锁"; iconName: "lock"; onConfirmed: unlock() }
//   HoldButton { variant: "destructive"; text: "按住删除"; holdTime: 1500 }
// variant (HX-UI names): default (ink liquid) | destructive. kind: deprecated alias (0.31, removed in 0.32, warns once;
// primary -> default, danger -> destructive).
// The wave runs only while the liquid moves or shows (held, filling or draining); idle, nothing animates.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts
import QtQuick.Shapes

B.AbstractButton {
    id: root
    property string iconName: ""
    property string variant: "default" // default | destructive
    property string kind: "" // deprecated alias of variant (0.31), removed in 0.32
    readonly property string resolvedVariant: kind === "" ? variant : kind === "danger" ? "destructive"
                                  : kind === "primary" ? "default" : kind
    property int holdTime: Theme.derived.durSlow * 4
    property real level: 0           // 0-1: how full (read it; set by the hold)
    readonly property bool full: level >= 1
    signal confirmed()

    readonly property color liquid: resolvedVariant === "destructive" ? Theme.destructive : Theme.primary
    readonly property color liquidInk: resolvedVariant === "destructive" ? Theme.onSolid : Theme.primaryForeground
    QtObject {
        id: legacy
        property bool warned: false
        function check() {
            if (warned || root.kind === "")
                return;
            warned = true;
            console.warn(`HoldButton: kind "${root.kind}" is deprecated since 0.31, `
                         + `use variant: "${root.resolvedVariant}"`);
        }
    }
    onKindChanged: legacy.check()
    Component.onCompleted: legacy.check()
    implicitHeight: Theme.controlHeightLg
    implicitWidth: Math.max(160, row.implicitWidth + 40)
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.name: text
    Accessible.description: qsTr("按住确认")

    onPressedChanged: {
        if (pressed) {
            drain.stop();
            rise.duration = Math.max(1, holdTime * (1 - level));
            rise.start();
        } else {
            rise.stop();
            if (level > 0)
                drain.start();
        }
    }
    NumberAnimation { id: rise; target: root; property: "level"; to: 1; onFinished: if (root.pressed && root.level >= 1) root.confirmed() }
    NumberAnimation { id: drain; target: root; property: "level"; to: 0; duration: Math.max(Theme.durSlow, 1); easing.type: Easing.OutCubic }
    // the wave's phase travels only while the liquid is there and moving
    property real phase: 0
    NumberAnimation on phase {
        from: 0; to: Math.PI * 2; duration: Theme.derived.durSlow * 3; loops: Animation.Infinite
        running: !Theme.reducedMotion && root.level > 0 && root.level < 1 && (rise.running || drain.running)
    }

    background: Rectangle {
        radius: height / 2
        color: Theme.muted
        border.width: root.hovered ? Theme.hairline : 0
        border.color: Theme.borderStrong
        Ripple { anchors.fill: parent; radius: parent.radius; control: root }
        FocusRing { shown: root.visualFocus; radius: parent.radius + 3 }
        Item { // the liquid: the capsule below the wavy surface, its sides following the round ends exactly
            id: tank
            anchors.fill: parent
            readonly property real r: height / 2
            readonly property real surface: height * (1 - root.level)
            // where the surface meets the capsule's outline (inside the round end, or on the straight side)
            readonly property real inset: r - Math.sqrt(Math.max(0, r * r - (surface - r) * (surface - r)))
            readonly property real amp: Theme.reducedMotion || root.full ? 0 : Math.min(3, height * 0.08) * Math.sin(Math.PI * root.level)
            Shape {
                objectName: "holdLiquid"
                anchors.fill: parent
                visible: root.level > 0.001
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: root.liquid
                    strokeColor: "transparent"
                    startX: tank.inset; startY: tank.surface
                    PathCubic { x: tank.width - tank.inset; y: tank.surface
                                control1X: tank.width * 0.35; control1Y: tank.surface + tank.amp * Math.sin(root.phase) * 2
                                control2X: tank.width * 0.65; control2Y: tank.surface - tank.amp * Math.sin(root.phase) * 2 }
                    PathArc { x: tank.width - tank.r; y: tank.height; radiusX: tank.r; radiusY: tank.r; direction: PathArc.Clockwise }
                    PathLine { x: tank.r; y: tank.height }
                    PathArc { x: tank.inset; y: tank.surface; radiusX: tank.r; radiusY: tank.r; direction: PathArc.Clockwise }
                }
            }
        }
    }
    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        RowLayout { id: row; anchors.centerIn: parent; spacing: 6
            Icon { visible: root.iconName !== ""; name: root.full ? "check" : root.iconName; size: 15; color: Theme.textPrimary }
            Text { text: root.text; color: Theme.textPrimary; font.pixelSize: Theme.fontBody; font.weight: Font.Medium }
        }
        Item { // the same label in the liquid's ink, shown only below the surface
            y: tank.surface - parent.y
            width: parent.width
            height: Math.max(0, parent.height - y)
            clip: true
            RowLayout { x: row.x; y: row.y - parent.y; spacing: 6
                Icon { visible: root.iconName !== ""; name: root.full ? "check" : root.iconName; size: 15; color: root.liquidInk }
                Text { text: root.text; color: root.liquidInk; font.pixelSize: Theme.fontBody; font.weight: Font.Medium }
            }
        }
    }
    HoverHandler { cursorShape: Theme.clickCursor }
}
