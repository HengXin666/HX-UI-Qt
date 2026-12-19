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

    Rectangle {
        implicitWidth: 28
        implicitHeight: 28
        radius: Theme.radiusSm
        color: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, Theme.dark ? 0.16 : 0.12)
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Icon { anchors.centerIn: parent; name: root.iconName; size: 15; color: root.toneColor }
    }
    Text {
        id: label
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: root.text
        color: root.tone === "neutral" ? Theme.foreground : root.toneColor
        font.pixelSize: Theme.fontLarge
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        HoverHandler { id: labelHover; enabled: label.truncated }
        Tooltip { text: root.text; shown: labelHover.hovered && label.truncated }
    }
}
