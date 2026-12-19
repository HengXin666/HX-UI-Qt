// IconButton: square icon-only button (toolbars, title bar, row actions).
//   kind: ghost (default; hover fill) | filled (brand circle, e.g. play) | danger (red on hover, e.g. close)
//   active: brand ink for toggles that are on;  busy: a spinner replaces the icon (gate clicks yourself)
//   IconButton { iconName: "trash"; tip: "清理"; onClicked: ... }
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property string iconName
    property int size: 32
    property int iconSize: 16
    property string kind: "ghost"
    property bool active: false
    property bool round: false
    property string tip: ""
    property bool busy: false

    implicitWidth: size
    implicitHeight: size
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.name: tip

    background: Rectangle {
        radius: root.round || root.kind === "filled" ? width / 2 : Theme.radiusSm
        color: root.kind === "filled" ? (root.pressed ? Qt.darker(Theme.brand, 1.1) : root.hovered ? Theme.brandHover : Theme.brand)
             : root.kind === "danger" && root.hovered ? Theme.destructive
             : root.pressed ? Theme.pressed
             : root.hovered ? Theme.hover
             : root.active ? Theme.brandSoft : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: root.visualFocus; radius: parent.radius + 3 }
    }
    contentItem: Item {
        Spinner {
            anchors.centerIn: parent
            visible: root.busy
            running: visible
            size: root.iconSize - 2
            color: root.kind === "filled" ? Theme.brandForeground : Theme.brand
        }
        Icon {
            anchors.centerIn: parent
            visible: !root.busy
            name: root.iconName
            size: root.iconSize
            color: root.kind === "filled" ? Theme.brandForeground
                 : root.kind === "danger" && root.hovered ? Theme.onSolid
                 : root.active ? Theme.brand
                 : root.hovered ? Theme.foreground : Theme.mutedForeground
        }
    }
    Tooltip { text: root.tip; shown: root.hovered && root.tip.length > 0 }
}
