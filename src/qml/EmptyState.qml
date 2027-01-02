// EmptyState: centred placeholder for an empty list or page: a thin faint icon, title, hint and an optional action.
//   EmptyState { iconName: "inbox"; title: "还没有订阅"; text: "粘贴订阅地址开始"; actionText: "添加订阅"; onAction: ... }
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string iconName: "inbox"
    property string title
    property string text: ""
    property string actionText: ""
    property string actionIcon: ""
    signal action()
    spacing: Theme.space2

    Rectangle { // the icon sits on a quiet round well, as Codex / macOS empty views
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: Theme.space2
        implicitWidth: 52
        implicitHeight: 52
        radius: 26
        color: Theme.muted
        Icon { anchors.centerIn: parent; name: root.iconName; size: 24; strokeWidth: 1.5; color: Theme.textSecondary }
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        text: root.title
        color: Theme.textPrimary
        font.pixelSize: Theme.fontLarge
        font.weight: Font.DemiBold
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: 360
        visible: text.length > 0
        text: root.text
        color: Theme.textSecondary
        font.pixelSize: Theme.fontBody
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
    }
    Button {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Theme.space2
        visible: root.actionText.length > 0
        variant: "default"
        text: root.actionText
        iconName: root.actionIcon
        onClicked: root.action()
    }
}
