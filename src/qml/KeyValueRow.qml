// KeyValueRow: label on the left, value on the right, optional copy button (shows a check for 1.5 s).
// The key keeps its width (up to keyMaxWidth) and is never covered; a long value shrinks first and elides
// (in the middle when mono), with the full text in a tooltip, or wraps onto more lines with `wrap`.
//   KeyValueRow { key: "监听地址"; value: "127.0.0.1:7890"; mono: true; copyable: true }
//   KeyValueRow { key: "版本"; value: coreVersion; mono: true; wrap: true }
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string key
    property string value
    property bool mono: false
    property bool copyable: false
    property bool wrap: false
    property color valueColor: Theme.textPrimary
    property int keyMaxWidth: 220 // longer keys elide
    signal copied()
    Layout.fillWidth: true
    spacing: Theme.space3
    Layout.minimumHeight: Theme.controlHeight

    Text {
        id: keyText
        text: root.key
        color: Theme.textSecondary
        font.pixelSize: Theme.fontBody
        elide: Text.ElideRight
        // natural widths from metrics: an elided Text reports a smaller implicitWidth, which would feed back
        readonly property real keyWidth: Math.min(Math.ceil(keyMetrics.advanceWidth) + 1, root.keyMaxWidth)
        TextMetrics { id: keyMetrics; font: keyText.font; text: root.key }
        Layout.minimumWidth: keyWidth
        Layout.preferredWidth: keyWidth
        Layout.maximumWidth: keyWidth
        Layout.alignment: root.wrap ? Qt.AlignTop : Qt.AlignVCenter
        Layout.topMargin: root.wrap ? 7 : 0
    }
    Text {
        id: valueText
        // a long value must not widen the row (and the card around it); it takes what the key leaves
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: Math.min(Math.ceil(valueMetrics.advanceWidth) + 1, 240)
        TextMetrics { id: valueMetrics; font: valueText.font; text: root.value }
        Layout.alignment: Qt.AlignVCenter
        Layout.topMargin: root.wrap ? 7 : 0
        Layout.bottomMargin: root.wrap ? 7 : 0
        text: root.value
        color: root.valueColor
        font.pixelSize: root.mono ? Theme.fontSmall + 0.5 : Theme.fontBody
        font.family: root.mono ? Theme.fontMono : Theme.fontSans
        horizontalAlignment: Text.AlignRight
        wrapMode: !root.wrap ? Text.NoWrap : root.mono ? Text.WrapAnywhere : Text.WrapAtWordBoundaryOrAnywhere
        elide: root.wrap ? Text.ElideNone : root.mono ? Text.ElideMiddle : Text.ElideRight
        HoverHandler { id: valueHover; enabled: valueText.truncated }
        Tooltip { text: root.value; shown: valueHover.hovered && valueText.truncated }
    }
    IconButton {
        id: copyBtn
        visible: root.copyable
        property bool done: false
        iconName: done ? "check" : "copy"
        active: done
        size: Theme.controlHeightSm - 2
        iconSize: 14
        tip: done ? qsTr("已复制") : qsTr("复制")
        onClicked: {
            HxUtil.copyText(root.value);
            done = true;
            resetTimer.restart();
            root.copied();
        }
        Timer { id: resetTimer; interval: 1500; onTriggered: copyBtn.done = false }
    }
}
