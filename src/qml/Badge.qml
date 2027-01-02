// Badge: small quiet label for a status, count or type: a soft fill, no border, a small radius.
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
        : Theme.textSecondary
    readonly property color ink: solid ? (tone === "brand" ? Theme.brandForeground : tone === "neutral" ? Theme.background : Theme.onSolid)
                                       : (tone === "neutral" ? Theme.textSecondary : toneColor)

    implicitHeight: 18
    implicitWidth: Math.max(implicitHeight, row.implicitWidth + 10)
    // quiet skin (HX-UI quiet.css:14-16, 78-83): a capsule; a neutral tinted badge is a 4 % ink wash with a hairline
    readonly property bool quietNeutral: Theme.controlPill && !solid && tone === "neutral"
    radius: Theme.controlPill ? height / 2 : Math.min(height / 2, Math.max(3, Theme.radiusSm - 2))
    color: solid ? toneColor : quietNeutral ? Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.04)
        : (tone === "neutral" ? Theme.muted : Qt.rgba(toneColor.r, toneColor.g, toneColor.b, Theme.dark ? 0.14 : 0.1))
    border.width: quietNeutral ? Theme.hairline : 0
    border.color: Theme.border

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
