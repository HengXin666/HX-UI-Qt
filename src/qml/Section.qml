// Section: a borderless titled region. Hierarchy comes from the title's weight and the whitespace around it, not
// from a frame: stack Sections in a Page and they read as groups without a single border.
//   Section {
//       title: "外观"; description: "主题和密度"            // description is optional, keep it rare
//       actions: [ Button { text: "重置"; variant: "ghost"; size: "sm" } ]
//       SettingRow { title: "紧凑模式"; ToggleSwitch {} }
//       SettingRow { title: "动效"; divider: true; SegmentedControl { ... } }
//   }
// Children stack in a ColumnLayout with `spacing` (density-aware). `surface: true` puts the body in a Codex inset
// group (card fill, hairline border, rows stacked flush: give SettingRows `divider: true` after the first); `divider: true` draws a hairline above the section.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string title: ""
    property string description: ""
    property bool surface: false
    property bool divider: false
    property int spacing: Theme.space3
    property alias actions: actionRow.data
    default property alias content: body.data

    Layout.fillWidth: true
    implicitWidth: 320
    implicitHeight: col.implicitHeight

    ColumnLayout {
        id: col
        width: parent.width
        spacing: Theme.space3

        Divider { visible: root.divider; Layout.bottomMargin: Theme.space3 }
        RowLayout {
            visible: root.title.length > 0 || actionRow.children.length > 0
            Layout.fillWidth: true
            spacing: Theme.space3
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    visible: text.length > 0
                    Layout.fillWidth: true
                    text: root.title
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Accessible.role: Accessible.Heading
                }
                Text {
                    visible: text.length > 0
                    Layout.fillWidth: true
                    text: root.description
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSmall
                    wrapMode: Text.Wrap
                }
            }
            Row { id: actionRow; spacing: Theme.space1; Layout.alignment: Qt.AlignBottom }
        }
        Inset {
            Layout.fillWidth: true
            tone: root.surface ? "grouped" : "none"
            padding: root.surface ? Theme.space4 : 0
            vpadding: 0
            spacing: root.surface ? 0 : root.spacing
            ColumnLayout {
                id: body
                Layout.fillWidth: true
                spacing: root.surface ? 0 : root.spacing
            }
        }
    }
}
