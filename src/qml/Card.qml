// Card: rounded surface that groups related content (Studio's 性能 cards).
//   variant: outline (card fill + border, default) | filled (muted fill, no border) | ghost (border only)
//   title / subtitle: small caption header;  actions: items placed at the right of the header
//   Card { title: "CPU (本进程)"; actions: [IconButton { iconName: "refresh-cw" }]; StatTile { ... } }
// Children stack in a ColumnLayout with `spacing`; give them Layout.fillWidth to stretch.
// fillContent: the body takes the card's whole height (a card stretched by its layout), so a child with
// Layout.fillHeight (an editor, a list) grows with it. Off by default: content stays at the top.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card
    property string title: ""
    property string subtitle: ""
    property string variant: "outline"
    property int padding: Theme.space5
    property int spacing: Theme.space3
    property bool hoverable: false
    property bool fillContent: false
    property alias actions: actionRow.data
    default property alias content: body.data
    readonly property bool hovered: hoverHandler.hovered

    Layout.fillWidth: true
    implicitWidth: 320 // fixed: content that reflows with width (Flow, grids) must not feed back into it
    implicitHeight: col.implicitHeight + 2 * padding
    radius: Theme.radiusXl
    color: variant === "filled" ? Theme.muted : variant === "ghost" ? "transparent" : Theme.card
    border.width: variant === "filled" ? 0 : 1
    border.color: hoverable && hovered ? Theme.borderStrong : Theme.border
    Behavior on border.color { ColorAnimation { duration: Theme.durFast } }

    HoverHandler { id: hoverHandler; enabled: card.hoverable }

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
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontSmall
                    font.letterSpacing: 0.3
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Text {
                    visible: text.length > 0
                    text: card.subtitle
                    color: Theme.textFaint
                    font.pixelSize: Theme.fontCaption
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
