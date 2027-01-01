// SettingRow: one line of a settings card: title and hint on the left, the control(s) on the right.
//   SettingRow { title: "登录时启动"; text: "启动后只在托盘"; ToggleSwitch { checked: on; onToggled: ... } }
//   SettingRow { iconName: "link"; title: "控制面地址"; TextField { implicitWidth: 260 } }
// Long hints wrap under the title; the controls stay vertically centred. divider draws a hairline above.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title
    property string text: ""
    property string iconName: ""
    property bool divider: false
    default property alias controls: ctl.data
    Layout.fillWidth: true
    spacing: Theme.space3

    Rectangle { visible: root.divider; Layout.fillWidth: true; implicitHeight: 1; color: Theme.divider }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Icon {
            visible: root.iconName !== ""
            name: root.iconName
            size: 16
            color: Theme.textSecondary
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 1
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: root.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.text
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSmall
                wrapMode: Text.Wrap
                lineHeight: 1.15
            }
        }
        RowLayout { id: ctl; spacing: Theme.space2; Layout.alignment: Qt.AlignVCenter }
    }
}
