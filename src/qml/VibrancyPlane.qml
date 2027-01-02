// VibrancyPlane: AppWindow's opaque content plane beside a full-height translucent sidebar (vibrancy: the desktop
// shows through the sidebar, blurred by the compositor). Its left edge and the divider's position are snapped to
// device pixels, so a fractional scale (1.6, 1.7) never leaves a half-covered column at the joint, and the plane
// reaches under the divider, so nothing between the glass and the content is ever see-through. It follows the
// window's rounded corners once the sidebar is gone, and draws the window's hairline outline around itself only
// (never over the glass: Frosted has no outline on the sidebar). AppWindow draws the divider over the sidebar with
// dividerX / dividerWidth / dividerInset.
//   VibrancyPlane { anchors.fill: frame; seam: sideColumn.width; radius: win.cornerRadius; origin: Qt.point(frame.x, frame.y) }
import QtQuick
import QtQuick.Window

Item {
    id: root
    property real seam: 0               // the sidebar column's right edge, in this item's coordinates
    property real radius: 0
    property color fill: Theme.background // AppWindow under a window material: the shell floor (Theme.canvas)
    property bool divider: true         // a divider sits at the seam (the plane starts under it)
    property bool outline: true         // the window's hairline around the plane
    property point origin: Qt.point(0, 0) // this item's position in the window, for device-pixel snapping
    readonly property real dpr: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property real px: 1 / dpr
    readonly property real seamX: Math.max(0, Math.round((seam + origin.x) * dpr) / dpr - origin.x)
    readonly property real dividerWidth: Math.max(1, Math.round(dpr)) / dpr
    readonly property real dividerX: seamX - dividerWidth
    readonly property bool dividerShown: divider && seam > dividerWidth
    // how far the divider keeps off the top and bottom edge while it is inside the corner arcs (collapse)
    readonly property real dividerInset: {
        const r = radius, x = dividerX;
        if (r <= 0 || x >= r)
            return 0;
        const dx = r - Math.max(0, x);
        return Math.ceil((r - Math.sqrt(Math.max(0, r * r - dx * dx))) * dpr + 1) / dpr;
    }
    readonly property real planeX: dividerShown ? dividerX : Math.max(0, seamX - px)

    Item {
        id: fill
        x: root.planeX
        width: root.width - x
        height: root.height
        clip: true
        Rectangle {
            x: -fill.x
            width: root.width
            height: root.height
            radius: root.radius
            color: root.fill
            border.width: root.outline ? 1 : 0
            border.color: Qt.tint(root.fill, Theme.border) // opaque: no see-through hairline
        }
    }
}
