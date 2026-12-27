// NoticeCard: one desktop notification card: tone stripe, icon, title, text, action buttons, close. NoticeStack
// makes one per shown notice of a NoticeHost; use it alone for a notice inside a window.
//   NoticeCard { title: "需要授权"; text: "pacman -Syu"; tone: "warning"; iconName: "shield"
//                actions: [{ id: "deny", label: "拒绝", style: "danger" }, { id: "allow", label: "允许", style: "primary" }]
//                onActivated: id => host.resolve(key, id); onClosed: host.hide(key) }
// tone: info | success | warning | danger. style: primary | danger | plain. Hover reports `hovered` (the host holds
// a timed notice while the pointer is on it). Arrival fades and slides in by Theme.durBase; reduced motion lands at
// once. Tab reaches the actions and close, each with its focus ring.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string key: ""
    property string title: ""
    property string text: ""
    property string iconName: "bell"
    property string tone: "info"
    property var actions: []
    property bool closable: true
    property string closeTip: "关闭"
    default property alias extra: extraBox.data // anything under the text (an input, details)
    readonly property bool hovered: hover.hovered
    readonly property color toneColor: tone === "success" ? Theme.success : tone === "warning" ? Theme.warning
                                      : tone === "danger" ? Theme.destructive : Theme.info
    signal activated(string actionId)
    signal closed()

    implicitWidth: 380
    implicitHeight: col.implicitHeight + 2 * Theme.space4
    Accessible.role: Accessible.AlertMessage
    Accessible.name: title
    Accessible.description: text

    HoverHandler { id: hover }

    Item {
        id: body
        width: root.width
        height: root.height
        property bool arrived: false
        opacity: arrived ? 1 : 0
        y: arrived ? 0 : -Theme.space2
        Behavior on opacity { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        Behavior on y { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        Component.onCompleted: arrived = true

        PopupSurface {
            anchors.fill: parent
            radius: Theme.radiusLg
            elevation: 1
        }
        Rectangle {
            width: 3
            radius: 2
            color: root.toneColor
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: Theme.space3 }
        }
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.space4; leftMargin: Theme.space5 }
            spacing: Theme.space2
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2
                Icon { name: root.iconName; size: 18; color: root.toneColor }
                Text {
                    text: root.title
                    color: Theme.foreground
                    font.pixelSize: Theme.fontLarge
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                IconButton {
                    visible: root.closable
                    iconName: "x"
                    size: 26
                    iconSize: 14
                    tip: root.closeTip
                    Accessible.name: root.closeTip
                    onClicked: root.closed()
                }
            }
            Text {
                visible: root.text !== ""
                text: root.text
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontBody
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            ColumnLayout {
                id: extraBox
                visible: children.length > 0
                Layout.fillWidth: true
                spacing: Theme.space2
            }
            RowLayout {
                visible: root.actions && root.actions.length > 0
                Layout.fillWidth: true
                Layout.topMargin: Theme.space1
                spacing: Theme.space2
                Item { Layout.fillWidth: true }
                Repeater {
                    model: root.actions || []
                    delegate: Button {
                        required property var modelData
                        text: modelData.label || modelData.id
                        iconName: modelData.icon || ""
                        size: "sm"
                        kind: modelData.style === "primary" ? "primary" : modelData.style === "danger" ? "danger" : "secondary"
                        onClicked: root.activated(modelData.id)
                    }
                }
            }
        }
    }
}
