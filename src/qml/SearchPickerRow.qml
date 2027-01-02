// SearchPickerRow: one row of a SearchPicker (its delegate, not used on its own): the picker's leading slot, the
// row's text, the trailing slot and a check mark on the current row. Hover or the keyboard highlight fills it; a
// click picks it (with a Ripple). The slots' roots get `row` (the row's roles) and `current` when they declare those properties.
//   delegate: SearchPickerRow { picker: root }
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    required property int index
    required property var model
    property var picker: null // the SearchPicker (model, roles, slots, pick)
    // the row's roles: the delegate's model object, or the array element for a JS array model
    readonly property var row: picker && picker.arrayModel ? picker.model[index] : model
    readonly property string text: row && picker ? String(row[picker.textRole] ?? "") : ""
    readonly property bool current: !row || !picker ? false
        : picker.currentRole !== "" ? !!row[picker.currentRole]
        : picker.keyRole !== "" && picker.currentKey !== undefined && row[picker.keyRole] === picker.currentKey
    readonly property bool highlighted: ListView.isCurrentItem || hover.hovered

    width: ListView.view ? ListView.view.width : 0
    implicitHeight: picker ? picker.rowHeight : 32
    radius: Theme.radiusSm
    color: highlighted ? Theme.popoverHover : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.durFast } }
    Accessible.role: Accessible.ListItem
    Accessible.name: text
    Accessible.selected: current

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    Ripple { id: rip; anchors.fill: parent; radius: root.radius }
    TapHandler {
        onPressedChanged: pressed ? rip.press(point.position.x, point.position.y) : rip.release()
        onTapped: if (root.picker) root.picker.pick(root.index)
    }

    // hands the row to a slot's root, when it asks for it
    function feed(item) {
        if (!item)
            return;
        if ("row" in item)
            item.row = Qt.binding(() => root.row);
        if ("current" in item)
            item.current = Qt.binding(() => root.current);
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.space2
        anchors.rightMargin: Theme.space2
        spacing: Theme.space2
        Loader {
            active: !!root.picker && root.picker.leading !== null
            visible: active
            Layout.alignment: Qt.AlignVCenter
            sourceComponent: root.picker ? root.picker.leading : null
            onLoaded: root.feed(item)
        }
        Text {
            Layout.fillWidth: true
            text: root.text
            color: Theme.popoverForeground
            font.pixelSize: Theme.fontSmall
            font.weight: root.current ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
        Loader {
            active: !!root.picker && root.picker.trailing !== null
            visible: active
            Layout.alignment: Qt.AlignVCenter
            sourceComponent: root.picker ? root.picker.trailing : null
            onLoaded: root.feed(item)
        }
        Icon {
            Layout.preferredWidth: 14
            name: "check"
            size: 14
            color: Theme.brand
            opacity: root.current ? 1 : 0
        }
    }
}
