// CommandPaletteRow: one result row of CommandPalette: icon, title with the matched characters in bold, subtitle,
// shortcut keycaps, and a chevron when the row opens a sub-level. Used as the palette's ListView delegate.
//   delegate: CommandPaletteRow { palette: root }
import QtQuick
import QtQuick.Layouts

Item {
    id: row
    property var palette: null // the CommandPalette (trigger, marked)
    required property var modelData
    required property int index
    readonly property bool current: ListView.isCurrentItem
    readonly property bool runnable: modelData.enabled !== false
    width: row.ListView.view ? row.ListView.view.width - 2 * Theme.space2 : implicitWidth
    height: Theme.controlHeightLg
    opacity: runnable ? 1 : 0.45
    Accessible.role: Accessible.MenuItem
    Accessible.name: modelData.title
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: row.runnable ? Theme.clickCursor : Qt.ArrowCursor
        // only a real pointer move selects: the list scrolling under a resting pointer must not
        onPositionChanged: if (!row.current && row.runnable) row.ListView.view.currentIndex = row.index
        onClicked: if (row.palette) row.palette.trigger(row.index)
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.space3
        anchors.rightMargin: Theme.space3
        spacing: Theme.space3
        Icon {
            visible: (row.modelData.icon || "") !== ""
            name: row.modelData.icon || ""
            size: 16
            color: row.current ? Theme.textPrimary : Theme.textSecondary
        }
        Text {
            text: row.palette ? row.palette.marked(row.modelData.title, row.modelData.matches) : row.modelData.title
            textFormat: Text.StyledText
            color: Theme.textPrimary
            font.pixelSize: Theme.fontBody
            elide: Text.ElideRight
            Layout.maximumWidth: row.width * 0.6
        }
        Text {
            Layout.fillWidth: true
            visible: text.length > 0
            text: row.modelData.subtitle || ""
            color: Theme.textFaint
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideRight
        }
        Item { Layout.fillWidth: true; visible: !(row.modelData.subtitle) }
        Keycaps { keys: row.modelData.shortcut || "" }
        Icon { visible: !!row.modelData.hasChildren; name: "chevron-right"; size: 14; color: Theme.textFaint }
    }
}
