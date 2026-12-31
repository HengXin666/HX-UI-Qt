// Dialog: modal card centred in the window with a dimmed backdrop; Esc or a backdrop click closes it.
//   Dialog {
//       id: dlg; title: "添加订阅"; text: "粘贴订阅地址"
//       TextField { Layout.fillWidth: true }
//       buttons: [ Button { text: "取消"; onClicked: dlg.close() }, Button { kind: "primary"; text: "添加" } ]
//   }
//   dlg.open()
// Opens with a short scale + fade (none under reduced motion), above any dialog already open. In an AppWindow the backdrop follows the
// window's rounded frame instead of covering its shadow.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.Popup {
    id: dlg
    property string title: ""
    property string text: ""
    property string iconName: ""
    property color iconColor: Theme.brand
    property int dialogWidth: 420
    default property alias content: body.data
    property alias buttons: buttonRow.data

    readonly property var host: B.ApplicationWindow.window
    readonly property int inset: host && host.frameMargin !== undefined ? host.frameMargin : 0

    parent: B.Overlay.overlay
    modal: true
    focus: true
    closePolicy: B.Popup.CloseOnEscape | B.Popup.CloseOnPressOutside
    // the dialog opened last is on top; otherwise a dialog declared inside another opens under it
    onAboutToShow: {
        if (!parent)
            return;
        let top = 0;
        for (const c of parent.children)
            if (c !== contentItem.parent)
                top = Math.max(top, c.z);
        z = top + 1;
    }
    anchors.centerIn: parent
    width: Math.min(dialogWidth, (parent ? parent.width : dialogWidth) - 2 * inset - 48)
    padding: Theme.space6
    topPadding: Theme.space5

    B.Overlay.modal: Item {
        Rectangle {
            anchors.fill: parent
            anchors.margins: dlg.inset
            radius: dlg.host && dlg.host.cornerRadius !== undefined ? dlg.host.cornerRadius : 0
            color: Theme.scrim
        }
    }
    background: PopupSurface {
        radius: Theme.radius2xl - 4
        elevation: 2
    }
    contentItem: ColumnLayout {
        spacing: Theme.space4
        RowLayout {
            visible: dlg.title.length > 0
            spacing: Theme.space3
            Rectangle {
                visible: dlg.iconName !== ""
                implicitWidth: 36; implicitHeight: 36; radius: 18
                color: Qt.rgba(dlg.iconColor.r, dlg.iconColor.g, dlg.iconColor.b, 0.14)
                Icon { anchors.centerIn: parent; name: dlg.iconName; size: 18; color: dlg.iconColor }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: dlg.title
                    color: Theme.popoverForeground
                    font.pixelSize: Theme.fontLarge + 1
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
                Text {
                    visible: text.length > 0
                    text: dlg.text
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontBody
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    lineHeight: 1.15
                }
            }
        }
        ColumnLayout {
            id: body
            visible: children.length > 0
            Layout.fillWidth: true
            spacing: Theme.space3
        }
        RowLayout {
            visible: buttonRow.children.length > 0
            Layout.fillWidth: true
            Layout.topMargin: Theme.space1
            Item { Layout.fillWidth: true }
            Row { id: buttonRow; spacing: Theme.space2; layoutDirection: Qt.LeftToRight }
        }
    }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 1; to: 0.98; duration: Theme.durFast }
    }
}
