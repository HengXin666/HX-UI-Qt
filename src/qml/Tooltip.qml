// Tooltip: delayed hover hint drawn in the window overlay (never clipped by a card or list).
//   Tooltip { text: "关于"; shown: area.containsMouse }
// Buttons in this library take a `tip` string and show this themselves. Fades and rises 2 px in.
import QtQuick
import QtQuick.Controls.Basic as B

B.ToolTip {
    id: tip
    property bool shown: false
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

    contentItem: Text {
        text: tip.text
        font: tip.font
        color: Theme.textPrimary
        wrapMode: Text.Wrap
    }
    background: PopupSurface { radius: Math.max(4, Theme.radiusMd - 2); elevation: 1 }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast } }
}
