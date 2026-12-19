// StatusLine: a status headline: tinted icon chip and a label in the tone's colour (a card's "已开启",
// "运行中", "不可用"). tone: neutral | success | warning | danger | brand | info.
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

    Rectangle {
        implicitWidth: 28
        implicitHeight: 28
        radius: Theme.radiusSm
        color: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, Theme.dark ? 0.16 : 0.12)
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Icon { anchors.centerIn: parent; name: root.iconName; size: 15; color: root.toneColor }
    }
    Text {
        Layout.fillWidth: true
        text: root.text
        color: root.tone === "neutral" ? Theme.foreground : root.toneColor
        font.pixelSize: Theme.fontLarge
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
}
