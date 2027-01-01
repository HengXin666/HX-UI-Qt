// SettingRow: one line of a settings card: title and hint on the left, the control(s) on the right.
//   SettingRow { title: "登录时启动"; text: "启动后只在托盘"; ToggleSwitch { checked: on; onToggled: ... } }
//   SettingRow { iconName: "link"; title: "控制面地址"; TextField { implicitWidth: 260 } }
// Long hints wrap under the title; the controls stay vertically centred. divider draws a hairline above (an
// InsetGroup / SettingsGroup sets it). At least 44 px tall (Codex row); a row with a hint grows to fit it.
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
    spacing: 0

    Rectangle { visible: root.divider; Layout.fillWidth: true; implicitHeight: Theme.hairline; color: Theme.divider }
    RowLayout {
        Layout.fillWidth: true
        Layout.minimumHeight: 44
        Layout.topMargin: root.text.length > 0 ? 10 : 0
        Layout.bottomMargin: root.text.length > 0 ? 10 : 0
        spacing: Theme.space4
        // the icon's centre on the title's visual centre (cap height), whatever the hint under it adds
        Item {
            id: iconSlot
            visible: root.iconName !== ""
            implicitWidth: 16
            Layout.fillHeight: true
            Icon {
                objectName: "settingIcon"
                name: root.iconName
                size: 16
                color: Theme.textSecondary
                textFont: title.font
                y: topFor(texts.y + title.y + title.baselineOffset - iconSlot.y)
            }
        }
        ColumnLayout {
            id: texts
            Layout.fillWidth: true
            spacing: 3
            Text {
                id: title
                objectName: "settingTitle"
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
