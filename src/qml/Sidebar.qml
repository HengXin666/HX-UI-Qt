// Sidebar: the app's left navigation column: a quiet header (small app mark, name, version), a scrolling list of
// SidebarSection / SidebarItem in the middle and an optional pinned footer. It sits one lightness step below the
// main area (Theme.sidebar) with no border; Theme.translucentSidebar makes that fill translucent.
//   Sidebar {
//       appName: "HX Proxy"; appVersion: "v0.4.0"; appIcon: "qrc:/icon.png"
//       SidebarSection { text: "代理" }
//       SidebarItem { text: "节点"; iconName: "globe"; selected: page === 0; onClicked: page = 0 }
//       footer: [ SidebarItem { text: "设置"; iconName: "settings" } ]
//   }
// In an AppWindow the window gives it the window's corner radius. `collapsed` hides it; its width stays
// `expandedWidth`. In an AppWindow with sidebarMotion "reflow" (default) the window animates the column and moves
// the sidebar with it (`managed`); otherwise the sidebar slides itself out on render-thread Animators while
// whoever lays it out reserves `collapsed ? 0 : width` once. `divider: true` adds a hairline on the right edge.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Rectangle {
    id: root
    property string appName: Qt.application.displayName || Qt.application.name
    property string appVersion: Qt.application.version ? "v" + Qt.application.version : ""
    property url appIcon: ""
    property int expandedWidth: Theme.sidebarWidth
    property bool collapsed: false
    property bool managed: false // set by AppWindow: the window moves the sidebar, no own slide
    property bool divider: false
    property int cornerRadius: 0 // set by AppWindow
    default property alias items: list.data
    property alias footer: foot.data
    property alias headerExtra: headerRow.data
    signal headerClicked()

    implicitWidth: expandedWidth
    width: expandedWidth
    height: parent ? parent.height : implicitHeight
    color: "transparent"

    function land(shown) {
        if (managed) {
            opacity = 1;
            visible = true;
            return;
        }
        x = shown ? 0 : -width;
        opacity = shown ? 1 : 0;
        visible = shown;
    }
    function slide() {
        const shown = !collapsed;
        slideX.stop();
        fade.stop();
        if (managed)
            return land(true);
        if (Theme.durBase === 0) // reduced motion
            return land(shown);
        visible = true;
        slideX.to = shown ? 0 : -width;
        fade.to = shown ? 1 : 0;
        slideX.start();
        fade.start();
    }
    onCollapsedChanged: slide()
    onManagedChanged: land(!collapsed)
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

    // one fill rounded on the left only (wider than the sidebar and clipped), so a translucent fill never doubles up
    Item {
        anchors.fill: parent
        clip: true
        Rectangle { width: parent.width + root.cornerRadius; height: parent.height; radius: root.cornerRadius; color: Theme.sidebar }
    }
    Rectangle { visible: root.divider; anchors.right: parent.right; width: 1; height: parent.height; color: Theme.divider }

    ColumnLayout {
        anchors.fill: parent
        anchors.rightMargin: root.divider ? 1 : 0
        spacing: 0

        // as tall as the title bar, so the first row lines up with the content's title
        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.titleBarHeight
            Layout.bottomMargin: Theme.space1
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space3
            spacing: Theme.space2
            Avatar {
                size: 22
                source: root.appIcon
                name: root.appName
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.headerClicked() }
            }
            Text {
                text: root.appName
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                visible: text.length > 0
                text: root.appVersion
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
                font.features: { "tnum": 1 }
            }
        }
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: list.implicitHeight + Theme.space2
            clip: true
            // the software scene graph does not clip Shape icons; a layer does (no cost on GPU backends: off there)
            layer.enabled: GraphicsInfo.api === GraphicsInfo.Software && contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
            B.ScrollBar.vertical: ScrollBar {}
            ColumnLayout {
                id: list
                x: Theme.space2
                width: flick.width - 2 * Theme.space2
                spacing: 1
            }
        }
        ColumnLayout {
            id: foot
            visible: children.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space2
            Layout.rightMargin: Theme.space2
            Layout.bottomMargin: Theme.space2
            Layout.topMargin: Theme.space2
            spacing: 1
        }
    }
}
