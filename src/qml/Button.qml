// Button: text button with optional leading icon. Variant words follow HX-UI's button and HX-UI-KT HxButton (names
// only: the look is HX-UI-Qt's own); docs/api-parity.md has the mapping.
//   variant: default (ink fill, surface text: the one main action) | secondary (quiet neutral fill, no border; the
//            default) | ghost (no fill until hover) | outline (hairline only) | destructive (solid danger: only for
//            the confirm of a delete) | soft (accent tint) | destructive-secondary (danger text on a quiet fill)
//   size: "sm" | "default" | "lg" (Theme.controlHeightSm / controlHeight / controlHeightLg, density driven); "md" is
//         the same as "default"
//   loading swaps the icon for a spinner (gate clicks yourself)
//   Button { variant: "default"; iconName: "download"; text: "下载并安装"; onClicked: ... }
// Deprecated (0.31, removed in 0.32, warns once): `kind` (primary -> default, danger -> destructive-secondary, the
// other words unchanged). resolvedVariant is the word in effect.
// Keyboard: Tab focus, Space / Enter activate, focus ring on visual focus. Pressing scales it to 0.97.
// level (0-1, default -1 = off): the button swells and glows with it (Reactive: spring-smoothed scale, a glow in
// Theme.brand and, on GPU, a bulge of its face), e.g. a record button on a microphone or HxAudioAnalyzer level:
//   Button { variant: "default"; text: "录音"; level: analyzer.rms * 1.6 }
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: root
    property string variant: "secondary"
    property string kind: "" // deprecated alias of variant (0.31), removed in 0.32
    property string size: "default"
    property string iconName: ""
    property string tip: ""
    property real level: -1
    property bool loading: false

    // the variant in effect: `kind` (old words mapped) wins while it is set, so old code keeps its look
    readonly property string resolvedVariant: kind === "" ? variant : kind === "primary" ? "default"
                                              : kind === "danger" ? "destructive-secondary" : kind
    QtObject {
        id: legacy
        property bool warned: false
        function check() {
            if (warned || root.kind === "")
                return;
            warned = true;
            console.warn(`Button: kind "${root.kind}" is deprecated since 0.31, `
                         + `use variant: "${root.resolvedVariant}"`);
        }
    }
    onKindChanged: legacy.check()
    Component.onCompleted: legacy.check()
    readonly property int h: size === "sm" ? Theme.controlHeightSm : size === "lg" ? Theme.controlHeightLg : Theme.controlHeight
    readonly property bool solid: resolvedVariant === "default" || resolvedVariant === "destructive"
    readonly property color ink: resolvedVariant === "default" ? Theme.primaryForeground
        : resolvedVariant === "destructive" ? Theme.onSolid
        : resolvedVariant === "destructive-secondary" ? Theme.destructive
        : resolvedVariant === "soft" ? Theme.link
        : resolvedVariant === "ghost" && !hovered ? Theme.textSecondary
        : Theme.textPrimary
    // material skins (Theme.skin quiet / multica, HX-UI quiet.css:13-42, multica.css:39-55): quiet makes capsules
    // with a 2-3 % vertical sheen (flipped while pressed) and edged secondary / outline; multica edges outline with
    // the surface line on the card fill and hovers outline / ghost with a flat grey. Other skins: unchanged.
    readonly property color skinHover: Theme.skinValue("hover", "transparent")
    readonly property bool flatHover: skinHover.a > 0 && (resolvedVariant === "outline" || resolvedVariant === "ghost")
    readonly property color sheen: resolvedVariant === "default" ? Theme.skinValue("sheen", "transparent")
        : resolvedVariant === "secondary" || resolvedVariant === "outline" ? Theme.skinValue("tint", "transparent") : "transparent"
    readonly property real corner: Theme.controlPill ? height / 2 : Theme.radiusMd
    readonly property color fill: flatHover ? (hovered ? skinHover : resolvedVariant === "outline" ? Theme.card : "transparent")
        : resolvedVariant === "default" ? Theme.primary
        : resolvedVariant === "destructive" ? Theme.destructive
        : resolvedVariant === "soft" ? Theme.accentSoft
        : resolvedVariant === "secondary" ? Theme.muted
        : resolvedVariant === "destructive-secondary" ? (hovered ? Theme.destructiveSoft : Theme.muted)
        : "transparent"

    implicitHeight: h
    implicitWidth: text.length ? row.implicitWidth + (size === "sm" ? 20 : size === "lg" ? 28 : 24) : h
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    font.pixelSize: size === "sm" ? Theme.fontSmall : Theme.fontBody
    font.weight: Font.Medium
    Accessible.name: text.length ? text : tip
    scale: (pressed ? 0.97 : 1) * (reactor.item ? reactor.item.scaleFactor : 1)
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
        radius: root.corner
        color: root.fill
        border.width: root.resolvedVariant === "outline" || (Theme.controlPill && root.resolvedVariant === "secondary") ? 1 : 0
        border.color: root.flatHover ? Theme.skinValue("cardEdge", Theme.border) : root.hovered ? Theme.borderStrong : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Rectangle { // quiet sheen: the top colour fading down; pressed, it comes from the bottom
            anchors.fill: parent
            radius: parent.radius
            visible: root.sheen.a > 0
            gradient: Gradient {
                GradientStop { position: root.pressed ? 1 : 0; color: root.sheen }
                GradientStop { position: root.pressed ? 0 : 1; color: Qt.rgba(root.sheen.r, root.sheen.g, root.sheen.b, 0) }
            }
        }
        // hover / press veil: ink over neutral variants, a light veil over the solid fills
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            readonly property color veil: root.solid ? Theme.primaryForeground : Theme.textPrimary
            color: Qt.rgba(veil.r, veil.g, veil.b, root.pressed ? (root.solid ? 0.16 : 0.08) : root.hovered ? (root.solid ? 0.10 : 0.05) : 0)
            visible: (root.resolvedVariant !== "destructive-secondary" && root.resolvedVariant !== "soft" && !root.flatHover) || root.pressed
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Ripple {
            anchors.fill: parent
            radius: parent.radius
            control: root
            color: root.solid ? Theme.primaryForeground : root.resolvedVariant === "destructive-secondary" ? Theme.destructive : root.ink
            strength: root.solid ? 0.18 : 0.16
        }
        Loader { // audio-reactive swell and glow, only while a level is bound
            id: reactor
            anchors.fill: parent
            z: -1
            active: root.level >= 0
            sourceComponent: Reactive { target: root; applyScale: false; level: Math.max(0, root.level); radius: root.corner }
        }
        FocusRing { shown: root.visualFocus; radius: root.corner + 3 }
    }

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Spinner { visible: root.loading; size: root.size === "sm" ? 12 : 14; color: root.ink; running: visible }
            Icon {
                visible: root.iconName !== "" && !root.loading
                name: root.iconName
                size: root.size === "sm" ? 14 : 15
                color: root.ink
                alignText: btnLabel
            }
            Text {
                id: btnLabel
                visible: root.text.length > 0
                text: root.text
                font: root.font
                color: root.ink
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }
        }
    }
    Tooltip { text: root.tip; shown: root.hovered && root.tip.length > 0 }
    HoverHandler { cursorShape: Theme.clickCursor } // the pointing hand when Theme.pointerCursors is on
}
