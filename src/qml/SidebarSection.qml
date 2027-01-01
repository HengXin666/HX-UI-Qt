// SidebarSection: the caption that starts a group in a Sidebar: 13 px muted ink with an optional faint count after
// it, like "进行中 1" (no caps, no divider).
//   SidebarSection { text: "代理组" }
//   SidebarSection { text: "进行中"; count: 1 }
//   Optional trailing items on the right: SidebarSection { text: "分组"; IconButton { iconName: "plus"; size: 22 } }
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string text
    property int count: -1
    default property alias trailing: extra.data
    Layout.fillWidth: true
    Layout.topMargin: Theme.space5
    Layout.bottomMargin: Theme.space1
    Layout.leftMargin: Theme.space3
    Layout.rightMargin: Theme.space3
    spacing: Theme.space1 + 2
    Accessible.role: Accessible.Heading
    Accessible.name: count >= 0 ? text + " " + count : text
    Text {
        text: root.text
        color: Theme.glassLabelSecondary
        font.pixelSize: Theme.fontSmall
        font.weight: Font.Medium
        elide: Text.ElideRight
        Layout.fillWidth: true
        Layout.maximumWidth: implicitWidth // shrinks (elides) when the row is narrow, never grows
    }
    Text {
        id: countText
        visible: root.count >= 0
        text: root.count
        color: Theme.glassLabelFaint
        font.pixelSize: Theme.fontCaption
        font.features: { "tnum": 1 }
    }
    Item { Layout.fillWidth: true }
    Row { id: extra; spacing: 6 }
}
