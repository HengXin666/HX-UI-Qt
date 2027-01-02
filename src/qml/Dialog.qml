// Dialog: modal card centred in the window with a dimmed backdrop; Esc or a backdrop click closes it.
//   Dialog {
//       id: dlg; title: "添加订阅"; text: "粘贴订阅地址"
//       TextField { Layout.fillWidth: true }
//       buttons: [ Button { text: "取消"; onClicked: dlg.close() }, Button { variant: "default"; text: "添加" } ]
//   }
//   dlg.open()
// Opens with a short scale + fade (none under reduced motion), above any dialog already open.
// motion: "scale" | "expand" (grows out of `origin` and folds back into it, ExpandTransition) | "genie" (pours out
// of and into `origin` like a macOS minimise, Genie); "" follows Theme.popupMotion.
//   Dialog { motion: "expand"; origin: addButton } In an AppWindow the backdrop follows the
// window's rounded frame instead of covering its shadow.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.Popup {
    id: dlg
    property string title: ""
    property string text: ""
    property string iconName: ""
    property color iconColor: Theme.textSecondary
    property int dialogWidth: 420
    property string motion: ""           // "" = Theme.popupMotion
    property Item origin: null           // the trigger it grows from / pours into (expand, genie)
    readonly property string effectiveMotion: motion !== "" ? motion : Theme.popupMotion
    readonly property Item surfaceItem: background ? background.parent : null
    readonly property ExpandTransition morph: ExpandTransition { origin: dlg.origin; surface: dlg.surfaceItem }
    readonly property Genie genie: Genie { surface: dlg.surfaceItem; target: dlg.origin }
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
    padding: Theme.space5

    B.Overlay.modal: Item {
        Rectangle {
            anchors.fill: parent
            anchors.margins: dlg.inset
            radius: dlg.host && dlg.host.cornerRadius !== undefined ? dlg.host.cornerRadius : 0
            color: Theme.scrim
        }
    }
    background: PopupSurface {
        radius: Theme.skinValue("dialogRadius", Theme.radiusXl) // material skins: HX-UI quiet.css:56, multica.css:34
        color: Theme.skinValue("dialogFill", Theme.elevated)
        elevation: 2
    }
    contentItem: ColumnLayout {
        spacing: Theme.space4
        RowLayout {
            visible: dlg.title.length > 0
            spacing: Theme.space3
            Icon {
                visible: dlg.iconName !== ""
                name: dlg.iconName
                size: 18
                color: dlg.iconColor
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 2
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: dlg.title
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontLarge
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
                Text {
                    visible: text.length > 0
                    text: dlg.text
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontBody
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    lineHeight: 1.2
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
            Layout.topMargin: Theme.space2
            Item { Layout.fillWidth: true }
            Row { id: buttonRow; spacing: Theme.space2; layoutDirection: Qt.LeftToRight }
        }
    }
    enter: effectiveMotion === "genie" ? genie.enter : effectiveMotion === "expand" ? morph.enter : scaleIn
    exit: effectiveMotion === "genie" ? genie.exit : effectiveMotion === "expand" ? morph.exit : scaleOut
    readonly property Transition scaleIn: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    readonly property Transition scaleOut: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 1; to: 0.98; duration: Theme.durFast }
    }
}
