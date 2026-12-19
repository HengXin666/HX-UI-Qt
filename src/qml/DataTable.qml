// DataTable: header + TableView over an array of row objects; click a header to sort.
//   DataTable {
//       columns: [ { key: "name", title: "名称", flex: 1 },
//                  { key: "delay", title: "延迟", width: 90, align: "right", format: v => v + " ms" } ]
//       rows: [{ name: "香港 01", delay: 84 }, ...]
//       onSortRequested: (key, asc) => ...    // sortLocally (default) also sorts the rows itself
//       onRowActivated: (row, data) => ...
//   }
// Column keys: key, title, width (px) or flex (share of the rest), align (left|right|center), mono,
// format(value, rowData) -> text, color(value, rowData) -> colour. Cells elide; delegates are reused.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Rectangle {
    id: root
    property var columns: []
    property var rows: []
    property string sortKey: ""
    property bool sortAscending: true
    property bool sortLocally: true
    property int selectedRow: -1
    property int rowHeight: 36
    property int hoveredRow: -1
    readonly property alias model: tm
    signal sortRequested(string key, bool ascending)
    signal rowActivated(int row, var rowData)

    readonly property var widths: {
        const w = view.width;
        let fixed = 0, flex = 0;
        for (const c of columns) { if (c.width) fixed += c.width; else flex += (c.flex || 1); }
        const rest = Math.max(0, w - fixed);
        return columns.map(c => c.width ? c.width : Math.max(60, rest * (c.flex || 1) / Math.max(flex, 1)));
    }
    onWidthsChanged: view.forceLayout()
    onRowsChanged: resetRows()
    Component.onCompleted: resetRows()

    function resetRows() {
        tm.rows = rows;
        if (sortLocally && sortKey !== "")
            tm.sortBy(sortKey, sortAscending);
    }
    function sortBy(key) {
        sortAscending = key === sortKey ? !sortAscending : true;
        sortKey = key;
        if (sortLocally)
            tm.sortBy(key, sortAscending);
        sortRequested(key, sortAscending);
    }

    implicitWidth: 480
    implicitHeight: 280
    radius: Theme.radiusLg
    color: Theme.card
    border.color: Theme.border
    clip: true

    TableRowsModel { id: tm; columns: root.columns.map(c => c.key) }

    // header
    Rectangle {
        id: header
        x: 1; y: 1
        width: parent.width - 2
        height: 34
        color: Theme.muted
        radius: root.radius - 1
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.radius; color: parent.color }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
        Row {
            x: -view.contentX
            height: parent.height
            Repeater {
                model: root.columns
                delegate: Item {
                    id: head
                    required property var modelData
                    required property int index
                    width: root.widths[index] || 0
                    height: header.height
                    readonly property bool sorted: root.sortKey === modelData.key
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 4
                        layoutDirection: head.modelData.align === "right" ? Qt.RightToLeft : Qt.LeftToRight
                        Text {
                            text: head.modelData.title || head.modelData.key
                            color: head.sorted || headArea.containsMouse ? Theme.foreground : Theme.mutedForeground
                            font.pixelSize: Theme.fontSmall
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            Layout.maximumWidth: head.width - 40
                        }
                        Icon {
                            visible: head.sorted || headArea.containsMouse
                            name: head.sorted ? (root.sortAscending ? "arrow-up" : "arrow-down") : "arrow-up-down"
                            size: 12
                            color: head.sorted ? Theme.brand : Theme.textFaint
                        }
                        Item { Layout.fillWidth: true }
                    }
                    MouseArea {
                        id: headArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sortBy(head.modelData.key)
                    }
                }
            }
        }
    }

    TableView {
        id: view
        anchors.fill: parent
        anchors.topMargin: header.height + 1
        anchors.margins: 1
        clip: true
        model: tm
        reuseItems: true
        boundsBehavior: Flickable.StopAtBounds
        columnWidthProvider: c => root.widths[c] || 0
        rowHeightProvider: () => root.rowHeight
        B.ScrollBar.vertical: ScrollBar {}
        B.ScrollBar.horizontal: ScrollBar {}

        delegate: Rectangle {
            id: cell
            required property string display
            required property var value
            required property var rowData
            required property int row
            required property int column
            readonly property var col: root.columns[column] || ({})
            color: row === root.selectedRow ? Theme.brandSoft : row === root.hoveredRow ? Theme.hover : "transparent"
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border; opacity: 0.7 }
            Text {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: cell.col.align === "right" ? Text.AlignRight : cell.col.align === "center" ? Text.AlignHCenter : Text.AlignLeft
                text: cell.col.format ? cell.col.format(cell.value, cell.rowData) : cell.display
                color: cell.col.color ? cell.col.color(cell.value, cell.rowData) : (cell.column === 0 ? Theme.foreground : Theme.mutedForeground)
                font.pixelSize: Theme.fontBody
                font.family: cell.col.mono ? Theme.fontMono : Theme.fontSans
                font.features: { "tnum": 1 }
                elide: Text.ElideRight
            }
            HoverHandler { onHoveredChanged: if (hovered) root.hoveredRow = cell.row; else if (root.hoveredRow === cell.row) root.hoveredRow = -1 }
            TapHandler {
                onTapped: root.selectedRow = cell.row
                onDoubleTapped: root.rowActivated(cell.row, cell.rowData)
            }
        }
    }
}
