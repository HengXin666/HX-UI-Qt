// TitleBarButton: a round icon button for window chrome: the title bar's actions and a sidebar's footer row. Plain
// icons as Codex's toolbar (variant "ghost", the default: no fill until hovered); "secondary" is a grey circle.
//   titleActions: [ TitleBarButton { iconName: "pin"; tip: "固定"; onClicked: ... } ]
//   footerBar: [ TitleBarButton { iconName: "settings"; tip: "设置" } ]
// variant (HX-UI names): "ghost" (default) | "secondary" (Theme.muted circle). kind: deprecated alias (0.31, removed
// in 0.32, warns once; "filled" -> "secondary"). active: a toggle that is on (selected fill, primary ink).
// badge: a small count on the top-right ("" = none). Keyboard: Tab focus, Space activates, focus ring.
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property string iconName
    property string variant: "ghost"
    property string kind: "" // deprecated alias of variant (0.31), removed in 0.32
    readonly property string resolvedVariant: kind === "" ? variant : kind === "filled" ? "secondary" : kind
    QtObject {
        id: legacy
        property bool warned: false
        function check() {
            if (warned || root.kind === "")
                return;
            warned = true;
            console.warn(`TitleBarButton: kind "${root.kind}" is deprecated since 0.31, `
                         + `use variant: "${root.resolvedVariant}"`);
        }
    }
    onKindChanged: legacy.check()
    Component.onCompleted: legacy.check()
    property int size: Theme.controlHeightLg + Theme.space1
    property int iconSize: 17
    property bool active: false
    property string tip: ""
    property string badge: ""

    implicitWidth: size
    implicitHeight: size
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.role: Accessible.Button
    Accessible.name: tip
    scale: pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOutCubic } }

    background: Rectangle {
        radius: width / 2
        color: root.active ? Theme.selected
             : root.resolvedVariant === "secondary" ? Theme.muted
             : root.pressed ? Theme.pressed : root.hovered ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Rectangle { // hover / press veil over the filled circle
            visible: root.resolvedVariant === "secondary" || root.active
            anchors.fill: parent
            radius: parent.radius
            color: root.pressed ? Theme.pressed : root.hovered ? Theme.hover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Ripple { anchors.fill: parent; radius: parent.radius; control: root }
        FocusRing { shown: root.visualFocus; anchors.margins: -2; radius: width / 2 }
    }
    contentItem: Item {
        Icon {
            anchors.centerIn: parent
            name: root.iconName
            size: root.iconSize
            color: root.active || root.hovered ? Theme.textPrimary : Theme.textSecondary
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
    }
    Badge {
        visible: root.badge !== ""
        text: root.badge
        tone: "warning"
        solid: true
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: -3
    }
    Tooltip { text: root.tip; shown: root.hovered && root.tip !== "" }
}
