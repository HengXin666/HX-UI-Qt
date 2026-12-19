// Tooltip: delayed hover hint drawn in the window overlay (never clipped by a card or list).
//   Tooltip { text: "关于"; shown: area.containsMouse }
// Buttons in this library take a `tip` string and show this themselves.
import QtQuick
import QtQuick.Controls.Basic as B

B.ToolTip {
    id: tip
    property bool shown: false
    visible: shown && text.length > 0
    delay: 450
    timeout: -1
    padding: 0
    topPadding: 5
    bottomPadding: 5
    leftPadding: 9
    rightPadding: 9
    margins: 6
    font.pixelSize: Theme.fontSmall

    contentItem: Text {
        text: tip.text
        font: tip.font
        color: Theme.popoverForeground
        wrapMode: Text.Wrap
    }
    background: Rectangle {
        radius: Theme.radiusSm - 2
        color: Theme.popover
        border.color: Theme.borderStrong
    }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast } }
}
