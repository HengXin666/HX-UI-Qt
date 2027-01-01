// MenuPopupRow: one row of MenuPopup: a label with an optional icon, check mark or radio dot, shortcut and submenu
// chevron, or a thin separator. White on black; the highlighted row gets a 12 % white rounded tint.
//   MenuPopupRow { label: "静音"; toggle: "checkmark"; checked: true; onClicked: ... }
import QtQuick

Item {
    id: root
    property string label
    property string icon: ""
    property string iconSource: ""
    property string toggle: ""
    property bool checked: false
    property string shortcut: ""
    property bool submenu: false
    property bool separator: false
    property bool header: false
    property bool highlighted: false
    readonly property bool hovered: hover.hovered
    readonly property color ink: Qt.rgba(1, 1, 1, enabled ? 0.94 : 0.35)
    signal clicked()

    implicitWidth: separator ? 0 : 12 + lead.width + 8 + text.implicitWidth + 16 + tail.width + 12
    implicitHeight: separator ? 9 : 30

    Rectangle {
        visible: root.separator
        anchors.verticalCenter: parent.verticalCenter
        x: 10; width: parent.width - 20; height: Theme.hairline
        color: Qt.rgba(1, 1, 1, 0.12)
    }
    Rectangle {
        visible: !root.separator && root.enabled && (root.highlighted || root.hovered)
        anchors.fill: parent
        radius: 9
        color: Qt.rgba(1, 1, 1, 0.12)
    }
    Ripple { id: rip; anchors.fill: parent; radius: 9; color: root.ink; active: !root.separator && root.enabled }
    Item {
        id: lead
        visible: !root.separator
        x: 12
        width: root.toggle !== "" || root.icon !== "" || root.iconSource !== "" ? 16 : 0
        height: parent.height
        Icon {
            anchors.centerIn: parent
            visible: root.toggle === "checkmark" && root.checked || root.toggle === "" && root.icon !== ""
            name: root.toggle === "checkmark" ? "check" : root.icon
            size: 15
            color: root.header ? Qt.rgba(1, 1, 1, 0.6) : root.ink
        }
        Rectangle {
            anchors.centerIn: parent
            visible: root.toggle === "radio" && root.checked
            width: 7; height: 7; radius: 3.5
            color: root.ink
        }
        Image {
            anchors.centerIn: parent
            visible: root.toggle === "" && root.icon === "" && root.iconSource !== ""
            source: visible ? root.iconSource : ""
            sourceSize: Qt.size(16, 16)
            width: 16; height: 16
        }
    }
    Text {
        id: text
        visible: !root.separator
        anchors.verticalCenter: parent.verticalCenter
        x: lead.x + lead.width + (lead.width > 0 ? 8 : 0)
        width: Math.min(implicitWidth, root.width - x - tail.width - 20)
        text: root.label
        elide: Text.ElideRight
        color: root.header ? Qt.rgba(1, 1, 1, 0.6) : root.ink
        font.pixelSize: Theme.fontBody
        font.weight: root.header ? Font.DemiBold : Font.Normal
    }
    Item {
        id: tail
        visible: !root.separator
        anchors.right: parent.right
        anchors.rightMargin: 12
        width: root.submenu ? 14 : shortcutText.implicitWidth
        height: parent.height
        Text {
            id: shortcutText
            visible: !root.submenu && root.shortcut !== ""
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            text: root.shortcut
            color: Qt.rgba(1, 1, 1, 0.4)
            font.pixelSize: Theme.fontSmall
        }
        Icon {
            visible: root.submenu
            anchors.centerIn: parent
            name: "chevron-right"
            size: 14
            color: Qt.rgba(1, 1, 1, 0.5)
        }
    }
    HoverHandler { id: hover; enabled: !root.separator }
    TapHandler {
        enabled: !root.separator && root.enabled
        onTapped: root.clicked()
        onPressedChanged: pressed ? rip.press(point.position.x, point.position.y) : rip.release()
    }
}
