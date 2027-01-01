// SidebarSwitcher: a capsule selector for a Sidebar's footer bar (workspace, profile, theme preset): the current
// name and an up-down chevron; a click opens a Menu of the choices above it.
//   footerBar: [ SidebarSwitcher { model: ["vetta", "hx-proxy"]; currentIndex: ws; onActivated: i => ws = i } ]
// model: an array of strings. Signals: activated(index). Keyboard: Tab focus, Space / Enter opens, focus ring.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: root
    property var model: []
    property int currentIndex: 0
    property string iconName: ""
    signal activated(int index)
    property bool menuMade: false // the Menu's entries are made on first open, not at startup

    text: currentIndex >= 0 && currentIndex < model.length ? model[currentIndex] : ""
    implicitHeight: Theme.controlHeightLg
    implicitWidth: Math.min(200, row.implicitWidth + leftPadding + rightPadding)
    leftPadding: Theme.space4
    rightPadding: Theme.space3
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    Accessible.role: Accessible.ComboBox
    Accessible.name: text
    scale: pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOutCubic } }

    background: Rectangle {
        radius: height / 2
        color: root.pressed || menu.visible ? Theme.glassSelected : root.hovered ? Theme.glassSelected : Theme.glassHover
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Ripple { anchors.fill: parent; radius: parent.radius; control: root }
        FocusRing { shown: root.visualFocus; anchors.margins: -2; radius: height / 2 }
    }
    contentItem: RowLayout {
        id: row
        spacing: Theme.space1 + 2
        Icon { visible: root.iconName !== ""; name: root.iconName; size: 15; color: Theme.glassLabelSecondary }
        Text {
            Layout.fillWidth: true
            text: root.text
            color: Theme.glassLabel
            font.pixelSize: Theme.fontBody
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        Icon { name: "chevrons-up-down"; size: 14; strokeWidth: 1.6; color: Theme.glassLabelSecondary }
    }
    onClicked: { menuMade = true; menu.open(); }
    Menu {
        id: menu
        y: -implicitHeight - Theme.space1
        model: !root.menuMade ? [] : root.model.map((m, i) => ({ id: i, text: m, checkable: true, checked: i === root.currentIndex }))
        onTriggered: id => root.activated(id)
    }
}
