// Inset: padding around content, optionally on a soft fill. The fill is a lightness step of the surface (no
// border, no shadow), so an Inset never turns into a card-in-card.
//   Inset { tone: "subtle"; Text { text: "..." } }              // soft block (the default)
//   Inset { tone: "none"; padding: Theme.space2; Row { ... } }    // padding only
//   Inset { tone: "sunken"; ... }                                 // a step below the page (code, logs)
//   Inset { tone: "grouped"; vpadding: 0; spacing: 0; SettingRow { ... } }  // Codex inset group: card + hairline
// tone: none | subtle | raised | sunken | grouped. Children stack in a ColumnLayout with `spacing`; vpadding
// (default = padding) sets the top / bottom padding on its own.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string tone: "subtle"
    property int padding: Theme.space4
    property int vpadding: padding
    property int spacing: Theme.space3
    default property alias content: col.data

    Layout.fillWidth: true
    implicitWidth: col.implicitWidth + 2 * padding
    implicitHeight: col.implicitHeight + 2 * vpadding
    radius: tone === "none" ? 0 : tone === "grouped" ? Theme.radiusXl : Theme.radiusLg
    border.width: tone === "grouped" ? Theme.hairline : 0
    border.color: Theme.border
    color: tone === "subtle" || tone === "grouped" ? Theme.card
         : tone === "raised" ? Theme.popover
         : tone === "sunken" ? Theme.sidebar
         : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.durFast } }

    ColumnLayout {
        id: col
        x: root.padding
        y: root.vpadding
        width: root.width - 2 * root.padding
        spacing: root.spacing
    }
}
