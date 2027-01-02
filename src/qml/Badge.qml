// Badge: small quiet label for a status, count or type: a soft fill, no border, a small radius.
//   tone (HX-UI words, docs/api-parity.md): muted | brand | info | success | warning | destructive
//        old words warn once and still work until 0.32: neutral -> muted, danger -> destructive
//   solid: filled instead of tinted
//   dot: a leading status dot;  iconName: a leading Lucide icon
//   Badge { text: "UDP"; tone: "info" }   Badge { text: "3"; tone: "destructive"; solid: true }
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string text
    property string tone: "muted"
    property bool solid: false
    property bool dot: false
    property string iconName: ""

    // the tone in effect, old words mapped
    readonly property string resolvedTone: tone === "neutral" ? "muted" : tone === "danger" ? "destructive" : tone
    readonly property bool quiet: resolvedTone === "muted"
    readonly property color toneColor: resolvedTone === "brand" ? Theme.brand
        : resolvedTone === "success" ? Theme.success
        : resolvedTone === "warning" ? Theme.warning
        : resolvedTone === "destructive" ? Theme.destructive
        : resolvedTone === "info" ? Theme.info
        : Theme.textSecondary
    readonly property color ink: solid ? (resolvedTone === "brand" ? Theme.brandForeground
                                          : quiet ? Theme.background : Theme.onSolid)
                                       : (quiet ? Theme.textSecondary : toneColor)
    QtObject {
        id: legacy
        property bool warned: false
        function check() {
            if (warned || root.resolvedTone === root.tone)
                return;
            warned = true;
            console.warn(`Badge: tone "${root.tone}" is deprecated since 0.31, use tone: "${root.resolvedTone}"`);
        }
    }
    onToneChanged: legacy.check()
    Component.onCompleted: legacy.check()

    implicitHeight: 18
    implicitWidth: Math.max(implicitHeight, row.implicitWidth + 10)
    // quiet skin (HX-UI quiet.css:14-16, 78-83): a capsule; a neutral tinted badge is a 4 % ink wash with a hairline
    readonly property bool quietNeutral: Theme.controlPill && !solid && quiet
    radius: Theme.controlPill ? height / 2 : Math.min(height / 2, Math.max(3, Theme.radiusSm - 2))
    color: solid ? toneColor : quietNeutral ? Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.04)
        : (quiet ? Theme.muted : Qt.rgba(toneColor.r, toneColor.g, toneColor.b, Theme.dark ? 0.14 : 0.1))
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
