// Collapsible: a header row that shows or hides its content with a height animation.
//   Collapsible { title: "高级"; subtitle: "DNS 与 TUN"; iconName: "sliders-horizontal"; expanded: false; ... }
// Header: Tab focus, Space / Enter toggle. Content stays loaded (state kept) while collapsed; put heavy
// content in a Loader { active: expanded } yourself.
// `leading` takes items before the title (e.g. an Avatar); `trailing` items after it (badges, buttons).
// Controlled use (state kept in a model): autoToggle: false and handle toggled(want) to set `expanded`.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title
    property string subtitle: ""
    property string iconName: ""
    property bool expanded: false
    default property alias content: inner.data
    property alias trailing: trail.data
    property alias leading: lead.data
    property bool autoToggle: true
    property int headerPadding: 10
    signal toggled(bool want)
    spacing: 0
    Layout.fillWidth: true

    B.AbstractButton {
        id: header
        Layout.fillWidth: true
        implicitHeight: Math.max(Theme.rowHeight, headRow.implicitHeight + 12)
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        onClicked: {
            const want = !root.expanded;
            if (root.autoToggle)
                root.expanded = want;
            root.toggled(want);
        }
        Accessible.role: Accessible.Button
        Accessible.name: root.title
        background: Rectangle {
            Ripple { anchors.fill: parent; radius: parent.radius; control: header }
            radius: Theme.radiusMd
            color: header.hovered ? Theme.hover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            FocusRing { shown: header.visualFocus; radius: Theme.radiusMd + 3 }
        }
        contentItem: RowLayout {
            id: headRow
            spacing: 10
            Row { id: lead; spacing: 8; visible: children.length > 0 }
            Icon { visible: root.iconName !== ""; name: root.iconName; size: 16; color: Theme.textSecondary }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: root.title
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.Medium
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Text {
                    visible: text.length > 0
                    text: root.subtitle
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSmall
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
            Row { id: trail; spacing: 6 }
            Icon {
                name: "chevron-right"
                size: 15
                color: Theme.textFaint
                rotation: root.expanded ? 90 : 0
                Behavior on rotation { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
            }
        }
        leftPadding: root.headerPadding
        rightPadding: root.headerPadding
    }
    Item {
        id: clipper
        Layout.fillWidth: true
        implicitHeight: root.expanded ? inner.implicitHeight + Theme.space2 : 0
        visible: implicitHeight > 0.5
        clip: true
        opacity: root.expanded ? 1 : 0
        Behavior on implicitHeight { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        ColumnLayout {
            id: inner
            x: root.headerPadding
            y: Theme.space1
            width: parent.width - 2 * root.headerPadding
            spacing: Theme.space2
        }
    }
}
