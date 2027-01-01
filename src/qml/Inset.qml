// Inset: padding around content, optionally on a soft fill. The fill is a lightness step of the surface (no
// border, no shadow), so an Inset never turns into a card-in-card.
//   Inset { tone: "subtle"; Text { text: "..." } }              // soft block (the default)
//   Inset { tone: "none"; padding: Theme.space2; Row { ... } }    // padding only
//   Inset { tone: "sunken"; ... }                                 // a step below the page (code, logs)
// tone: none | subtle | raised | sunken. Children stack in a ColumnLayout with `spacing`.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string tone: "subtle"
    property int padding: Theme.space4
    property int spacing: Theme.space3
    default property alias content: col.data

    Layout.fillWidth: true
    implicitWidth: col.implicitWidth + 2 * padding
    implicitHeight: col.implicitHeight + 2 * padding
    radius: tone === "none" ? 0 : Theme.radiusLg
    color: tone === "subtle" ? Theme.card
         : tone === "raised" ? Theme.popover
         : tone === "sunken" ? Theme.sidebar
         : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.durFast } }

    ColumnLayout {
        id: col
        x: root.padding
        y: root.padding
        width: root.width - 2 * root.padding
        spacing: root.spacing
    }
}
