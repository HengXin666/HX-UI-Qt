// Keycaps: a shortcut drawn as small keycaps, "Ctrl+Shift+K" -> [Ctrl] [Shift] [K] (CommandPalette rows and hints).
//   Keycaps { keys: "Ctrl+K" }
// Hidden when keys is empty.
import QtQuick

Row {
    id: root
    property string keys
    visible: keys.length > 0
    spacing: 3
    Repeater {
        model: root.keys.length ? root.keys.split("+") : []
        delegate: Rectangle {
            required property string modelData
            width: Math.max(18, cap.implicitWidth + 10)
            height: 18
            radius: Theme.radiusSm
            color: "transparent"
            border.width: Theme.hairline
            border.color: Theme.border
            Text {
                id: cap
                anchors.centerIn: parent
                text: parent.modelData
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
                font.family: Theme.fontSans
            }
        }
    }
}
