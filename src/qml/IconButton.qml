// IconButton: square icon-only button (toolbars, title bar, row actions).
//   variant (HX-UI names, docs/api-parity.md): ghost (default; hover fill) | default (ink circle, e.g. play)
//            | destructive-ghost (danger fill on hover, e.g. close)
//   kind: deprecated alias (0.31, removed in 0.32, warns once): filled -> default, danger -> destructive-ghost
//   active: a selected fill for toggles that are on;  busy: a spinner replaces the icon (gate clicks yourself)
//   IconButton { iconName: "trash"; tip: "清理"; onClicked: ... }
// Keyboard: Tab focus, Space activates, focus ring on visual focus. Pressing scales it to 0.94.
// level (0-1, default -1 = off): the button swells and glows with it (Reactive: spring-smoothed scale, a glow in
// Theme.brand and, on GPU, a bulge of its face), e.g. a record button on a microphone or HxAudioAnalyzer level:
//   IconButton { variant: "default"; iconName: "audio-lines"; level: analyzer.rms * 1.6 }
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property string iconName
    property int size: Theme.controlHeight
    property int iconSize: 16
    property string variant: "ghost"
    property string kind: "" // deprecated alias of variant (0.31), removed in 0.32
    property bool active: false
    property bool round: false
    property string tip: ""
    property real level: -1
    property bool busy: false
    readonly property string resolvedVariant: kind === "" ? variant : kind === "filled" ? "default"
                                  : kind === "danger" ? "destructive-ghost" : kind
    readonly property bool filled: resolvedVariant === "default"
    QtObject {
        id: legacy
        property bool warned: false
        function check() {
            if (warned || root.kind === "")
                return;
            warned = true;
            console.warn(`IconButton: kind "${root.kind}" is deprecated since 0.31, `
                         + `use variant: "${root.resolvedVariant}"`);
        }
    }
    onKindChanged: legacy.check()
    Component.onCompleted: legacy.check()

    implicitWidth: size
    implicitHeight: size
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.name: tip
    scale: (pressed ? 0.94 : 1) * (reactor.item ? reactor.item.scaleFactor : 1)
    // press spring (HX-UI-KT hxPress): in quickly, out on a spring that settles with a hair of overshoot
    Behavior on scale {
        enabled: root.level < 0 // a bound level moves the scale every frame on its own spring
        NumberAnimation {
            duration: root.pressed ? Theme.durFast * 0.67 : Theme.durBase
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.pressed ? Theme.easeOutCubic : Theme.easeSpring
        }
    }

    background: Rectangle {
        radius: root.round || root.filled ? width / 2 : Theme.radiusMd
        color: root.filled ? Theme.primary
             : root.resolvedVariant === "destructive-ghost" && root.hovered ? Theme.destructive
             : root.pressed ? Theme.pressed
             : root.hovered ? Theme.hover
             : root.active ? Theme.selected : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Rectangle { // light veil over the ink fill on hover / press
            visible: root.filled
            anchors.fill: parent
            radius: parent.radius
            color: Qt.rgba(Theme.primaryForeground.r, Theme.primaryForeground.g, Theme.primaryForeground.b,
                           root.pressed ? 0.18 : root.hovered ? 0.1 : 0)
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Ripple { anchors.fill: parent; radius: parent.radius; control: root; strength: root.filled ? 0.18 : 0.16
                 color: root.filled ? Theme.primaryForeground : Theme.textPrimary }
        Loader { // audio-reactive swell and glow, only while a level is bound
            id: reactor
            anchors.fill: parent
            z: -1
            active: root.level >= 0
            sourceComponent: Reactive { target: root; applyScale: false; level: Math.max(0, root.level); radius: root.round || root.filled ? width / 2 : Theme.radiusMd }
        }
        FocusRing { shown: root.visualFocus; radius: parent.radius + 3 }
    }
    contentItem: Item {
        Spinner {
            anchors.centerIn: parent
            visible: root.busy
            running: visible
            size: root.iconSize - 2
            color: root.filled ? Theme.primaryForeground : Theme.textSecondary
        }
        Icon {
            anchors.centerIn: parent
            visible: !root.busy
            name: root.iconName
            size: root.iconSize
            color: root.filled ? Theme.primaryForeground
                 : root.resolvedVariant === "destructive-ghost" && root.hovered ? Theme.onSolid
                 : root.active || root.hovered ? Theme.textPrimary : Theme.textSecondary
        }
    }
    Tooltip { text: root.tip; shown: root.hovered && root.tip.length > 0 }
    HoverHandler { cursorShape: Theme.clickCursor } // the pointing hand when Theme.pointerCursors is on
}
