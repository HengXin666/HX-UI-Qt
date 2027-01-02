// Card: a soft surface that groups related content. The default is quiet: a lightness step of the page, no border,
// so stacked cards read by fill and whitespace. Prefer Section for plain groups; use Card for a block that must
// stand apart (a stat, a preview).
//   variant: soft (card fill, no border; default) | outline (card fill + border) | filled (muted fill)
//            | ghost (border only) | plain (nothing: padding only)
//   title / subtitle: small caption header;  actions: items placed at the right of the header
//   Card { title: "CPU (本进程)"; actions: [IconButton { iconName: "refresh-cw" }]; StatTile { ... } }
// Children stack in a ColumnLayout with `spacing`; give them Layout.fillWidth to stretch.
// fillContent: the body takes the card's whole height (a card stretched by its layout), so a child with
// Layout.fillHeight (an editor, a list) grows with it. Off by default: content stays at the top.
// water: true lays a WaterSurface under the content (opt-in): the pointer leaves a wake, `beat` (0-1, e.g.
// HxAudioAnalyzer.beatPulse) drops raindrops, drop(x, y, strength) adds one; calm water draws nothing.
//   Card { water: true; beat: analyzer.beatPulse; title: "正在播放" }
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card
    property string title: ""
    property string subtitle: ""
    property string variant: "soft"
    property int padding: Theme.space5
    property int spacing: Theme.space3
    property bool hoverable: false
    property bool fillContent: false
    property alias actions: actionRow.data
    default property alias content: body.data
    readonly property bool hovered: hoverHandler.hovered
    property bool water: false
    property real beat: 0
    readonly property Item waterSurface: waterLoader.item
    function drop(x, y, strength) { if (waterLoader.item) waterLoader.item.drop(x, y, strength); }

    Layout.fillWidth: true
    implicitWidth: 320 // fixed: content that reflows with width (Flow, grids) must not feed back into it
    implicitHeight: col.implicitHeight + 2 * padding
    // a material skin (Theme.skin quiet / multica) gives soft and outline cards its edge, radius and shadow
    // (HX-UI quiet.css:45-49, multica.css:14-17); other skins: none of it
    readonly property bool skinned: Theme.skinMaterial !== null && (variant === "soft" || variant === "outline")
    radius: Theme.skinValue("cardRadius", Theme.shellMaterial !== "" ? Theme.shell.radius + 4 : Theme.radiusLg) // HX-UI rounded-xl under a window material
    color: variant === "filled" ? Theme.muted : variant === "ghost" || variant === "plain" ? "transparent" : Theme.card
    border.width: variant === "outline" || variant === "ghost" || skinned || (hoverable && variant !== "plain") ? Theme.hairline : 0
    border.color: hoverable && hovered ? Theme.borderStrong : skinned ? Theme.skinValue("cardEdge", Theme.border)
                  : hoverable && variant === "soft" ? "transparent" : Theme.shellMaterial === "solid" ? Theme.borderStrong : Theme.border
    Behavior on border.color { ColorAnimation { duration: Theme.durFast } }

    ShadowLayers {
        anchors.fill: parent
        radius: card.radius
        // the skin's card shadow, else the window material's --hx-elevation-card (HX-UI material.css:141-146)
        layers: card.skinned ? Theme.skinShadow("cardShadow")
              : Theme.shellMaterial !== "" && card.color.a > 0 ? Theme.shadowLayers(Theme.shell.elevationCard) : []
    }
    Rectangle { // quiet: the inner top highlight (HX-UI --quiet-edge: inset 0 1px 0)
        visible: card.skinned && color.a > 0
        x: card.radius
        y: card.border.width
        width: Math.max(0, card.width - 2 * card.radius)
        height: 1
        color: Theme.skinValue("highlight", "transparent")
    }

    HoverHandler { id: hoverHandler; enabled: card.hoverable }
    Loader {
        id: waterLoader
        anchors.fill: parent
        active: card.water
        sourceComponent: WaterSurface { radius: card.radius; beat: card.beat }
    }

    // anchored to the top only: a card stretched by its layout keeps its content at the top
    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: card.padding
        height: card.fillContent ? card.height - 2 * card.padding : implicitHeight
        spacing: card.spacing
        RowLayout {
            visible: card.title.length > 0 || actionRow.children.length > 0
            Layout.fillWidth: true
            spacing: Theme.space2
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    visible: text.length > 0
                    text: card.title
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Text {
                    visible: text.length > 0
                    text: card.subtitle
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSmall
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
            }
            Row { id: actionRow; spacing: 4; Layout.alignment: Qt.AlignTop }
        }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: card.fillContent
            spacing: card.spacing
        }
    }
}
