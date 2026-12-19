// Badge: small pill for a status, count or type.
//   tone: neutral | brand | success | warning | danger | info;  solid: filled instead of tinted
//   dot: a leading status dot;  iconName: a leading Lucide icon
//   Badge { text: "UDP"; tone: "info" }   Badge { text: "3"; tone: "danger"; solid: true }
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string text
    property string tone: "neutral"
    property bool solid: false
    property bool dot: false
    property string iconName: ""

    readonly property color toneColor: tone === "brand" ? Theme.brand
        : tone === "success" ? Theme.success
        : tone === "warning" ? Theme.warning
        : tone === "danger" ? Theme.destructive
        : tone === "info" ? Theme.info
        : Theme.mutedForeground
    readonly property color ink: solid ? (tone === "brand" ? Theme.brandForeground : tone === "neutral" ? Theme.background : Theme.onSolid)
                                       : (tone === "neutral" ? Theme.mutedForeground : toneColor)

    implicitHeight: 20
    implicitWidth: Math.max(implicitHeight, row.implicitWidth + 14)
    radius: height / 2
    color: solid ? toneColor : (tone === "neutral" ? Theme.muted : Qt.rgba(toneColor.r, toneColor.g, toneColor.b, 0.14))
    border.width: solid ? 0 : 1
    border.color: tone === "neutral" ? Theme.border : Qt.rgba(toneColor.r, toneColor.g, toneColor.b, 0.28)

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4
        Rectangle { visible: root.dot; implicitWidth: 6; implicitHeight: 6; radius: 3; color: root.solid ? root.ink : root.toneColor }
        Icon { visible: root.iconName !== ""; name: root.iconName; size: 12; color: root.ink }
        Text {
            text: root.text
            visible: text.length > 0
            color: root.ink
            font.pixelSize: Theme.fontCaption
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }
}
