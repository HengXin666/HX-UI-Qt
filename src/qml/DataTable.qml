// DataTable: header + TableView over an array of row objects; click a header to sort.
//   DataTable {
//       columns: [ { key: "name", title: "名称", flex: 1 },
//                  { key: "delay", title: "延迟", width: 90, align: "right", format: v => v + " ms" } ]
//       rows: [{ name: "香港 01", delay: 84 }, ...]
//       onSortRequested: (key, asc) => ...    // sortLocally (default) also sorts the rows itself
//       onRowActivated: (row, data) => ...
//   }
// Column keys: key, title, width (px) or flex (share of the rest), align (left|right|center), mono,
// format(value, rowData) -> text, color(value, rowData) -> colour, badge(value, rowData) -> Badge tone (the cell
// draws its text as a Badge of that tone; "" falls back to plain text). Cells elide; delegates are reused.
// An action column ({ key: "close", icon: "x", tip: "关闭", width: 40 }) draws an IconButton per row and
// emits cellAction(row, key, rowData). Right click emits rowMenuRequested(row, rowData) (pop a Menu).
// Frameless: a header over a hairline, rows divided by hairlines, a hover fill and a selected fill.
// Live models: sourceModel takes a list model instead of `rows`; column keys are its role names. The host
// sorts it (set sortLocally: false and handle sortRequested); inserts, removals and updates stream in
// without a reset, so scroll position holds. `count` is the number of rows shown.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Rectangle {
    id: root
    property var columns: []
    property var rows: []
    property var sourceModel: null
    property string sortKey: ""
    property bool sortAscending: true
    property bool sortLocally: true
    property int selectedRow: -1
    property int rowHeight: Theme.rowHeight
    property int hoveredRow: -1
    readonly property var model: sourceModel ? ltm : tm
    readonly property int count: sourceModel ? ltm.count : tm.count
    signal sortRequested(string key, bool ascending)
    signal rowActivated(int row, var rowData)
    signal cellAction(int row, string key, var rowData)
    signal rowMenuRequested(int row, var rowData)
    property var contextMenu: null // a Menu opened at the pointer on a right click, after the row is selected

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
        if (sortLocally && !sourceModel)
            tm.sortBy(key, sortAscending);
        sortRequested(key, sortAscending);
    }

    implicitWidth: 480
    implicitHeight: 280
    radius: Theme.radiusLg
    color: "transparent"
    clip: true

    TableRowsModel { id: tm; columns: root.sourceModel ? [] : root.columns.map(c => c.key) }
    ListTableModel { id: ltm; source: root.sourceModel; columns: root.sourceModel ? root.columns.map(c => c.key) : [] }

    // header
    Rectangle {
        id: header
        width: parent.width
        height: Theme.controlHeight
        color: "transparent"
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.divider }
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
                            text: head.modelData.icon ? (head.modelData.title || "") : (head.modelData.title || head.modelData.key)
                            color: head.sorted || headArea.containsMouse ? Theme.textPrimary : Theme.textSecondary
                            font.pixelSize: Theme.fontSmall
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            Layout.maximumWidth: head.width - 40
                        }
                        Icon {
                            visible: head.sorted || headArea.containsMouse
                            name: head.sorted ? (root.sortAscending ? "arrow-up" : "arrow-down") : "arrow-up-down"
                            size: 12
                            color: head.sorted ? Theme.textPrimary : Theme.textFaint
                        }
                        Item { Layout.fillWidth: true }
                    }
                    MouseArea {
                        id: headArea
                        anchors.fill: parent
                        enabled: !head.modelData.icon && head.modelData.sortable !== false
                        hoverEnabled: true
                        cursorShape: Theme.clickCursor
                        onClicked: root.sortBy(head.modelData.key)
                    }
                }
            }
        }
    }

    TableView {
        id: view
        anchors.fill: parent
        anchors.topMargin: header.height
        clip: true
        model: root.model
        reuseItems: true
        boundsBehavior: Flickable.StopAtBounds
        HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
        columnWidthProvider: c => root.widths[c] || 0
        rowHeightProvider: () => root.rowHeight
        B.ScrollBar.vertical: ScrollBar {}
        B.ScrollBar.horizontal: ScrollBar {}

        // the row-level press ink, laid over the pressed row (over the cell fills, under nothing opaque)
        Item {
            id: rowRip
            parent: view.contentItem
            z: 1
            width: view.contentWidth
            height: root.rowHeight
            readonly property alias ripple: rowWave
            function pressAt(cell, p) { y = cell.y; rowWave.press(cell.x + p.x, p.y); }
            Ripple { id: rowWave; anchors.fill: parent }
        }
        delegate: Rectangle {
            id: cell
            required property string display
            required property var value
            required property var rowData
            required property int row
            required property int column
            readonly property var col: root.columns[column] || ({})
            // a reused delegate gets its new column and value one property at a time, so a column's format /
            // color may briefly see another column's value: fall back instead of throwing
            function cellText() {
                if (!col.format) return display;
                try { return col.format(value, rowData || ({})); } catch (e) { return display; }
            }
            function badgeTone() {
                if (!col.badge || col.icon) return "";
                try { return col.badge(value, rowData || ({})) || ""; } catch (e) { return ""; }
            }
            readonly property string tone: badgeTone()
            function cellColor() {
                const base = column === 0 ? Theme.textPrimary : Theme.textSecondary;
                if (!col.color) return base;
                try { return col.color(value, rowData || ({})) || base; } catch (e) { return base; }
            }
            color: row === root.selectedRow ? Theme.selected : row === root.hoveredRow ? Theme.hover : "transparent"
            property bool settled: true // a reused cell takes its new row's colour at once, not animated from the old one
            TableView.onPooled: settled = false
            TableView.onReused: Qt.callLater(() => cell.settled = true)
            Behavior on color { enabled: cell.settled; ColorAnimation { duration: Theme.durFast } }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.divider }
            IconButton {
                visible: !!cell.col.icon
                anchors.centerIn: parent
                size: Theme.controlHeightSm - 2
                iconSize: 14
                iconName: cell.col.icon || ""
                tip: cell.col.tip || ""
                variant: cell.col.danger ? "destructive-ghost" : "ghost"
                opacity: cell.row === root.hoveredRow || hovered ? 1 : 0.45
                onClicked: root.cellAction(cell.row, cell.col.key, cell.rowData)
            }
            Badge {
                visible: cell.tone !== ""
                anchors.verticalCenter: parent.verticalCenter
                x: cell.col.align === "right" ? parent.width - width - 12 : cell.col.align === "center" ? (parent.width - width) / 2 : 12
                width: Math.min(implicitWidth, parent.width - 24)
                clip: true
                text: cell.tone !== "" ? cell.cellText() : ""
                tone: cell.tone || "muted"
            }
            Text {
                visible: !cell.col.icon && cell.tone === ""
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: cell.col.align === "right" ? Text.AlignRight : cell.col.align === "center" ? Text.AlignHCenter : Text.AlignLeft
                text: cell.cellText()
                color: cell.cellColor()
                font.pixelSize: Theme.fontBody
                font.family: cell.col.mono ? Theme.fontMono : Theme.fontSans
                font.features: { "tnum": 1 }
                elide: Text.ElideRight
            }
            HoverHandler { onHoveredChanged: if (hovered) root.hoveredRow = cell.row; else if (root.hoveredRow === cell.row) root.hoveredRow = -1 }
            TapHandler {
                // row-level ripple: one wave across the whole row, from the press point
                onPressedChanged: if (pressed) rowRip.pressAt(cell, point.position); else rowRip.ripple.release()
                onCanceled: rowRip.ripple.release()
                onTapped: root.selectedRow = cell.row
                onDoubleTapped: root.rowActivated(cell.row, cell.rowData)
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: ev => { root.selectedRow = cell.row; root.rowMenuRequested(cell.row, cell.rowData); if (root.contextMenu) root.contextMenu.popup(cell, ev.position.x, ev.position.y); }
            }
        }
    }
}
