// WorkbenchTabs: the tab strip at the top of a Workbench ("Files | Git | Browser"): a small icon, the title and a
// close × per tab, the current tab on a soft rounded fill, and an optional + at the end. Workbench shows one when
// its `tabs` is set; it also works alone.
//   WorkbenchTabs {
//       tabs: [ { title: "文件", icon: "folder" }, { title: "Git", icon: "git-branch", closable: true } ]
//       currentIndex: cur; onActivated: i => cur = i; onCloseRequested: i => drop(i); addable: true
//   }
// Tab keys: title, icon (Lucide), closable (default true). Signals: activated(i), closeRequested(i), addRequested().
// Keyboard: Tab focuses a tab, Space / Enter activates it, Delete closes it, Left / Right move between tabs.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

RowLayout {
    id: root
    property var tabs: []
    property int currentIndex: 0
    property bool addable: false
    signal activated(int index)
    signal closeRequested(int index)
    signal addRequested()

    spacing: 2
    implicitHeight: Theme.controlHeight

    Flickable {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.controlHeight
        contentWidth: strip.implicitWidth
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Row {
            id: strip
            height: parent.height
            spacing: 2
            Repeater {
                id: rep
                model: root.tabs
                delegate: B.AbstractButton {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property bool current: index === root.currentIndex
                    readonly property bool closable: modelData.closable !== false
                    height: Theme.controlHeight
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.role: Accessible.PageTab
                    Accessible.name: modelData.title
                    leftPadding: Theme.space3
                    rightPadding: closable ? Theme.space1 : Theme.space3
                    onClicked: root.activated(index)
                    Keys.onDeletePressed: if (closable) root.closeRequested(index)
                    Keys.onLeftPressed: if (index > 0) { rep.itemAt(index - 1).forceActiveFocus(Qt.TabFocusReason); root.activated(index - 1); }
                    Keys.onRightPressed: if (index < rep.count - 1) { rep.itemAt(index + 1).forceActiveFocus(Qt.TabFocusReason); root.activated(index + 1); }
                    background: Rectangle {
                        radius: Theme.radiusMd
                        color: tab.current ? Theme.selected : tab.hovered ? Theme.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        Ripple { anchors.fill: parent; radius: parent.radius; control: tab }
                        FocusRing { shown: tab.visualFocus; anchors.margins: -2; radius: Theme.radiusMd + 2 }
                    }
                    contentItem: Row {
                        spacing: Theme.space1 + 2
                        Icon {
                            visible: !!tab.modelData.icon
                            anchors.verticalCenter: parent.verticalCenter
                            name: tab.modelData.icon || ""
                            size: 14
                            strokeWidth: 1.6
                            color: tab.current ? Theme.textPrimary : Theme.textSecondary
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: tab.modelData.title
                            color: tab.current || tab.hovered ? Theme.textPrimary : Theme.textSecondary
                            font.pixelSize: Theme.fontSmall
                            font.weight: tab.current ? Font.Medium : Font.Normal
                            Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        }
                        IconButton {
                            visible: tab.closable
                            anchors.verticalCenter: parent.verticalCenter
                            iconName: "x"
                            size: Theme.controlHeightSm - 4
                            iconSize: 12
                            focusPolicy: Qt.NoFocus
                            opacity: tab.current || tab.hovered ? 1 : 0.55
                            tip: qsTr("关闭")
                            onClicked: root.closeRequested(tab.index)
                        }
                    }
                }
            }
        }
    }
    IconButton {
        visible: root.addable
        iconName: "plus"
        size: Theme.controlHeight
        iconSize: 15
        tip: qsTr("新标签")
        onClicked: root.addRequested()
    }
}
