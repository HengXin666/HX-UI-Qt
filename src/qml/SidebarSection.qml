// SidebarSection: small, weak caption that starts a group in a Sidebar ("曲库", "分组").
//   SidebarSection { text: "代理组" }   Optional trailing items: SidebarSection { text: "分组"; Text { ... } }
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string text
    default property alias trailing: extra.data
    Layout.fillWidth: true
    Layout.topMargin: Theme.space4
    Layout.bottomMargin: Theme.space1
    Layout.leftMargin: Theme.space2 + 2
    Layout.rightMargin: Theme.space2 + 2
    Text {
        Layout.fillWidth: true
        text: root.text
        color: Theme.textFaint
        font.pixelSize: Theme.fontCaption
        font.weight: Font.Medium
    }
    Row { id: extra; spacing: 6 }
}
