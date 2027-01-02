// MediaTopBar: a player's title row over video: back button, title with a dimmer subtitle, host actions and
// minimal window buttons. Dragging it moves the window, a double-click maximizes. Put a top MediaScrim behind it.
//   MediaTopBar { window: win; title: "魔法少女テスト · 第 1 話"; subtitle: "はじまりの朝"
//                 onBackRequested: player.leave(); GlyphButton { iconName: "captions"; size: 18 } }
// Children become actions before the window buttons; showWindowButtons: false in fullscreen. 44 px high.
import QtQuick
import QtQuick.Layouts

Item {
    id: bar
    required property var window
    property string title: ""
    property string subtitle: ""
    property bool showBack: true
    property bool showWindowButtons: true
    property string backTip: "返回"
    default property alias actions: actionRow.data
    readonly property bool maximized: window && (window.visibility === Window.Maximized || window.visibility === Window.FullScreen)
    signal backRequested()

    implicitHeight: 44

    DragHandler {
        target: null
        grabPermissions: PointerHandler.TakeOverForbidden
        onActiveChanged: if (active && bar.window) (bar.window.hxSystemMove ? bar.window.hxSystemMove() : bar.window.startSystemMove())
    }
    TapHandler {
        acceptedButtons: Qt.LeftButton
        onDoubleTapped: { if (bar.maximized) bar.window.showNormal(); else bar.window.showMaximized(); }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.space2
        anchors.rightMargin: Theme.space2
        spacing: Theme.space1
        GlyphButton {
            visible: bar.showBack
            iconName: "arrow-left"
            size: 18
            color: Theme.mediaInk
            tip: bar.backTip
            onClicked: bar.backRequested()
        }
        Text {
            Layout.leftMargin: Theme.space1
            Layout.maximumWidth: Math.max(80, bar.width * 0.6)
            text: bar.title
            color: Theme.mediaInk
            font.pixelSize: Theme.fontLarge
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        Text {
            Layout.leftMargin: Theme.space2
            Layout.fillWidth: true
            visible: bar.subtitle.length > 0
            text: bar.subtitle
            color: Theme.mediaInkMuted
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideRight
        }
        Item { Layout.fillWidth: true; visible: bar.subtitle.length === 0 }
        Row { id: actionRow; spacing: Theme.space1; Layout.alignment: Qt.AlignVCenter }
        Row {
            visible: bar.showWindowButtons
            Layout.leftMargin: Theme.space2
            spacing: 0
            GlyphButton { iconName: "minus"; size: 16; color: Theme.mediaInk; focusPolicy: Qt.NoFocus; Accessible.name: "最小化"; onClicked: bar.window.showMinimized() }
            GlyphButton {
                iconName: bar.maximized ? "copy" : "square"
                size: 14
                color: Theme.mediaInk
                focusPolicy: Qt.NoFocus
                Accessible.name: bar.maximized ? "还原" : "最大化"
                onClicked: { if (bar.maximized) bar.window.showNormal(); else bar.window.showMaximized(); }
            }
            GlyphButton { iconName: "x"; size: 17; color: Theme.mediaInk; focusPolicy: Qt.NoFocus; Accessible.name: "关闭"; onClicked: bar.window.close() }
        }
    }
}
