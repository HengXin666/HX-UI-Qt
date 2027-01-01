// StatusLine: a status headline: tinted icon chip and a label in the tone's colour (a card's "已开启",
// "运行中", "不可用"). tone: neutral | success | warning | danger | brand | info.
// Fills its row; a long label elides with the full text in a tooltip.
//   StatusLine { iconName: "shield"; text: on ? "已开启" : "已关闭"; tone: on ? "success" : "neutral" }
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string text
    property string iconName: "circle-dot"
    property string tone: "neutral"
    readonly property color toneColor: tone === "success" ? Theme.success : tone === "warning" ? Theme.warning
        : tone === "danger" ? Theme.destructive : tone === "brand" ? Theme.brand : tone === "info" ? Theme.info
        : Theme.mutedForeground
    spacing: Theme.space2
    Layout.fillWidth: true

    Icon { name: root.iconName; size: 16; color: root.toneColor; Layout.alignment: Qt.AlignVCenter }
    Text {
        id: label
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: root.text
        color: Theme.textPrimary
        font.pixelSize: Theme.fontLarge
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        HoverHandler { id: labelHover; enabled: label.truncated }
        Tooltip { text: root.text; shown: labelHover.hovered && label.truncated }
    }
}
