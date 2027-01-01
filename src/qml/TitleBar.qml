// TitleBar: minimal title bar for a frameless window: leading items, a breadcrumb (or plain text), a few actions
// and the window buttons. Drag to move (startSystemMove, works on KDE Wayland and X11), double-click to maximize.
//   TitleBar { window: win; crumbs: ["组件", "按钮"]; IconButton { iconName: "info" } }
//   TitleBar { window: win; text: "华鸟风月 · 幽闭卫星" }
//   TitleBar { window: win; text: "对话"; subtitle: "一般对话" }      // title + muted subtitle inline
//   TitleBar { window: win; text: "对话"; TitleBarButton { iconName: "pin" } } // 36 px grey circle actions
//   TitleBar { window: win; text: "React 小游戏"; titleSize: Theme.fontSmall; chip: "ubuntu"; chipIcon: "server" }
// chip: a small accent-tinted tag after the title (an icon + short text), e.g. the machine a session runs on.
// Theme.material "liquid" sets the actions and the window buttons each on a LiquidGlass capsule (LiquidSurface).
// Children become actions before the window buttons. AppWindow includes one already (titleCrumbs, titleActions).
// The last crumb is the current place (primary ink), earlier ones are weak; no separators or frames.
import QtQuick
import QtQuick.Layouts

Item {
    id: bar
    required property var window
    property string text: ""
    property var crumbs: []
    property string subtitle: ""
    property int titleSize: Theme.fontLarge
    property string chip: ""
    property string chipIcon: ""
    property bool showSidebarToggle: false // AppWindow: the sidebar is collapsed, offer to bring it back
    property bool showMinimize: true
    property bool showMaximize: true
    property bool showClose: true
    // moves the title, chip and actions down inside the bar (Open Vetta centres them 30 px down a 52 px bar)
    property int contentTopMargin: 0
    default property alias actions: actionRow.data
    property alias leading: leadRow.data
    readonly property real pad: actionGlass.liquid ? Theme.space1 : 0 // room inside a liquid capsule
    readonly property bool maximized: window && (window.visibility === Window.Maximized || window.visibility === Window.FullScreen)
    signal closeRequested()
    signal sidebarToggleRequested()

    implicitHeight: Theme.titleBarHeight + Theme.space2 // = Sidebar.headerHeight

    function toggleMaximized() {
        if (maximized) window.showNormal(); else window.showMaximized();
    }

    DragHandler {
        target: null
        grabPermissions: PointerHandler.TakeOverForbidden
        onActiveChanged: if (active) bar.window.startSystemMove()
    }
    TapHandler {
        acceptedButtons: Qt.LeftButton
        onDoubleTapped: bar.toggleMaximized()
    }

    // quiet round ghosts: they sit in the chrome like the actions, brighten on hover (close turns danger)
    component WindowButton: IconButton {
        size: Theme.controlHeight
        iconSize: 14
        round: true
        focusPolicy: Qt.NoFocus
        opacity: hovered ? 1 : 0.55
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.topMargin: bar.contentTopMargin
        anchors.leftMargin: Theme.space3
        anchors.rightMargin: Theme.space3
        spacing: Theme.space1
        IconButton {
            visible: bar.showSidebarToggle
            iconName: "panel-left"
            size: Theme.controlHeight
            iconSize: 17
            tip: qsTr("展开侧栏")
            onClicked: bar.sidebarToggleRequested()
        }
        Row { id: leadRow; spacing: 2; Layout.alignment: Qt.AlignVCenter }
        // breadcrumb: weak parents, the current place in primary ink
        Row {
            Layout.leftMargin: leadRow.children.length > 0 ? Theme.space1 : Theme.space2
            Layout.alignment: Qt.AlignVCenter
            spacing: Theme.space2
            clip: true
            visible: bar.crumbs.length > 0
            Repeater {
                model: bar.crumbs
                delegate: Row {
                    required property var modelData
                    required property int index
                    spacing: Theme.space2
                    Text {
                        visible: index > 0
                        text: "/"
                        color: Theme.textFaint
                        font.pixelSize: Theme.fontSmall
                    }
                    Text {
                        text: modelData
                        color: index === bar.crumbs.length - 1 ? Theme.textPrimary : Theme.textSecondary
                        font.pixelSize: index === bar.crumbs.length - 1 ? Theme.fontLarge : Theme.fontBody
                        font.weight: index === bar.crumbs.length - 1 ? Font.DemiBold : Font.Normal
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    }
                }
            }
        }
        Text {
            visible: bar.crumbs.length === 0
            Layout.leftMargin: leadRow.children.length > 0 ? Theme.space1 : Theme.space2
            Layout.maximumWidth: bar.width / 2
            text: bar.text
            color: Theme.textPrimary
            font.pixelSize: bar.titleSize
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            opacity: text.length ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durBase } }
        }
        Rectangle {
            visible: bar.chip !== ""
            Layout.leftMargin: Theme.space2
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: 20
            implicitWidth: chipRow.implicitWidth + 2 * Theme.space1 + 2
            radius: Theme.radiusSm
            color: Theme.accentSoft
            Row {
                id: chipRow
                anchors.centerIn: parent
                spacing: 4
                Icon {
                    visible: bar.chipIcon !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    name: bar.chipIcon
                    size: 13
                    strokeWidth: 1.6
                    color: Theme.link
                    alignText: chipLabel
                }
                Text { id: chipLabel; anchors.verticalCenter: parent.verticalCenter; text: bar.chip; color: Theme.link; font.pixelSize: Theme.fontCaption }
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space1
            text: bar.subtitle
            color: Theme.textFaint
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideRight
        }
        Item {
            visible: actionRow.visibleChildren.length > 0
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: actionRow.implicitWidth + 2 * bar.pad
            implicitHeight: actionRow.implicitHeight + bar.pad
            LiquidSurface { id: actionGlass; anchors.fill: parent }
            Row { id: actionRow; anchors.centerIn: parent; spacing: Theme.space2 }
        }
        Item { visible: actionRow.children.length > 0; implicitWidth: Theme.space2 }
        Item {
            visible: winRow.visibleChildren.length > 0
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: winRow.implicitWidth + 2 * bar.pad
            implicitHeight: winRow.implicitHeight + bar.pad
            LiquidSurface { anchors.fill: parent }
            Row {
                id: winRow
                anchors.centerIn: parent
                spacing: Theme.space1
                WindowButton { visible: bar.showMinimize; iconName: "minus"; tip: qsTr("最小化"); onClicked: bar.window.showMinimized() }
                WindowButton {
                    visible: bar.showMaximize
                    iconName: bar.maximized ? "copy" : "square"
                    iconSize: 12
                    tip: bar.maximized ? qsTr("还原") : qsTr("最大化")
                    onClicked: bar.toggleMaximized()
                }
                WindowButton {
                    visible: bar.showClose
                    iconName: "x"
                    iconSize: 15
                    kind: "danger"
                    tip: qsTr("关闭")
                    onClicked: { bar.closeRequested(); bar.window.close(); }
                }
            }
        }
    }
}
