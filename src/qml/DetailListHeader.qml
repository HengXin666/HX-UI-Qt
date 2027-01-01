// DetailListHeader: DetailList's column header: titles with the sort arrow (click sorts), and with
// view.resizableColumns a grip on the left edge of each fixed column: dragging it sets view.columnWidths and the
// title column takes what is left; double click on the grip goes back to the column's own width.
//   DetailList { header: DetailListHeader { view: root } }   (DetailList sets this itself)
import QtQuick

Rectangle {
    id: bar
    required property Item view
    z: 2
    width: view.width
    height: Theme.controlHeight - 2
    color: view.headerColor !== undefined ? view.headerColor : Theme.background
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Theme.hairline; color: Theme.divider }
    HoverHandler { id: barHover }
    Row {
        anchors.fill: parent
        Repeater {
            model: [{ title: bar.view.titleTitle, sortKey: bar.view.titleSortKey }].concat(bar.view.columns)
            delegate: Item {
                id: head
                required property var modelData
                required property int index
                readonly property bool sorted: !!modelData.sortKey && modelData.sortKey === bar.view.sortKey
                width: index === 0 ? bar.view.titleWidth : bar.view.columnWidth(index - 1)
                height: parent.height
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: head.modelData.align === "right" ? undefined : parent.left
                    anchors.right: head.modelData.align === "right" ? parent.right : undefined
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 4
                    Text {
                        text: head.modelData.title || ""
                        color: head.sorted || headArea.containsMouse ? Theme.textPrimary : Theme.textSecondary
                        font.pixelSize: Theme.fontSmall
                        font.weight: Font.Medium
                    }
                    Icon {
                        visible: head.sorted
                        anchors.verticalCenter: parent.verticalCenter
                        name: bar.view.ascending ? "arrow-up" : "arrow-down"
                        size: 12
                        color: Theme.textPrimary
                    }
                }
                Ripple { id: headRip; anchors.fill: parent; active: !!head.modelData.sortKey }
                MouseArea {
                    id: headArea
                    anchors.fill: parent
                    enabled: !!head.modelData.sortKey
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: m => headRip.press(m.x, m.y)
                    onReleased: headRip.release()
                    onCanceled: headRip.release()
                    onClicked: bar.view.requestSort(head.modelData.sortKey)
                }
                // grip between this fixed column and the one before it
                MouseArea {
                    id: grip
                    property real startX: 0
                    property real startWidth: 0
                    visible: head.index > 0 && bar.view.resizableColumns
                    x: -4
                    width: 8
                    height: parent.height
                    hoverEnabled: true
                    cursorShape: Qt.SplitHCursor
                    preventStealing: true
                    onPressed: mouse => {
                        startX = mapToItem(bar, mouse.x, 0).x;
                        startWidth = bar.view.columnWidth(head.index - 1);
                    }
                    onPositionChanged: mouse => {
                        if (pressed)
                            bar.view.setColumnWidth(head.index - 1, startWidth - (mapToItem(bar, mouse.x, 0).x - startX));
                    }
                    onDoubleClicked: bar.view.setColumnWidth(head.index - 1, -1)
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.hairline
                        height: parent.height - 12
                        color: grip.containsMouse || grip.pressed ? Theme.focusRing : Theme.border
                        opacity: barHover.hovered || grip.pressed ? 1 : 0 // the grips show while the header is hovered
                        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    }
                }
            }
        }
    }
}
