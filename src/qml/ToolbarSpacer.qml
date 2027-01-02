// ToolbarSpacer: takes the Toolbar's spare room, pushing the items after it to the far end
// (port of HX-UI 2.33.0 src/components/ui/toolbar.tsx:71-74, flex-1).
//   Toolbar { SearchField { size: "sm" } ToolbarSpacer {} ToolbarButton { variant: "default"; text: "新建" } }
import QtQuick
import QtQuick.Layouts

Item {
    readonly property bool vertical: !!parent && parent.vertical === true
    Layout.fillWidth: !vertical
    Layout.fillHeight: vertical
}
