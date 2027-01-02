// ShadowLayers: HX-UI box-shadow layers ({x, y, blur, spread, color}: Theme.shadowSoft / shadowFloat,
// Theme.skinShadow(..), Theme.shell.sheetShadow) drawn under a rounded rectangle. Put it first in the item it
// shades, filling it; the item's own fill must cover it (the shape is drawn under the fill).
//   Rectangle { radius: 24; color: Theme.card
//       ShadowLayers { anchors.fill: parent; radius: parent.radius; layers: Theme.skinShadow("cardShadow") } }
// One MultiEffect per layer, rendered once and again only when the size or the layer changes (nothing animates).
// Inset layers are not drawn (css_shadow drops them). The software scene graph runs no layer effects: nothing is
// drawn there. An empty list draws nothing.
import QtQuick
import QtQuick.Effects

Item {
    id: root
    property var layers: []
    property real radius: 0
    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software
    z: -1
    Repeater {
        model: root.software || !root.layers ? 0 : root.layers.length
        Item {
            id: layerItem
            required property int index
            readonly property var spec: root.layers[index]
            anchors.fill: parent
            Rectangle {
                id: shape
                anchors.fill: parent
                radius: root.radius
                color: "black"
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: parent
                source: shape
                autoPaddingEnabled: true
                shadowEnabled: true
                shadowColor: layerItem.spec.color
                shadowOpacity: 1
                shadowBlur: layerItem.spec.blur > 0 ? 1 : 0
                blurMax: Math.max(1, Math.round(layerItem.spec.blur))
                shadowHorizontalOffset: layerItem.spec.x
                shadowVerticalOffset: layerItem.spec.y
                // CSS spread grows (or shrinks) the shadow's box on every side
                shadowScale: root.width > 0 ? Math.max(0, 1 + 2 * layerItem.spec.spread / root.width) : 1
            }
        }
    }
}
