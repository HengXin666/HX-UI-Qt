// ConfirmDialog: ask before an action. danger: a solid destructive confirm button and a small warning icon.
//   ConfirmDialog { id: confirm; title: "删除订阅?"; text: "节点也会一起删掉"; confirmText: "删除"; danger: true
//                   onAccepted: subs.remove(id) }
//   confirm.open()
// Enter confirms, Esc cancels. Emits accepted() or rejected().
import QtQuick

Dialog {
    id: root
    property string confirmText: qsTr("确定")
    property string cancelText: qsTr("取消")
    property bool danger: false
    signal accepted()
    signal rejected()

    iconName: danger ? "triangle-alert" : ""
    iconColor: danger ? Theme.destructive : Theme.textSecondary
    dialogWidth: 400
    onOpened: okButton.forceActiveFocus()

    buttons: [
        Button {
            text: root.cancelText
            variant: "ghost"
            onClicked: { root.close(); root.rejected(); }
        },
        Button {
            id: okButton
            text: root.confirmText
            variant: root.danger ? "destructive" : "default"
            onClicked: { root.close(); root.accepted(); }
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
        }
    ]
}
