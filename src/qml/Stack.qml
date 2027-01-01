// Stack: a row or column whose gap is a density step, so spacing follows the theme's density primitive
// (compact / standard / comfortable) instead of a hard-coded number.
//   Stack { gap: 3; Text { ... } Text { ... } }                // column, Theme.space3 apart
//   Stack { horizontal: true; gap: 2; Button {} Button {} }     // row
// gap: 0..8 picks Theme.space<gap> (0 = touching, 7 = space6, 8 = space8).
import QtQuick
import QtQuick.Layouts

GridLayout {
    id: root
    property bool horizontal: false
    property int gap: 3
    readonly property int px: [0, Theme.space1, Theme.space2, Theme.space3, Theme.space4, Theme.space5, Theme.space6,
                               Theme.space6, Theme.space8][Math.max(0, Math.min(8, gap))]
    flow: horizontal ? GridLayout.LeftToRight : GridLayout.TopToBottom
    rowSpacing: px
    columnSpacing: px
}
