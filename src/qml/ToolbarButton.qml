// ToolbarButton: a Button sized and styled for a Toolbar: ghost and small unless told otherwise
// (port of HX-UI 2.33.0 src/components/ui/toolbar.tsx:43-46, variant "ghost", size "sm").
//   Toolbar { ToolbarButton { iconName: "filter"; text: "筛选" } ToolbarButton { kind: "primary"; text: "新建" } }
import QtQuick

Button {
    kind: "ghost"
    size: "sm"
}
