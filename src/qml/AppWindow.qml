// AppWindow: frameless application window in the Studio look: rounded frame with a soft shadow when
// not maximized, a Sidebar on the left (full height), a TitleBar over the content, edge resizing through
// startSystemResize (KWin on Wayland and X11 window managers support it), and a built-in Toaster.
//   AppWindow {
//       width: 1160; height: 740; titleText: "..."
//       sidebar: Sidebar { SidebarItem { ... } }
//       titleActions: [ IconButton { iconName: "info" } ]
//       Page { anchors.fill: parent; ... }          // content fills the area under the title bar
//   }
//   window.toast("已保存", "success")   window.toast("已删除", "info", 6000, "撤销", () => undo())
// toastPosition: "bottom" (default) | "top" for the built-in Toaster.
// closeHides: the close button hides the window (tray apps); otherwise it closes.
// The shadow is a blurred copy of one plain rectangle, so it re-renders only on resize.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Effects
import QtQuick.Layouts

B.ApplicationWindow {
    id: win
    property Item sidebar: null
    property string titleText: ""
    property alias titleActions: titleBar.actions
    property alias titleLeading: titleBar.leading
    property bool shadow: true
    property bool closeHides: false
    property bool showTitleBar: true
    property alias toastPosition: toaster.position
    default property alias content: body.data

    readonly property bool maximized: visibility === Window.Maximized || visibility === Window.FullScreen
    readonly property int frameMargin: maximized || !shadow ? 0 : 14
    readonly property int cornerRadius: maximized ? 0 : Theme.radiusXl + 2
    readonly property int resizeGrip: 6

    function toggleMaximized() { if (maximized) showNormal(); else showMaximized(); }
    function toast(text, kind, ms, actionText, action) { toaster.show(text, kind, ms, actionText, action); }
    function clearToasts() { toaster.clear(); }

    width: 1160
    height: 740
    minimumWidth: 720
    minimumHeight: 480
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    font.family: Theme.fontSans
    font.pixelSize: Theme.fontBody
    palette.window: Theme.background
    palette.windowText: Theme.foreground
    palette.base: Theme.card
    palette.text: Theme.foreground
    palette.button: Theme.secondary
    palette.buttonText: Theme.foreground
    palette.highlight: Theme.brand
    palette.highlightedText: Theme.brandForeground
    palette.placeholderText: Theme.textFaint

    onClosing: close => {
        if (closeHides) { close.accepted = false; hide(); }
    }

    // ---- shadow ----
    Rectangle {
        id: shadowSource
        anchors.fill: frame
        radius: frame.radius
        color: Theme.shadow // only its shape matters: the effect draws the blurred shadow of it
        visible: false
        layer.enabled: win.frameMargin > 0
    }
    MultiEffect {
        anchors.fill: frame
        visible: win.frameMargin > 0
        source: shadowSource
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: Theme.shadow
        shadowBlur: 0.9
        shadowVerticalOffset: 3
        blurMax: 24
    }

    // ---- frame ----
    Rectangle {
        id: frame
        anchors.fill: parent
        anchors.margins: win.frameMargin
        radius: win.cornerRadius
        color: Theme.background
        border.width: win.maximized ? 0 : 1
        border.color: Theme.dark ? Theme.borderStrong : Theme.border

        RowLayout {
            id: row
            anchors.fill: parent
            anchors.margins: frame.border.width
            spacing: 0
            // the sidebar's column: changes once per collapse or expand, the sidebar slides in sideLayer
            Item {
                Layout.fillHeight: true
                Layout.preferredWidth: !win.sidebar || win.sidebar.collapsed === true ? 0 : win.sidebar.width
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0
                TitleBar {
                    id: titleBar
                    visible: win.showTitleBar
                    Layout.fillWidth: true
                    window: win
                    text: win.titleText
                }
                Item {
                    id: body
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }
        // over the content, clipped to the frame so the slide never paints into the shadow margin
        Item {
            id: sideLayer
            x: row.x
            y: row.y
            width: win.sidebar ? win.sidebar.width : 0
            height: row.height
            clip: true
            visible: win.sidebar !== null
            children: win.sidebar ? [win.sidebar] : []
        }
        Toaster { id: toaster }
    }
    Binding {
        target: win.sidebar
        property: "cornerRadius"
        value: Math.max(0, win.cornerRadius - 1)
        when: win.sidebar !== null && win.sidebar.cornerRadius !== undefined
    }

    // ---- edge resize (only when not maximized) ----
    component Edge: MouseArea {
        property int edges
        enabled: !win.maximized
        visible: enabled
        acceptedButtons: Qt.LeftButton
        onPressed: win.startSystemResize(edges)
    }
    readonly property int g: frameMargin + resizeGrip
    Edge { edges: Qt.LeftEdge; x: 0; y: win.g; width: win.g; height: parent.height - 2 * win.g; cursorShape: Qt.SizeHorCursor }
    Edge { edges: Qt.RightEdge; x: parent.width - win.g; y: win.g; width: win.g; height: parent.height - 2 * win.g; cursorShape: Qt.SizeHorCursor }
    Edge { edges: Qt.TopEdge; x: win.g; y: 0; width: parent.width - 2 * win.g; height: win.frameMargin + 4; cursorShape: Qt.SizeVerCursor }
    Edge { edges: Qt.BottomEdge; x: win.g; y: parent.height - win.g; width: parent.width - 2 * win.g; height: win.g; cursorShape: Qt.SizeVerCursor }
    Edge { edges: Qt.LeftEdge | Qt.TopEdge; width: win.g; height: win.g; cursorShape: Qt.SizeFDiagCursor }
    Edge { edges: Qt.RightEdge | Qt.BottomEdge; x: parent.width - win.g; y: parent.height - win.g; width: win.g; height: win.g; cursorShape: Qt.SizeFDiagCursor }
    Edge { edges: Qt.RightEdge | Qt.TopEdge; x: parent.width - win.g; width: win.g; height: win.g; cursorShape: Qt.SizeBDiagCursor }
    Edge { edges: Qt.LeftEdge | Qt.BottomEdge; y: parent.height - win.g; width: win.g; height: win.g; cursorShape: Qt.SizeBDiagCursor }
}
