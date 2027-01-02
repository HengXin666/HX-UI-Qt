// Sidebar: the app's left navigation column, airy like a macOS source list: a header (small app mark, name,
// version and two ghost icon buttons: command palette, collapse), a scrolling list of SidebarSection / SidebarItem,
// an optional pinned footer and a footer bar (circular ghost buttons and a SidebarSwitcher capsule). It sits one
// Glass material (Glass.qml): with Theme.translucentSidebar the desktop shows through blurred and tinted, by the
// compositor (AppWindow backdropBlur) or by sampling the wallpaper; `floating: true` makes it an inset rounded
// glass pane with a rim and a soft shadow over the opaque content plane (macOS 26), else a full-height column.
//   Sidebar {
//       appName: "HX Proxy"; appVersion: "v0.4.0"; appIcon: "qrc:/icon.png"   // appIconRound: false keeps a square icon
//       SidebarSection { text: "进行中"; count: 1 }
//       SidebarItem { text: "节点"; iconName: "globe"; selected: page === 0; onClicked: page = 0 }
//       SidebarItem { text: "会话"; subtitle: "hx-proxy"; subtitleIcon: "folder"; status: "success" }
//       footer: [ SidebarItem { text: "设置"; iconName: "settings" } ]
//       footerBar: [ TitleBarButton { iconName: "settings"; variant: "ghost" }, SidebarSwitcher { ... } ]
//   }
// In an AppWindow the window gives it `window` (header buttons call openCommandPalette() / toggleSidebar();
// headerButtons: false hides them) and the window's corner radius. `collapsed` hides it; its width stays
// `expandedWidth`. In an AppWindow with sidebarMotion "reflow" (default) the window animates the column and moves
// the sidebar with it (`managed`); otherwise the sidebar slides itself out on render-thread Animators while
// whoever lays it out reserves `collapsed ? 0 : width` once. `divider: true` adds a 1 px Theme.sidebarDivider line
// on the right edge (with vibrancy AppWindow draws it, opaque, at the seam). `paletteIcon` names the header's command palette icon (e.g. "search"); `footer` takes a
// SidebarUserRow (avatar, name, chip, bell) for an account footer. While an AppWindow animates a full-height
// sidebar (cornerClip), the glass stays put at the window's rounded edge and the sliding rows and divider are
// kept out of the window's corner arcs, so no straight edge is ever drawn over the rounded corner.
// Theme.lensFx (liquid material): a new selection flies from the old row to the new one as a glass lens (GlassLens,
// Theme.springBouncy) that bends the rows under it; at rest the selected row draws its own fill (exact, crisp).
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Rectangle {
    id: root
    property string appName: Qt.application.displayName || Qt.application.name
    property string appVersion: Qt.application.version ? "v" + Qt.application.version : ""
    property url appIcon: ""
    property bool appIconRound: true // false: the icon is already a rounded square (no circle crop)
    property int expandedWidth: Theme.sidebarWidth
    property bool collapsed: false
    property bool managed: false // set by AppWindow: the window moves the sidebar, no own slide
    property bool divider: false
    property bool windowDivider: false // set by AppWindow under vibrancy: the window draws the divider at the seam
    property int cornerRadius: 0 // set by AppWindow
    property var window: null // set by AppWindow: the header buttons act on it
    property bool headerButtons: true
    property string paletteIcon: "command"
    // floating: an inset rounded glass pane over the content plane (macOS 26); AppWindow insets it by `inset`
    property bool floating: false
    property int inset: Theme.space2 + 2
    property bool compositorBlur: false // set by AppWindow: the compositor blurs the desktop behind us
    property bool interacting: false // set by AppWindow during a system move / resize: the glass goes opaque
    property string wallpaper: HxWallpaper.path // set by AppWindow when it shows a demo desktop
    property rect wallpaperRect: Qt.rect(0, 0, 0, 0)
    readonly property alias material: glass
    property bool showAppName: true
    // set by AppWindow while the column animates: keep rows and divider out of the window's rounded corners
    property bool cornerClip: false
    readonly property bool pinGlass: managed && !floating // the window moves us; the glass stays at its edge
    readonly property int headerHeight: Theme.titleBarHeight + Theme.space2 // = TitleBar's height
    default property alias items: list.data
    property alias footer: foot.data
    property alias headerExtra: headerRow.data
    property alias footerBar: footBar.data
    signal headerClicked()
    // the selected SidebarItem (set by the rows) and whether the sliding glass lens draws the selection
    property Item hxSelected: null
    readonly property bool hxLensOn: Theme.lensFx
    property bool hxLensSliding: false // the lens is flying between rows (the new row's own fill waits)
    property Item hxLastSel: null
    function hxRowRect(r) { const o = r.mapToItem(list, 0, 0); return Qt.rect(Math.round(o.x), Math.round(o.y), r.width, r.height); }
    onHxSelectedChanged: {
        const from = hxLastSel, to = hxSelected;
        if (to === null)
            return; // between the old row's deselect and the new row's select
        hxLastSel = to;
        if (!hxLensOn || from === null || from === to || !from.visible || Theme.durBase === 0)
            return;
        const a = hxRowRect(from);
        lensX.snap(a.x); lensY.snap(a.y); lensW.snap(a.width); lensH.snap(a.height);
        hxLensSliding = true;
        Qt.callLater(() => { // after the layout settled (a group may just have opened)
            if (hxSelected !== to)
                return;
            const b = hxRowRect(to);
            lensX.target = b.x; lensY.target = b.y; lensW.target = b.width; lensH.target = b.height;
            if (!lensY.running)
                hxLensSliding = false; // same row height and place: nothing to fly
        });
    }
    SpringValue { id: lensY; preset: Theme.springBouncy; onRunningChanged: if (!running) root.hxLensSliding = false }
    SpringValue { id: lensX; preset: Theme.springBouncy }
    SpringValue { id: lensW; preset: Theme.springBouncy }
    SpringValue { id: lensH; preset: Theme.springBouncy }

    implicitWidth: expandedWidth
    width: expandedWidth
    height: parent ? parent.height : implicitHeight
    color: "transparent"

    // SidebarItem calls this when it becomes selected: scroll the list so the row is in view (no animation frames)
    function hxSidebarReveal(item) {
        Qt.callLater(() => {
            if (!item || flick.height <= 0)
                return;
            const y = item.mapToItem(list, 0, 0).y;
            if (y >= flick.contentY && y + item.height <= flick.contentY + flick.height)
                return;
            const maxY = Math.max(0, flick.contentHeight - flick.height);
            flick.contentY = Math.max(0, Math.min(maxY, y - flick.height / 3));
        });
    }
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

    // the material: Glass (compositor blur, wallpaper vibrancy or an opaque tint; see Glass.qml)
    Glass {
        id: glass
        x: root.pinGlass ? -root.x : 0 // full-height column: drawn at the window's edge, only the rows slide
        width: parent.width
        height: parent.height
        radius: root.floating ? Theme.radius2xl + 2 : root.cornerRadius
        roundRight: root.floating
        floating: root.floating
        rim: root.floating
        compositorBlur: root.compositorBlur
        interacting: root.interacting
        wallpaper: root.wallpaper
        wallpaperRect: root.wallpaperRect
    }
    // rows and divider: during a collapse clipped above and below the corner radius (the corner arcs of the window)
    Item {
        id: body
        readonly property real cut: root.cornerClip ? root.cornerRadius + 1 : 0
        y: cut
        width: parent.width
        height: parent.height - 2 * cut
        clip: root.cornerClip
        Rectangle { visible: root.divider && !root.windowDivider; anchors.right: parent.right; y: -body.cut; width: 1; height: root.height; color: Theme.sidebarDivider }

        ColumnLayout {
            y: -body.cut
            width: parent.width - (root.divider ? 1 : 0)
            height: root.height
            spacing: 0

            // as tall as the title bar, so the first row lines up with the content's title
            RowLayout {
                id: headerRow
                Layout.fillWidth: true
                Layout.preferredHeight: root.headerHeight - (root.floating ? root.inset : 0)
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space3
                spacing: Theme.space2
                Avatar {
                    visible: root.showAppName
                    size: 22
                    round: root.appIconRound
                    source: root.appIcon
                    name: root.appName
                    Ripple { id: markRip; anchors.fill: parent; anchors.margins: -3; radius: Theme.radiusMd }
                    MouseArea { anchors.fill: parent; cursorShape: Theme.clickCursor; onPressed: m => markRip.press(m.x + 3, m.y + 3); onReleased: markRip.release(); onCanceled: markRip.release(); onClicked: root.headerClicked() }
                }
                Text {
                    visible: root.showAppName
                    text: root.appName
                    color: Theme.glassLabel
                    font.pixelSize: Theme.fontLarge
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    visible: root.showAppName && text.length > 0
                    text: root.appVersion
                    color: Theme.glassLabelFaint
                    font.pixelSize: Theme.fontCaption
                    font.features: { "tnum": 1 }
                }
                Item { visible: !root.showAppName; Layout.fillWidth: true }
                IconButton {
                    visible: root.headerButtons && root.window !== null && !!root.window.commandPalette
                    iconName: root.paletteIcon
                    size: Theme.controlHeightSm
                    iconSize: Theme.sidebarIconSize
                    tip: qsTr("命令面板 (Ctrl+K)")
                    onClicked: root.window.openCommandPalette()
                }
                IconButton {
                    visible: root.headerButtons && root.window !== null
                    iconName: "panel-left"
                    size: Theme.controlHeightSm
                    iconSize: Theme.sidebarIconSize
                    tip: qsTr("收起侧栏")
                    onClicked: root.window.toggleSidebar()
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
                    x: Theme.sidebarRowMargin
                    width: flick.width - 2 * Theme.sidebarRowMargin
                    spacing: Theme.sidebarRowGap
                }
                // the selection lens: only in flight from the old row to the new one, in list coordinates (it scrolls
                // with the rows); at rest the selected row draws its own fill, so it is always exactly on the row
                GlassLens {
                    id: sideLens
                    objectName: "sidebarLens"
                    z: -1 // under the rows: labels are never re-drawn through the glass (no doubled text)
                    visible: root.hxLensSliding || opacity > 0
                    opacity: root.hxLensSliding ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    source: null // a glass bead (tint + lit rim) in flight; the rows draw themselves above it
                    x: list.x + lensX.value
                    y: list.y + lensY.value
                    width: lensW.value
                    height: lensH.value
                    radius: Theme.radiusSm
                    magnification: 1
                    dispersion: 0 // no colour split over the labels: text under the lens stays one crisp copy
                    refraction: 4
                    tint: Theme.glassSelected
                }
            }
            ColumnLayout {
                id: foot
                visible: children.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: Theme.sidebarRowMargin
                Layout.rightMargin: Theme.sidebarRowMargin
                Layout.bottomMargin: footBar.visible ? 0 : Theme.space1
                Layout.topMargin: Theme.space1
                spacing: 2
            }
            // circular ghost buttons and a capsule, spread like a macOS source list's bottom row
            RowLayout {
                id: footBar
                visible: children.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.controlHeightLg + Theme.space4
                Layout.leftMargin: Theme.space3
                Layout.rightMargin: Theme.space3
                spacing: Theme.space2
            }
        }
    }
}
