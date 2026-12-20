// Sidebar: the app's left navigation column (Studio style): app avatar, name and version on top, a
// scrolling list of SidebarSection / SidebarItem in the middle, and an optional pinned footer.
//   Sidebar {
//       appName: "HX Proxy"; appVersion: "v0.4.0"; appIcon: "qrc:/icon.png"
//       SidebarSection { text: "代理" }
//       SidebarItem { text: "节点"; iconName: "globe"; selected: page === 0; onClicked: page = 0 }
//       footer: [ SidebarItem { text: "设置"; iconName: "settings" } ]
//   }
// In an AppWindow the window gives it the window's corner radius. `collapsed` slides it out to the left and
// hides it; its width stays `expandedWidth`, so whoever lays it out reserves `collapsed ? 0 : width` once
// (AppWindow does) and the slide runs on render-thread Animators without relaying out anything.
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

    implicitWidth: expandedWidth
    width: expandedWidth
    height: parent ? parent.height : implicitHeight
    color: Theme.sidebar
    radius: cornerRadius

    function land(shown) {
        x = shown ? 0 : -width;
        opacity = shown ? 1 : 0;
        visible = shown;
    }
    function slide() {
        const shown = !collapsed;
        slideX.stop();
        fade.stop();
        if (Theme.durBase === 0) // reduced motion
            return land(shown);
        visible = true;
        slideX.to = shown ? 0 : -width;
        fade.to = shown ? 1 : 0;
        slideX.start();
        fade.start();
    }
    onCollapsedChanged: slide()
    Component.onCompleted: land(!collapsed)
    XAnimator { id: slideX; target: root; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    OpacityAnimator {
        id: fade
        target: root
        duration: Theme.durBase
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.easeOut
        onFinished: if (root.collapsed) root.visible = false
    }

    // square off the right corners and draw the divider
    Rectangle { anchors.right: parent.right; width: root.radius; height: parent.height; color: root.color }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.sidebarBorder }

    ColumnLayout {
        anchors.fill: parent
        anchors.rightMargin: 1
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
