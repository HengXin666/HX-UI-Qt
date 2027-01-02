// ThemePresetCard: a theme preset as a tiny window drawn in the preset's own primitives, its name under it.
//   ThemePresetCard { name: "Graphite"; primitives: Theme.engine.presetPrimitives("Graphite", "dark"); selected: true }
// Selected: a ring in the current accent. Keyboard: Tab focus, Space / Enter apply (clicked).
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: tile
    property string name
    property var primitives: ({})
    property bool selected: false
    readonly property color surface: primitives.surface || Theme.background
    readonly property color ink: primitives.ink || Theme.textPrimary
    readonly property color accent: primitives.accent || Theme.focusRing

    implicitWidth: 132
    implicitHeight: 64 + Theme.space2 + 18
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: name

    contentItem: Item {
        Rectangle {
            id: shot
            width: parent.width
            height: 64
            radius: Theme.radiusMd
            color: tile.surface
            border.width: Theme.hairline
            border.color: Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.12)
            scale: tile.pressed ? 0.97 : 1
            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            // sidebar strip, two text lines, an accent dot
            Rectangle {
                x: 1; y: 1; width: 36; height: parent.height - 2
                radius: parent.radius - 1
                color: Qt.tint(tile.surface, Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.05))
                Rectangle { anchors.right: parent.right; width: parent.radius; height: parent.height; color: parent.color }
                Column {
                    x: 7; y: 10; spacing: 5
                    Repeater { model: 3; delegate: Rectangle { width: 20; height: 3; radius: 1.5; color: Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, index === 0 ? 0.5 : 0.22) } }
                }
            }
            Column {
                x: 46; y: 12; spacing: 6
                Rectangle { width: 58; height: 5; radius: 2.5; color: Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.85) }
                Rectangle { width: 70; height: 4; radius: 2; color: Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.35) }
                Rectangle { width: 46; height: 4; radius: 2; color: Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.35) }
            }
            Rectangle { x: parent.width - 26; y: parent.height - 18; width: 16; height: 8; radius: 4; color: tile.accent }
            // press ink over the preview, clipped to its rounded shape
            Ripple { anchors.fill: parent; radius: parent.radius; control: tile; color: tile.ink }
        }
        Rectangle {
            anchors.fill: shot
            anchors.margins: -3
            radius: shot.radius + 3
            color: "transparent"
            border.width: 2
            border.color: tile.visualFocus ? Theme.focusRing : Theme.brand
            opacity: tile.selected || tile.visualFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }
        Text {
            anchors.top: shot.bottom
            anchors.topMargin: Theme.space2
            width: parent.width
            text: tile.name
            color: tile.selected || tile.hovered ? Theme.textPrimary : Theme.textSecondary
            font.pixelSize: Theme.fontSmall
            font.weight: tile.selected ? Font.Medium : Font.Normal
            elide: Text.ElideRight
        }
    }
}
