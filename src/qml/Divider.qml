// Divider: a one-device-pixel (Theme.hairline) low-contrast separator, only where whitespace alone cannot separate two things.
//   Divider {}                                        // horizontal, fills the layout's width
//   Divider { orientation: Qt.Vertical; Layout.fillHeight: true }
//   Divider { inset: Theme.space4 }                   // indented from both ends
//   Divider { strong: true }                          // the stronger border colour
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property int orientation: Qt.Horizontal
    property int inset: 0
    property bool strong: false
    readonly property bool horizontal: orientation === Qt.Horizontal

    Layout.fillWidth: horizontal
    implicitWidth: horizontal ? 0 : Theme.hairline
    implicitHeight: horizontal ? Theme.hairline : 0
    Accessible.role: Accessible.Separator

    Rectangle {
        x: root.horizontal ? root.inset : 0
        y: root.horizontal ? 0 : root.inset
        width: root.horizontal ? root.width - 2 * root.inset : Theme.hairline
        height: root.horizontal ? Theme.hairline : root.height - 2 * root.inset
        color: root.strong ? Theme.border : Theme.divider
    }
}
