// WorkbenchTabs: the tab strip at the top of a Workbench ("Files | Git | Browser"): a small icon, the title and a
// close × per tab, the current tab on a soft rounded fill, and an optional + at the end. Workbench shows one when
// its `tabs` is set; it also works alone.
//   WorkbenchTabs {
//       tabs: [ { title: "文件", icon: "folder" }, { title: "Git", icon: "git-branch", closable: true } ]
//       currentIndex: cur; onActivated: i => cur = i; onCloseRequested: i => drop(i); addable: true
//   }
//   WorkbenchTabs { attached: true; y: panel.y - height }   // the current tab opens into a Theme.card panel
// Tab keys: title, icon (Lucide), closable (default true), count (a small accent count after the title, > 0). Signals: activated(i), closeRequested(i), addRequested().
// Theme.material "liquid" sets a free-standing strip (not attached) on a LiquidGlass capsule (LiquidSurface).
// Keyboard: Tab focuses a tab, Space / Enter activates it, Delete closes it, Left / Right move between tabs.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

RowLayout {
    id: root
    property var tabs: []
    property int currentIndex: 0
    property bool addable: false
    // attached: the current tab wears the panel's card fill and border and opens into the panel below it (a folder
    // tab, as Open Vetta's inspector); put the strip's bottom edge on the panel's top edge
    property bool attached: false
    signal activated(int index)
    signal closeRequested(int index)
    property var contextMenu: null // per tab on a right click / Menu key; contextIndex is the tab it opened on
    property int contextIndex: -1
    signal addRequested()

    spacing: 2
    implicitHeight: Theme.controlHeight

    Flickable {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.controlHeight
        contentWidth: strip.implicitWidth
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        LiquidSurface { visible: !root.attached; width: strip.width; height: strip.height }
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
                    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: if (tab.closable) root.closeRequested(tab.index) } // middle-click closes
                    ContextMenuArea { anchors.fill: parent; menu: root.contextMenu; onOpening: { root.contextIndex = tab.index; root.activated(tab.index); } }
                    Keys.onLeftPressed: if (index > 0) { rep.itemAt(index - 1).forceActiveFocus(Qt.TabFocusReason); root.activated(index - 1); }
                    Keys.onRightPressed: if (index < rep.count - 1) { rep.itemAt(index + 1).forceActiveFocus(Qt.TabFocusReason); root.activated(index + 1); }
                    background: Rectangle {
                        radius: Theme.radiusMd
                        color: tab.current ? (root.attached ? Theme.card : Theme.selected) : tab.hovered ? Theme.hover : "transparent"
                        border.width: tab.current && root.attached ? 1 : 0
                        border.color: Theme.border
                        // attached: square the bottom and drop the bottom border so the tab runs into the panel
                        Rectangle {
                            visible: tab.current && root.attached
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: -1
                                      leftMargin: 1; rightMargin: 1 }
                            height: Theme.radiusMd + 1
                            color: Theme.card
                        }
                        Rectangle {
                            visible: tab.current && root.attached
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: -1 }
                            height: Theme.radiusMd
                            color: "transparent"
                            border.width: 0
                            Rectangle { width: 1; height: parent.height; color: Theme.border }
                            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.border }
                        }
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
                            alignText: tabLabel
                        }
                        Text {
                            id: tabLabel
                            anchors.verticalCenter: parent.verticalCenter
                            text: tab.modelData.title
                            color: tab.current || tab.hovered ? Theme.textPrimary : Theme.textSecondary
                            font.pixelSize: Theme.fontSmall
                            font.weight: tab.current ? Font.Medium : Font.Normal
                            Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        }
                        Rectangle {
                            visible: (tab.modelData.count || 0) > 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(16, countText.implicitWidth + 8); height: 16; radius: 8
                            color: Theme.brandSoft
                            Text {
                                id: countText
                                anchors.centerIn: parent
                                text: tab.modelData.count || ""
                                color: Theme.brand
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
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
