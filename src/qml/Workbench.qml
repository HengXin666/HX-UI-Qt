// Workbench: the collapsible right-hand panel of an AppWindow (inspector, details, a chat, a log). The window
// animates its column's width and the panel slides in with the column's edge; the content reflows beside it.
//   AppWindow {
//       workbench: Workbench {
//           title: "检查器"
//           actions: [ IconButton { iconName: "pin" } ]
//           KeyValueRow { key: "大小"; value: "1.2 MB" }
//       }
//       workbenchOpen: showInspector               // the close button emits closeRequested() -> closes it
//   }
// Tabs like a macOS workbench ("文件 | Git | 浏览器", icon + close ×) replace the title when `tabs` is set:
//   Workbench { tabs: [{ title: "文件", icon: "folder" }, { title: "Git", icon: "git-branch" }]; currentTab: t
//               onTabActivated: i => t = i; onTabCloseRequested: i => ...; tabsAddable: true }
// panelWidth sets the open width. Children stack in a scrolling ColumnLayout with Theme spacing.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Rectangle {
    id: root
    property string title: ""
    property int panelWidth: 320
    property bool closable: true
    property int cornerRadius: 0 // set by AppWindow: the window's bottom-right corner
    property alias actions: actionRow.data
    property var tabs: []
    property int currentTab: 0
    property bool tabsAddable: false
    signal tabActivated(int index)
    signal tabCloseRequested(int index)
    signal tabAddRequested()
    default property alias content: body.data
    signal closeRequested()

    implicitWidth: panelWidth
    color: "transparent"

    // one fill, rounded at the bottom right only (to follow the window frame)
    Item {
        anchors.fill: parent
        clip: true
        Rectangle {
            x: -root.cornerRadius; y: -root.cornerRadius
            width: parent.width + root.cornerRadius; height: parent.height + root.cornerRadius
            radius: root.cornerRadius
            color: Theme.sidebar
        }
    }

    Divider { orientation: Qt.Vertical; height: parent.height }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 1
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.controlHeightLg
            Layout.topMargin: Theme.space1
            Layout.leftMargin: root.tabs.length > 0 ? Theme.space2 : Theme.space4
            Layout.rightMargin: Theme.space2
            spacing: Theme.space1
            WorkbenchTabs {
                visible: root.tabs.length > 0
                Layout.fillWidth: true
                tabs: root.tabs
                currentIndex: root.currentTab
                addable: root.tabsAddable
                onActivated: i => root.tabActivated(i)
                onCloseRequested: i => root.tabCloseRequested(i)
                onAddRequested: root.tabAddRequested()
            }
            Text {
                visible: root.tabs.length === 0
                Layout.fillWidth: true
                text: root.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Row { id: actionRow; spacing: 2 }
            IconButton {
                visible: root.closable
                iconName: "x"
                size: Theme.controlHeightSm
                iconSize: 15
                tip: qsTr("关闭")
                onClicked: root.closeRequested()
            }
        }
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: body.implicitHeight + 2 * Theme.space4
            boundsBehavior: Flickable.StopAtBounds
            HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
            B.ScrollBar.vertical: ScrollBar {}
            ColumnLayout {
                id: body
                x: Theme.space4
                y: Theme.space2
                width: flick.width - 2 * Theme.space4
                spacing: Theme.space5
            }
        }
    }
}
