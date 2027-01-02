// AppWindow: frameless application window: rounded frame with a soft shadow when not maximized, a Sidebar on
// the left (full height), a minimal TitleBar over the content, an optional Workbench on the right that slides in,
// edge resizing through startSystemResize, a built-in Toaster and a Ctrl+K hook for a command palette. closeHides: close hides.
//   AppWindow {
//       width: 1160; height: 740
//       titleCrumbs: ["组件", "按钮"]                 // or titleText: "..."
//       sidebar: Sidebar { SidebarItem { ... } }
//       titleActions: [ IconButton { iconName: "info" } ]
//       workbench: Workbench { title: "检查器"; ... }  // workbenchOpen toggles it (width animates, content reflows)
//       commandPalette: myPalette                      // Ctrl+K calls its open(); commandPaletteRequested() fires too
//       Page { anchors.fill: parent; ... }            // content fills the area under the title bar
//   }
//   window.toast("已保存", "success")   window.toast("已删除", "info", 6000, "撤销", () => undo())
// sidebarMotion: "reflow" (default: the sidebar column's width animates and the content follows it) | "overlay"
// (the content resizes once, the sidebar slides over it on render-thread animators; for heavy content).
// Vibrancy: Theme.translucentSidebar with backdropBlur leaves the sidebar's part of the window unpainted under its
// translucent fill and asks the compositor (KWin, through KF6 KWindowEffects when HxUi was built with it) to blur
// the desktop behind that rounded region, following collapse and resize. backdropBlur (default on): on = blurred
// translucent (compositor blur when HxBackdropBlur.available, HXUI_FORCE_BLUR=1 for one that blurs anyway; else the
// Glass samples the wallpaper), off = opaque tint. The window is never left unpainted without a real blur.
// How see-through the sidebar is comes from the theme (glassOpacity, material): Vetta is faithful and ~96 % opaque,
// the Frosted and Liquid Glass presets let the blur show. Call hxui::prepareTranslucency() in main() too. The joint
// between the glass and the content (VibrancyPlane + divider) is opaque and snapped to device pixels.
// Sidebar.floating: the sidebar is an inset rounded glass pane over the opaque content plane (macOS 26); with
// vibrancy only the pane is left unpainted for the compositor. Without compositor blur the sidebar's Glass samples
// the desktop wallpaper (HxWallpaper). demoWallpaper: an image painted as the desktop around a non-maximized window
// (labelled as a demo; screenshots), which the Glass samples instead. A collapsed Sidebar: expand button in the title bar.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Effects
import QtQuick.Layouts

B.ApplicationWindow {
    id: win
    property Item sidebar: null
    property Item workbench: null
    property bool workbenchOpen: false
    property var commandPalette: null
    property string sidebarMotion: "reflow"
    property string titleText: ""
    property bool backdropBlur: true
    property string demoWallpaper: ""
    readonly property bool demoDesktop: demoWallpaper !== "" && !maximized
    readonly property bool sidebarFloating: sidebar !== null && sidebar.floating === true
    readonly property int sidebarInset: sidebarFloating ? sidebar.inset : 0
    readonly property bool vibrancy: Theme.translucentSidebar && backdropBlur && blur.available
    property alias titleSubtitle: titleBar.subtitle
    property alias titleSize: titleBar.titleSize // e.g. Theme.fontSmall for a compact 13 px title
    property alias titleChip: titleBar.chip
    property alias titleChipIcon: titleBar.chipIcon
    property alias titleCrumbs: titleBar.crumbs
    property alias titleActions: titleBar.actions
    property alias titleTopMargin: titleBar.contentTopMargin // TitleBar.contentTopMargin
    property alias titleLeading: titleBar.leading
    property bool shadow: true
    property bool closeHides: false
    property bool showTitleBar: true
    property alias toastPosition: toaster.position
    property alias toastPlacement: toaster.placement // bottom | top | bottom-right | top-right | ... | right | left (see Toaster)
    property bool pointerCursors: false // true turns Theme.pointerCursors on: clickable controls show the pointing hand
    Binding { target: Theme; property: "pointerCursors"; value: true; when: win.pointerCursors }
    default property alias content: body.data
    // the content plane, which LiquidSurface controls floating over it (toasts, command palette) refract
    readonly property Item liquidBackdrop: body
    signal commandPaletteRequested()
    readonly property bool maximized: visibility === Window.Maximized || visibility === Window.FullScreen
    readonly property int frameMargin: maximized || !shadow ? 0 : demoDesktop ? 44 : 14
    readonly property int cornerRadius: maximized ? 0 : Theme.radius2xl
    readonly property int resizeGrip: 6
    readonly property bool sidebarShown: sidebar !== null && sidebar.collapsed !== true
    readonly property bool reflow: sidebarMotion !== "overlay"

    function toggleMaximized() { if (maximized) showNormal(); else showMaximized(); }
    function toast(text, kind, ms, actionText, action) { toaster.show(text, kind, ms, actionText, action); }
    function clearToasts() { toaster.clear(); }
    function toggleSidebar() { if (sidebar) sidebar.collapsed = !sidebar.collapsed; }
    function toggleWorkbench() { workbenchOpen = !workbenchOpen; }
    function openCommandPalette() {
        commandPaletteRequested();
        if (commandPalette && typeof commandPalette.open === "function")
            commandPalette.open();
    }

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
    Shortcut { sequences: ["Ctrl+K"]; context: Qt.WindowShortcut; onActivated: win.openCommandPalette() }

    // ---- demo desktop (screenshots): the wallpaper the sidebar's glass samples, honestly labelled ----
    Image {
        anchors.fill: parent
        visible: win.demoDesktop
        source: win.demoDesktop ? win.demoWallpaper : ""
        fillMode: Image.PreserveAspectCrop
        Text { anchors { right: parent.right; bottom: parent.bottom; margins: Theme.space3 } text: qsTr("演示壁纸"); color: Theme.mediaInkMuted; font.pixelSize: Theme.fontCaption }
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
        // translucent sidebar: only the main area is painted (mainFill), the sidebar's own fill is translucent
        color: win.vibrancy ? "transparent" : Theme.background
        // vibrancy with a floating pane: the content plane everywhere but the pane (an even-odd hole)
        ContentPlane {
            anchors.fill: parent
            visible: win.vibrancy && win.sidebarFloating
            radius: win.cornerRadius
            hole: Qt.rect(blur.rect.x - frame.x, blur.rect.y - frame.y, blur.rect.width, blur.rect.height)
            holeRadius: blur.radius
        }
        // with vibrancy the plane draws the outline, so none is drawn over the glass
        border.width: win.maximized || win.vibrancy ? 0 : 1
        border.color: Theme.border

        // vibrancy, full-height sidebar: the opaque content plane right of the column (snapped to device pixels,
        // reaching under the divider), the window's rounded corners followed at every frame of a collapse
        VibrancyPlane {
            id: plane
            anchors.fill: parent
            visible: win.vibrancy && !win.sidebarFloating
            seam: row.x + sideColumn.width
            radius: win.cornerRadius
            origin: Qt.point(frame.x, frame.y)
            divider: win.sidebar !== null && win.sidebar.divider === true
            outline: !win.maximized
        }
        RowLayout {
            id: row
            anchors.fill: parent
            anchors.margins: frame.border.width
            spacing: 0
            // the sidebar's column: animates in reflow mode; in overlay mode it changes once per toggle
            Item {
                id: sideColumn
                Layout.fillHeight: true
                property real w: win.sidebarShown ? win.sidebar.width + 2 * win.sidebarInset : 0
                Layout.preferredWidth: w
                Behavior on w {
                    enabled: win.reflow
                    NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                }
            }
            // the title bar spans the content and the workbench, so the window buttons stay at the window's edge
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
                    showSidebarToggle: win.sidebar !== null && win.sidebar.headerButtons === true && !win.sidebarShown
                    onSidebarToggleRequested: win.toggleSidebar()
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0
                    Item {
                        id: body
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                    // the workbench column: its width animates, the panel inside slides in with its left edge
                    Item {
                        id: benchColumn
                        readonly property int full: win.workbench ? win.workbench.implicitWidth : 0
                        property real w: win.workbench && win.workbenchOpen ? full : 0
                        Layout.preferredWidth: w
                        Layout.fillHeight: true
                        clip: true // (an invisible item would drop out of the RowLayout: the panel hides instead)
                        children: win.workbench ? [win.workbench] : []
                        Behavior on w {
                            NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                        }
                    }
                }
            }
        }
        // over the content, clipped to the frame so the slide never paints into the shadow margin
        Item {
            id: sideLayer
            x: row.x
            y: row.y
            width: plane.visible && win.reflow ? plane.seamX - x : win.reflow ? sideColumn.width : (win.sidebar ? win.sidebar.width + 2 * win.sidebarInset : 0)
            height: row.height
            clip: true
            visible: win.sidebar !== null && (!win.reflow || width > 0)
            children: win.sidebar ? [win.sidebar] : []
        }
        // the divider at the seam, over the glass, opaque and on whole device pixels
        Rectangle {
            visible: plane.visible && plane.dividerShown
            x: plane.dividerX
            y: plane.dividerInset
            width: plane.dividerWidth
            height: frame.height - 2 * plane.dividerInset
            color: Theme.sidebarDivider
        }
        Toaster { id: toaster }
    }
    // the compositor blurs the desktop behind the sidebar's region (no-op without KWindowEffects / blur support)
    HxBackdropBlur {
        id: blur
        window: win
        active: win.vibrancy && win.visible && span > 0
        readonly property real span: win.reflow ? sideColumn.width : (win.sidebarShown ? win.sidebar.width : 0)
        readonly property real inset: win.sidebarInset
        rect: win.sidebarFloating && win.sidebar
              ? Qt.rect(frame.x + row.x + win.sidebar.x, frame.y + row.y + inset, win.sidebar.width, row.height - 2 * inset)
              : Qt.rect(frame.x + row.x, frame.y + row.y, span, row.height)
        radius: win.sidebarFloating ? win.sidebar.material.radius : win.cornerRadius
        roundRight: win.sidebarFloating
    }
    Binding { target: win.sidebar; property: "window"; value: win; when: win.sidebar !== null && win.sidebar.window !== undefined }
    // while the column animates, the sidebar keeps its rows out of the window's corner arcs (its glass stays put)
    Binding { target: win.sidebar; property: "cornerClip"; value: win.reflow && !win.sidebarFloating && win.cornerRadius > 0 && sideColumn.width < win.sidebar.width - 0.5; when: win.sidebar !== null && win.sidebar.cornerClip !== undefined }
    Binding { target: win.sidebar; property: "cornerRadius"; value: Math.max(0, win.cornerRadius - frame.border.width); when: win.sidebar !== null && win.sidebar.cornerRadius !== undefined }
    // reflow: the window moves the sidebar with its column's edge; the sidebar's own slide stays off
    Binding { target: win.sidebar; property: "managed"; value: win.reflow; when: win.sidebar !== null && win.sidebar.managed !== undefined }
    Binding { target: win.sidebar; property: "x"; value: sideColumn.width - (win.sidebar ? win.sidebar.width : 0) - win.sidebarInset; when: win.reflow && win.sidebar !== null }
    Binding { target: win.sidebar; property: "y"; value: win.sidebarInset; when: win.sidebarFloating }
    Binding { target: win.sidebar; property: "height"; value: sideLayer.height - 2 * win.sidebarInset; when: win.sidebarFloating }
    Binding { target: win.sidebar; property: "windowDivider"; value: plane.visible; when: win.sidebar !== null && win.sidebar.windowDivider !== undefined }
    Binding { target: win.sidebar; property: "compositorBlur"; value: win.vibrancy; when: win.sidebar !== null && win.sidebar.compositorBlur !== undefined }
    Binding { target: win.sidebar; property: "interacting"; value: blur.interacting; when: win.sidebar !== null && win.sidebar.interacting !== undefined }
    function hxSystemMove() { blur.interacting = true; startSystemMove(); } // title-bar drag (HxBackdropBlur.interacting)
    Binding { target: win.sidebar; property: "wallpaper"; value: win.demoWallpaper; when: win.demoDesktop && win.sidebar !== null && win.sidebar.wallpaper !== undefined }
    Binding { target: win.sidebar; property: "wallpaper"; value: ""; /* blur off: the opaque tint */ when: !win.backdropBlur && !win.demoDesktop && win.sidebar !== null && win.sidebar.wallpaper !== undefined }
    Binding { target: win.sidebar; property: "wallpaperRect"; value: Qt.rect(0, 0, win.width, win.height); when: win.demoDesktop && win.sidebar !== null }
    Binding { target: win.workbench; property: "x"; value: 0; when: win.workbench !== null }
    Binding { target: win.workbench; property: "cornerRadius"; value: Math.max(0, win.cornerRadius - 1); when: win.workbench !== null && win.workbench.cornerRadius !== undefined }
    Binding { target: win.workbench; property: "visible"; value: benchColumn.width > 0; when: win.workbench !== null }
    Binding { target: win.workbench; property: "width"; value: benchColumn.full; when: win.workbench !== null }
    Binding { target: win.workbench; property: "height"; value: benchColumn.height; when: win.workbench !== null }
    Connections { target: win.workbench; ignoreUnknownSignals: true; function onCloseRequested() { win.workbenchOpen = false; } }

    // ---- edge resize (only when not maximized) ----
    component Edge: MouseArea {
        property int edges
        enabled: !win.maximized
        visible: enabled
        acceptedButtons: Qt.LeftButton
        onPressed: { blur.interacting = true; win.startSystemResize(edges); }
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
