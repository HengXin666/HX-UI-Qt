// Menu: styled popup menu; use as a context menu with popup(), or open() it under a button.
//   Menu {
//       id: menu
//       MenuItem { text: "复制链接"; iconName: "copy"; shortcut: "Ctrl+C"; onTriggered: ... }
//       MenuSeparator {}
//       MenuItem { text: "删除"; iconName: "trash"; danger: true }
//   }
//   TapHandler { acceptedButtons: Qt.RightButton; onTapped: menu.popup() }
import QtQuick
import QtQuick.Controls.Basic as B

B.Menu {
    id: menu
    padding: 5
    margins: 8
    implicitWidth: Math.max(180, contentItem ? contentItem.implicitWidth + 10 : 180)

    delegate: MenuItem {}
    background: PopupSurface {
        implicitWidth: 180
        radius: Theme.radiusLg
    }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast } }
}
