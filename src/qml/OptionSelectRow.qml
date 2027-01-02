// OptionSelectRow: one row of an OptionSelect's list (its delegate, not used on its own): an option (its label, a
// check on the chosen one, dimmed when disabled), a group's name, or the hairline between groups
// (HX-UI 2.33.0 src/components/ui/select.tsx: SelectItem 101-128, SelectLabel 88-99, SelectSeparator 130-141).
//   delegate: OptionSelectRow { select: root }
import QtQuick

Item {
    id: root
    required property int index
    required property var modelData
    property var select: null // the OptionSelect (highlighted, currentIndex, pick)
    readonly property string kind: modelData ? modelData.kind : ""
    readonly property bool option: kind === "option"
    readonly property bool disabled: option && !!modelData.option.disabled
    readonly property bool chosen: option && !!select && modelData.index === select.currentIndex
    readonly property bool highlighted: option && !disabled && !!select && select.highlighted === index

    width: ListView.view ? ListView.view.width : 0
    implicitHeight: select ? select.rowHeight(modelData) : 0
    Accessible.role: option ? Accessible.ListItem : kind === "label" ? Accessible.StaticText : Accessible.Separator
    Accessible.name: option ? label.text : kind === "label" ? modelData.text : ""
    Accessible.selected: chosen

    Rectangle { // SelectSeparator: -mx-1 my-1 h-px bg-border
        visible: root.kind === "separator"
        x: -Theme.space1
        width: parent.width + 2 * Theme.space1
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.hairline
        color: Theme.border
    }
    Text { // SelectLabel: px-2 py-1.5 text-xs text-muted-foreground
        visible: root.kind === "label"
        x: Theme.space2
        width: parent.width - 2 * Theme.space2
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        text: root.kind === "label" ? root.modelData.text : ""
        color: Theme.textSecondary
        font.pixelSize: Theme.fontCaption
        elide: Text.ElideRight
    }
    Rectangle { // SelectItem: rounded-sm, focus:bg-accent, disabled opacity-50
        visible: root.option
        anchors.fill: parent
        radius: Theme.radiusSm
        color: root.highlighted ? Theme.popoverHover : "transparent"
        opacity: root.disabled ? 0.5 : 1
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Ripple { id: rip; anchors.fill: parent; radius: parent.radius }
        Text {
            id: label
            x: Theme.space2 // pl-2
            width: parent.width - x - 32 // pr-8
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.option && root.select ? root.select.labelOf(root.modelData.option) : ""
            color: Theme.popoverForeground
            font.pixelSize: Theme.fontBody // text-sm
            elide: Text.ElideRight
        }
        Icon { // the indicator: absolute right-2, a check
            anchors.right: parent.right
            anchors.rightMargin: Theme.space2
            anchors.verticalCenter: parent.verticalCenter
            name: "check"
            size: 16
            color: Theme.popoverForeground
            visible: root.chosen
        }
    }
    HoverHandler {
        enabled: root.option && !root.disabled
        cursorShape: Theme.clickCursor
        onHoveredChanged: if (hovered && root.select) root.select.highlighted = root.index
    }
    TapHandler {
        enabled: root.option && !root.disabled
        onPressedChanged: pressed ? rip.press(point.position.x, point.position.y) : rip.release()
        onTapped: if (root.select) root.select.pick(root.modelData.index)
    }
}
