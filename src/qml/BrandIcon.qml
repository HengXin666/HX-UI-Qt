// BrandIcon: a product mark (Simple Icons, CC0; AI brands from lobe-icons, MIT) for a proxy group, rule or site,
// found from a free-form name.
// Monochrome in `color`, or the brand's own colour with `colored`; a tinted letter tile when nothing matches.
//   BrandIcon { name: "🎥 奈飞 Netflix"; size: 20 }              // netflix, by keyword (中文 aliases too)
//   BrandIcon { brand: "telegram"; colored: true; size: 32 }     // explicit slug (HxBrands.slugs)
//   BrandIcon { name: "🇭🇰 香港节点" }                            // no brand: "香" tile, colour from a stable hash
// matched: true when a mark is drawn. HxBrands.brandFor(name) gives the slug for other uses.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string name
    property string brand: ""
    property int size: 20
    property color color: Theme.foreground
    property bool colored: false

    readonly property string slug: brand !== "" ? brand : HxBrands.brandFor(name)
    readonly property bool matched: slug !== "" && HxBrands.has(slug)
    readonly property var layers: matched ? HxBrands.layers(slug) : []
    readonly property int fillRule: matched && HxBrands.evenOdd(slug) ? ShapePath.OddEvenFill : ShapePath.WindingFill
    readonly property color brandColor: matched ? HxBrands.color(slug) : Theme.foreground
    // brand colours near the background (black on dark, yellow-white on light) fall back to the foreground
    readonly property real brandLuma: 0.2126 * brandColor.r + 0.7152 * brandColor.g + 0.0722 * brandColor.b
    readonly property color ink: !colored ? color
        : (Theme.dark ? brandLuma < 0.15 : brandLuma > 0.8) ? Theme.foreground : brandColor
    readonly property color tileTint: Theme.chartPalette[HxUtil.bucketOf(name !== "" ? name : brand, 5)]

    implicitWidth: size
    implicitHeight: size
    Accessible.role: Accessible.Graphic
    Accessible.name: matched ? HxBrands.title(slug) : name

    // one Shape per layer: a lobe-icons mark's paths overlap and must not share an even-odd fill
    Repeater {
        model: root.layers
        delegate: Shape {
            required property var modelData
            width: 24
            height: 24
            scale: root.size / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, modelData.opacity)
                fillRule: root.fillRule
                strokeColor: "transparent"
                strokeWidth: 0
                PathSvg { path: modelData.path }
            }
        }
    }

    Rectangle {
        visible: !root.matched
        anchors.fill: parent
        radius: Math.min(Theme.radiusSm, root.size * 0.28)
        color: Qt.rgba(root.tileTint.r, root.tileTint.g, root.tileTint.b, Theme.dark ? 0.2 : 0.14)
        border.width: Theme.hairline
        border.color: Qt.rgba(root.tileTint.r, root.tileTint.g, root.tileTint.b, 0.3)
        Text {
            anchors.centerIn: parent
            text: HxBrands.fallbackGlyph(root.name !== "" ? root.name : root.brand)
            color: root.tileTint
            font.pixelSize: Math.round(root.size * 0.52)
            font.weight: Font.DemiBold
        }
    }
}
