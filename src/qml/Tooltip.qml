// Tooltip: delayed hover hint drawn in the window overlay (never clipped by a card or list).
//   Tooltip { text: "关于"; shown: area.containsMouse }
//   Tooltip { text: path; shown: row.hovered; side: "right" }   // beside a row of a vertical list, never over its neighbours
// Buttons in this library take a `tip` string and show this themselves. Fades and rises 2 px in.
import QtQuick
import QtQuick.Controls.Basic as B

B.ToolTip {
    id: tip
    property bool shown: false
    property string side: "top" // "top": centred above the parent (Qt's place); "right": beside it, centred vertically
    visible: shown && text.length > 0
    delay: 500
    timeout: -1
    padding: 0
    topPadding: 4
    bottomPadding: 4
    leftPadding: 8
    rightPadding: 8
    margins: 6
    font.pixelSize: Theme.fontSmall
    x: side === "right" && parent ? parent.width + Theme.space2 : (parent ? (parent.width - implicitWidth) / 2 : 0)
    y: side === "right" && parent ? Math.round((parent.height - implicitHeight) / 2) : -implicitHeight - 3

    contentItem: Text {
        text: tip.text
        font: tip.font
        color: Theme.skinValue("tooltipInk", Theme.textPrimary) // multica: HX-UI theme.css:336-337
        wrapMode: Text.Wrap
    }
    background: PopupSurface {
        radius: Math.max(4, Theme.radiusMd - 2)
        elevation: 1
        color: Theme.skinValue("tooltip", Theme.elevated)
        border.width: Theme.skinValue("tooltip", null) !== null ? 0 : Theme.hairline
    }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast } }
}
