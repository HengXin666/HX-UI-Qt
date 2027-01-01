// MediaOptionList: Bilibili-style compact list inside a MediaPopup: one row per option, the current one in the
// brand colour, rows light up on hover.
//   MediaOptionList { model: [{ text: "2.0x", value: 2 }, { text: "1.0x", value: 1 }]; current: player.speed
//                     onPicked: v => player.speed = v }
// Entries are { text, value, checked? }: a row is current when `checked` is true, else when value equals
// `current` (numbers to 0.001). `title` adds a caption row above. align: Text.AlignHCenter or Text.AlignLeft.
import QtQuick
import QtQuick.Controls.Basic as B

Column {
    id: root
    property var model: []
    property var current
    property string title: ""
    property int align: Text.AlignHCenter
    property int minWidth: 80
    signal picked(var value, int index)

    function isCurrent(e) {
        if (e.checked !== undefined)
            return !!e.checked;
        if (typeof e.value === "number" && typeof current === "number")
            return Math.abs(e.value - current) < 0.001;
        return e.value === current;
    }
    readonly property real rowWidth: {
        let w = minWidth;
        for (let i = 0; i < rows.count; ++i)
            if (rows.itemAt(i))
                w = Math.max(w, rows.itemAt(i).implicitWidth);
        return Math.max(w, caption.visible ? caption.implicitWidth + 2 * Theme.space3 : 0);
    }

    spacing: 0
    Text {
        id: caption
        visible: root.title.length > 0
        width: root.rowWidth
        height: visible ? 26 : 0
        leftPadding: Theme.space3
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: root.align === Text.AlignLeft ? Text.AlignLeft : Text.AlignHCenter
        text: root.title
        color: Theme.mediaInkMuted
        font.pixelSize: Theme.fontCaption
    }
    Repeater {
        id: rows
        model: root.model
        delegate: B.AbstractButton {
            id: row
            required property var modelData
            required property int index
            readonly property bool current: root.isCurrent(modelData)
            implicitWidth: label.implicitWidth + 2 * Theme.space5
            width: root.rowWidth
            height: 30
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.name: modelData.text
            onClicked: root.picked(modelData.value, index)
            background: Rectangle {
                Ripple { anchors.fill: parent; radius: parent.radius; control: row; color: Theme.mediaInk; strength: 0.18 }
                radius: Theme.radiusSm - 2
                color: row.pressed ? Theme.mediaHover : row.hovered ? Qt.rgba(Theme.mediaHover.r, Theme.mediaHover.g, Theme.mediaHover.b, Theme.mediaHover.a * 0.7) : "transparent"
                FocusRing { shown: row.visualFocus; radius: parent.radius + 2 }
            }
            contentItem: Text {
                id: label
                leftPadding: root.align === Text.AlignLeft ? Theme.space3 : 0
                text: row.modelData.text
                elide: Text.ElideRight
                horizontalAlignment: root.align
                verticalAlignment: Text.AlignVCenter
                color: row.current ? Theme.brand : Theme.mediaInk
                font.pixelSize: Theme.fontBody
                font.weight: row.current ? Font.DemiBold : Font.Normal
                font.features: { "tnum": 1 }
            }
        }
    }
}
