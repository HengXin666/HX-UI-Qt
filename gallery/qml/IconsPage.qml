// 图标: every bundled Lucide icon (Icon component, tinted by Theme).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property string filter: ""
    title: "图标"
    subtitle: Icons.names.length + " 个名字 (Lucide, ISC). Icon { name: \"settings\"; size: 18; color: Theme.mutedForeground }"
    actions: [ SearchField { width: 220; size: "sm"; placeholderText: "搜索图标"; onTextChanged: page.filter = text } ]

    Card {
        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor(width / 112))
            columnSpacing: 4
            rowSpacing: 4
            Repeater {
                model: Icons.names.filter(n => n.indexOf(page.filter) >= 0)
                delegate: Rectangle {
                    id: cell
                    required property string modelData
                    Layout.fillWidth: true
                    implicitHeight: 72
                    radius: Theme.radiusMd
                    color: hover.hovered ? Theme.hover : "transparent"
                    HoverHandler { id: hover }
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        Icon { Layout.alignment: Qt.AlignHCenter; name: cell.modelData; size: 20; color: hover.hovered ? Theme.brand : Theme.foreground }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.maximumWidth: cell.width - 8
                            text: cell.modelData
                            color: Theme.textFaint
                            font.pixelSize: Theme.fontCaption - 1
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
