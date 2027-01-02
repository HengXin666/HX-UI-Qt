// ToolbarSeparator: a hairline between groups of a Toolbar: upright in a row, level in a column
// (port of HX-UI 2.33.0 src/components/ui/toolbar.tsx:61-69: mx-1 h-5 w-px bg-border; vertical my-1 h-px w-auto).
//   Toolbar { ToolbarButton { text: "撤销" } ToolbarSeparator {} ToolbarButton { text: "重做" } }
import QtQuick
import QtQuick.Layouts

Rectangle {
    readonly property bool vertical: !!parent && parent.vertical === true
    color: Theme.border
    implicitWidth: vertical ? 0 : Theme.hairline
    implicitHeight: vertical ? Theme.hairline : 20 // h-5
    Layout.fillWidth: vertical
    Layout.alignment: vertical ? Qt.AlignVCenter : Qt.AlignVCenter | Qt.AlignHCenter
    Layout.leftMargin: vertical ? 0 : Theme.space1
    Layout.rightMargin: vertical ? 0 : Theme.space1
    Layout.topMargin: vertical ? Theme.space1 : 0
    Layout.bottomMargin: vertical ? Theme.space1 : 0
    Accessible.role: Accessible.Separator
}
