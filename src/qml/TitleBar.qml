// TitleBar: custom title bar for a frameless window: drag to move (startSystemMove, works on KDE Wayland
// and X11), double-click to maximize, minimize / maximize / close buttons on the right.
//   TitleBar { window: win; text: "華鳥風月 · 幽閉サテライト"; IconButton { iconName: "info" } }
// Children become extra buttons before the window buttons. AppWindow includes one already.
import QtQuick
import QtQuick.Layouts

Item {
    id: bar
    required property var window
    property string text: ""
    property bool showMinimize: true
    property bool showMaximize: true
    property bool showClose: true
    default property alias actions: actionRow.data
    property alias leading: leadRow.data
    readonly property bool maximized: window && (window.visibility === Window.Maximized || window.visibility === Window.FullScreen)
    signal closeRequested()

    implicitHeight: 44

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

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.space4
        anchors.rightMargin: Theme.space2
        spacing: 4
        Row { id: leadRow; spacing: 6; Layout.alignment: Qt.AlignVCenter }
        Text {
            Layout.fillWidth: true
            text: bar.text
            color: Theme.textFaint
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideRight
            opacity: text.length ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durBase } }
        }
        Row { id: actionRow; spacing: 2; Layout.alignment: Qt.AlignVCenter }
        Rectangle {
            visible: actionRow.children.length > 0
            implicitWidth: 1; implicitHeight: 16
            color: Theme.border
            Layout.leftMargin: 4
            Layout.rightMargin: 4
        }
        IconButton { visible: bar.showMinimize; iconName: "minus"; iconSize: 15; tip: qsTr("最小化"); focusPolicy: Qt.NoFocus; onClicked: bar.window.showMinimized() }
        IconButton {
            visible: bar.showMaximize
            iconName: bar.maximized ? "copy" : "square"
            iconSize: 13
            tip: bar.maximized ? qsTr("还原") : qsTr("最大化")
            focusPolicy: Qt.NoFocus
            onClicked: bar.toggleMaximized()
        }
        IconButton {
            visible: bar.showClose
            iconName: "x"
            iconSize: 16
            kind: "danger"
            tip: qsTr("关闭")
            focusPolicy: Qt.NoFocus
            onClicked: { bar.closeRequested(); bar.window.close(); }
        }
    }
}
