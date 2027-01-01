// SidebarUserRow: the account row at the foot of a Sidebar: a 20 px avatar, the name (13 px), an optional small
// pill with a dot (a workspace or plan, e.g. "• Claw") and a trailing ghost icon button (notifications).
// Put it in the Sidebar's `footer`; it is Theme.sidebarFooterHeight tall and lines up with the rows' icons.
//   footer: [ SidebarUserRow { name: "bent2685"; avatar: "qrc:/me.png"; chip: "Claw"; onTrailingClicked: ... } ]
//   SidebarUserRow { name: "HX"; chip: ""; trailingIcon: "" }            // just avatar and name
// Signals: clicked() on the avatar / name, trailingClicked(). Keyboard: the bell is Tab reachable.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string name: ""
    property url avatar: ""
    property string chip: ""
    property string trailingIcon: "bell"
    property string trailingTip: qsTr("通知")
    signal clicked()
    signal trailingClicked()

    Layout.fillWidth: true
    implicitHeight: Theme.sidebarFooterHeight
    implicitWidth: row.implicitWidth

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: Theme.sidebarRowInset - Theme.sidebarRowMargin - 2
        anchors.rightMargin: Theme.space1
        spacing: Theme.space2
        Avatar {
            size: 20
            source: root.avatar
            name: root.name
        }
        Text {
            text: root.name
            color: Theme.glassLabel
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
        }
        Item { Layout.fillWidth: true }
        // the pill: a dot and a short label on a quiet ink veil
        Rectangle {
            visible: root.chip !== ""
            implicitHeight: 20
            implicitWidth: chipRow.implicitWidth + 2 * Theme.space2 - 2
            radius: Theme.radiusSm
            color: Theme.glassHover
            Row {
                id: chipRow
                anchors.centerIn: parent
                spacing: 4
                Rectangle { width: 4; height: 4; radius: 2; color: Theme.glassLabel; anchors.verticalCenter: parent.verticalCenter }
                Text { text: root.chip; color: Theme.glassLabel; font.pixelSize: Theme.fontCaption - 1 }
            }
        }
        IconButton {
            visible: root.trailingIcon !== ""
            iconName: root.trailingIcon
            size: Theme.controlHeightSm
            iconSize: Theme.sidebarIconSize
            tip: root.trailingTip
            onClicked: root.trailingClicked()
        }
    }
    Ripple { id: userRip; width: userArea.width; height: parent.height; radius: Theme.radiusMd }
    MouseArea {
        id: userArea
        x: 0
        width: row.x + 24 + row.spacing + 80
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        onPressed: m => userRip.press(m.x, m.y)
        onReleased: userRip.release()
        onCanceled: userRip.release()
        onClicked: root.clicked()
    }
}
