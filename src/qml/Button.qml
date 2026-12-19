// Button: text button with optional leading icon.
//   kind: primary (brand fill) | secondary (neutral fill + border) | ghost (no fill) | soft (brand tint)
//         | danger (destructive fill) | outline (border only)
//   size: "sm" 28 px | "md" 32 px | "lg" 36 px;  loading swaps the icon for a spinner (gate clicks yourself)
//   Button { kind: "primary"; iconName: "download"; text: "下载并安装"; onClicked: ... }
// Keyboard: Tab focus, Space / Enter activate, focus ring on visual focus.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: root
    property string kind: "secondary"
    property string size: "md"
    property string iconName: ""
    property string tip: ""
    property bool loading: false

    readonly property int h: size === "sm" ? 28 : size === "lg" ? 36 : 32
    readonly property bool solid: kind === "primary" || kind === "danger"
    readonly property color ink: kind === "primary" ? Theme.brandForeground
        : kind === "danger" ? Theme.onSolid
        : kind === "soft" ? Theme.brand
        : kind === "ghost" && !hovered ? Theme.mutedForeground
        : Theme.foreground
    readonly property color fill: kind === "primary" ? (hovered ? Theme.brandHover : Theme.brand)
        : kind === "danger" ? (hovered ? Qt.darker(Theme.destructive, 1.08) : Theme.destructive)
        : kind === "soft" ? (hovered ? Qt.rgba(Theme.brand.r, Theme.brand.g, Theme.brand.b, 0.24) : Theme.brandSoft)
        : kind === "secondary" ? Theme.secondary
        : "transparent"

    implicitHeight: h
    implicitWidth: text.length ? row.implicitWidth + (size === "sm" ? 20 : size === "lg" ? 32 : 26) : h
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.45
    font.pixelSize: size === "sm" ? Theme.fontSmall : Theme.fontBody
    font.weight: Font.Medium
    Accessible.name: text.length ? text : tip

    background: Rectangle {
        radius: Theme.radiusMd
        color: root.fill
        border.width: root.kind === "secondary" || root.kind === "outline" ? 1 : 0
        border.color: root.hovered ? Theme.borderStrong : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        // neutral press darkening for every kind
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.kind === "ghost" || root.kind === "outline" || root.kind === "secondary"
                   ? (root.pressed ? Theme.pressed : root.hovered ? Theme.hover : "transparent")
                   : (root.pressed ? Qt.rgba(0, 0, 0, 0.12) : "transparent")
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        FocusRing { shown: root.visualFocus; radius: Theme.radiusMd + 3 }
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
                size: root.size === "sm" ? 14 : 16
                color: root.ink
            }
            Text {
                visible: root.text.length > 0
                text: root.text
                font: root.font
                color: root.ink
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }
        }
    }
    Tooltip { text: root.tip; shown: root.hovered && root.tip.length > 0 }
}
