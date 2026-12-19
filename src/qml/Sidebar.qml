// Sidebar: the app's left navigation column (Studio style): app avatar, name and version on top, a
// scrolling list of SidebarSection / SidebarItem in the middle, and an optional pinned footer.
//   Sidebar {
//       appName: "HX Proxy"; appVersion: "v0.4.0"; appIcon: "qrc:/icon.png"
//       SidebarSection { text: "代理" }
//       SidebarItem { text: "节点"; iconName: "globe"; selected: page === 0; onClicked: page = 0 }
//       footer: [ SidebarItem { text: "设置"; iconName: "settings" } ]
//   }
// In an AppWindow the window gives it the window's corner radius; `collapsed` slides it to zero width.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Rectangle {
    id: root
    property string appName: Qt.application.displayName || Qt.application.name
    property string appVersion: Qt.application.version ? "v" + Qt.application.version : ""
    property url appIcon: ""
    property int expandedWidth: 236
    property bool collapsed: false
    property int cornerRadius: 0 // set by AppWindow
    default property alias items: list.data
    property alias footer: foot.data
    property alias headerExtra: headerRow.data
    signal headerClicked()

    implicitWidth: collapsed ? 0 : expandedWidth
    width: implicitWidth
    height: parent ? parent.height : implicitHeight
    visible: width > 0
    clip: true
    color: Theme.sidebar
    radius: cornerRadius
    Behavior on implicitWidth { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }

    // square off the right corners and draw the divider
    Rectangle { anchors.right: parent.right; width: parent.radius; height: parent.height; color: parent.color }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.sidebarBorder }

    // fixed-width content pinned to the right edge: collapsing slides it out instead of squeezing it
    ColumnLayout {
        anchors.right: parent.right
        anchors.rightMargin: 1
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.expandedWidth - 1
        spacing: 0

        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            Layout.margins: Theme.space4
            Layout.topMargin: Theme.space4 + 2
            Layout.bottomMargin: Theme.space3
            spacing: 10
            Avatar {
                size: 36
                source: root.appIcon
                name: root.appName
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.headerClicked() }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: root.appName
                    color: Theme.sidebarForeground
                    font.pixelSize: Theme.fontLarge + 1
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    visible: text.length > 0
                    text: root.appVersion
                    color: Theme.textFaint
                    font.pixelSize: Theme.fontCaption
                }
            }
        }
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: list.implicitHeight + Theme.space2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            B.ScrollBar.vertical: ScrollBar {}
            ColumnLayout {
                id: list
                x: Theme.space3
                width: flick.width - 2 * Theme.space3
                spacing: 2
            }
        }
        ColumnLayout {
            id: foot
            visible: children.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space3
            Layout.rightMargin: Theme.space3
            Layout.bottomMargin: Theme.space3
            Layout.topMargin: Theme.space2
            spacing: 2
        }
    }
}
