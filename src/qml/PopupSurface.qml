// PopupSurface: the background of floating things (menus, dialogs, toasts): popover fill, strong border
// and a soft blurred shadow. The shadow is a layer effect, rendered once and re-rendered only when the
// surface itself changes size or colour. The software scene graph cannot run layer effects (the surface would
// vanish), so there it is drawn flat.
//   background: PopupSurface { radius: Theme.radiusLg }
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    property real elevation: 1 // 0 = flat, 1 = menu, 2 = dialog
    radius: Theme.radiusLg
    color: Theme.popover
    border.color: Theme.borderStrong
    layer.enabled: elevation > 0 && GraphicsInfo.api !== GraphicsInfo.Software
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Theme.shadow
        shadowBlur: root.elevation > 1 ? 1.0 : 0.6
        shadowVerticalOffset: root.elevation > 1 ? 10 : 4
        blurMax: root.elevation > 1 ? 48 : 24
        autoPaddingEnabled: true
    }
}
