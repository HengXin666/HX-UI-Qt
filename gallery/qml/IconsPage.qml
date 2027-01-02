// 图标: every bundled Lucide icon (Icon component, tinted by Theme). The wall is built in Staged blocks of 48, so
// switching here shows the first screen at once and the rest fills in a block every other frame.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property string filter: ""
    readonly property var shown: Icons.names.filter(n => n.indexOf(page.filter) >= 0)
    readonly property int block: 48
    title: "图标"
    subtitle: Icons.names.length + " 个 Lucide 图标。"
    actions: [ SearchField { width: 220; size: "sm"; placeholderText: "搜索图标"; onTextChanged: page.filter = text } ]

    Card {
        spacing: 4
        Repeater {
            model: Math.ceil(page.shown.length / page.block)
            delegate: Staged {
                id: chunk
                required property int index
                stage: index
                GridLayout {
                    id: grid
                    columns: Math.max(1, Math.floor(width / 112))
                    columnSpacing: 4
                    rowSpacing: 4
                    Repeater {
                        model: page.shown.slice(chunk.index * page.block, (chunk.index + 1) * page.block)
                        delegate: Rectangle {
                            id: cell
                            required property string modelData
                            Layout.fillWidth: true
                            // equal columns in every block, the short last block included
                            Layout.preferredWidth: 1
                            Layout.maximumWidth: (grid.width - (grid.columns - 1) * grid.columnSpacing) / grid.columns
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
    }
}
