// SettingsSection: one page of a SettingsPage (通用, 外观, 快捷键 ...): a heading and SettingsGroups under it.
//   SettingsSection {
//       title: "通用"; iconName: "settings"
//       SettingsGroup { title: "启动"; SettingRow { title: "登录时启动"; ToggleSwitch {} } }
//       SettingsGroup { title: "更新"; SettingRow { ... } }
//   }
// The page shows one section at a time (or all of them in its single-column layout / while searching);
// filter(query) forwards to the groups and returns the number of matching rows.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title: ""
    property string iconName: ""
    property string description: ""
    property bool showTitle: true
    property int matchCount: 0
    default property alias content: body.data

    function filter(query) {
        let n = 0;
        for (let i = 0; i < body.children.length; ++i) {
            const g = body.children[i];
            if (typeof g.filter === "function")
                n += g.filter(query);
        }
        matchCount = n;
        return n;
    }

    Layout.fillWidth: true
    spacing: Theme.space5

    ColumnLayout {
        visible: root.showTitle
        Layout.fillWidth: true
        spacing: Theme.space1
        Text {
            Layout.fillWidth: true
            text: root.title
            color: Theme.textPrimary
            font.pixelSize: Theme.fontTitle
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            Accessible.role: Accessible.Heading
        }
        Text {
            visible: text.length > 0
            Layout.fillWidth: true
            text: root.description
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBody
            wrapMode: Text.Wrap
        }
    }
    ColumnLayout {
        id: body
        Layout.fillWidth: true
        spacing: Theme.space6
    }
}
