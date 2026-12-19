// SidebarSection: small caption that starts a group in a Sidebar ("曲库", "分组").
//   SidebarSection { text: "代理组" }   Optional trailing items: SidebarSection { text: "分组"; Text { ... } }
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string text
    default property alias trailing: extra.data
    Layout.fillWidth: true
    Layout.topMargin: Theme.space3
    Layout.bottomMargin: 2
    Layout.leftMargin: 10
    Layout.rightMargin: 10
    Text {
        Layout.fillWidth: true
        text: root.text
        color: Theme.textFaint
        font.pixelSize: Theme.fontCaption
        font.letterSpacing: 0.4
    }
    Row { id: extra; spacing: 6 }
}
