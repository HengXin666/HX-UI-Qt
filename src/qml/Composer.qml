// Composer: the chat input box at the foot of a conversation: a rounded card with a multi-line field and a tool
// row underneath (leading tools, a permission pill, then a model picker, an activity spinner and a round send
// button). Measured on Open Vetta: 91 px tall, radius 14, 1 px border, 32 px send circle.
//   Composer {
//       placeholderText: "粘贴截图或 @ 引用文件, 直接开始"
//       permissionText: "完全访问"; permissionIcon: "shield-x"
//       modelText: "Gemini 3.8 Flash"; busy: true
//       onSubmitted: text => send(text)
//       onModelClicked: modelMenu.open()
//   }
// Keyboard: the field takes focus; Ctrl+Enter (or Enter with sendOnEnter) submits; Tab reaches each tool.
import QtQuick
import QtQuick.Controls.Basic as B

Rectangle {
    id: root
    property alias text: field.text
    property string placeholderText: ""
    property string permissionText: ""
    property string permissionIcon: "shield"
    property string modelText: ""
    property bool busy: false
    property bool sendOnEnter: true
    signal submitted(string text)
    signal modelClicked()
    signal permissionClicked()
    signal toolsClicked()

    implicitHeight: 91
    radius: 14
    color: "transparent" // the surface below: flat card, or a LiquidGlass pane under Theme.material "liquid"
    property alias backdrop: surface.backdrop // what the liquid surface refracts (e.g. the message list behind)
    LiquidSurface {
        id: surface
        anchors.fill: parent
        radius: root.radius
        capsule: false
        color: Theme.composerFill // Codex light: white on white, the border alone draws it
        borderColor: field.activeFocus ? Theme.borderStrong : Theme.border
        Behavior on borderColor { ColorAnimation { duration: Theme.durFast } }
    }

    function submit() {
        if (field.text.trim() === "")
            return;
        root.submitted(field.text);
        field.text = "";
    }

    B.TextArea {
        id: field
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 4; rightMargin: 4; topMargin: 4 }
        height: 38
        padding: 10
        leftPadding: 12
        wrapMode: TextEdit.Wrap
        color: Theme.textPrimary
        font.pixelSize: Theme.fontSmall
        placeholderText: root.placeholderText
        placeholderTextColor: Theme.textFaint
        selectionColor: Theme.brandSoft
        background: null
        Keys.onReturnPressed: event => {
            if (root.sendOnEnter !== !!(event.modifiers & Qt.ShiftModifier) || (event.modifiers & Qt.ControlModifier))
                root.submit();
            else
                event.accepted = false;
        }
    }

    Row {
        anchors { left: parent.left; leftMargin: 12; bottom: parent.bottom; bottomMargin: 12 }
        spacing: Theme.space2
        IconButton {
            iconName: "layout-grid"; size: 24; iconSize: 15
            tip: qsTr("工具")
            onClicked: root.toolsClicked()
        }
        Rectangle { width: 1; height: 16; anchors.verticalCenter: parent.verticalCenter; color: Theme.divider }
        B.AbstractButton {
            id: pill
            visible: root.permissionText !== ""
            height: 24
            anchors.verticalCenter: parent.verticalCenter
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            leftPadding: 6; rightPadding: 8
            onClicked: root.permissionClicked()
            background: Rectangle {
                Ripple { anchors.fill: parent; radius: parent.radius; control: pill }
                radius: Theme.radiusSm
                color: pill.hovered ? Theme.hover : "transparent"
                FocusRing { shown: pill.visualFocus; radius: Theme.radiusSm + 2 }
            }
            contentItem: Row {
                spacing: 6
                Icon { anchors.verticalCenter: parent.verticalCenter; name: root.permissionIcon; size: 14; color: Theme.textPrimary }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.permissionText
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontCaption
                    font.weight: Font.Medium
                }
            }
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 10 }
        spacing: Theme.space3
        B.AbstractButton {
            id: model
            visible: root.modelText !== ""
            anchors.verticalCenter: parent.verticalCenter
            height: 24
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            leftPadding: 6; rightPadding: 4
            onClicked: root.modelClicked()
            background: Rectangle {
                Ripple { anchors.fill: parent; radius: parent.radius; control: model }
                radius: Theme.radiusSm
                color: model.hovered ? Theme.hover : "transparent"
                FocusRing { shown: model.visualFocus; radius: Theme.radiusSm + 2 }
            }
            contentItem: Row {
                spacing: 4
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.modelText
                    color: Theme.textPrimary
                    opacity: 0.85
                    font.pixelSize: Theme.fontCaption
                }
                Icon { anchors.verticalCenter: parent.verticalCenter; name: "chevron-down"; size: 12; color: Theme.textSecondary }
            }
        }
        Spinner {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.busy
            running: root.busy
            size: 14
            color: Theme.brand
        }
        B.AbstractButton {
            id: send
            width: 32; height: 32
            anchors.verticalCenter: parent.verticalCenter
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.name: qsTr("发送")
            onClicked: root.submit()
            background: Rectangle {
                Ripple { anchors.fill: parent; radius: parent.radius; control: send }
                radius: width / 2
                color: send.hovered ? Theme.neutralAccent : Theme.muted
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
                FocusRing { shown: send.visualFocus; radius: width / 2 + 2 }
            }
            contentItem: Item {
                Icon { anchors.centerIn: parent; name: "arrow-up"; size: 16; color: Theme.textSecondary }
            }
        }
    }
}
