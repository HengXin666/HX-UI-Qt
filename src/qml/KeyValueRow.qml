// KeyValueRow: label on the left, value on the right, optional copy button (shows a check for 1.5 s).
//   KeyValueRow { key: "监听地址"; value: "127.0.0.1:7890"; mono: true; copyable: true }
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string key
    property string value
    property bool mono: false
    property bool copyable: false
    property color valueColor: Theme.foreground
    property int keyMaxWidth: 220 // longer keys elide
    signal copied()
    Layout.fillWidth: true
    spacing: Theme.space3
    Layout.minimumHeight: 32

    Text {
        text: root.key
        color: Theme.mutedForeground
        font.pixelSize: Theme.fontBody
        Layout.maximumWidth: root.keyMaxWidth
        elide: Text.ElideRight
    }
    Text {
        id: valueText
        Layout.fillWidth: true
        text: root.value
        color: root.valueColor
        font.pixelSize: root.mono ? Theme.fontSmall + 0.5 : Theme.fontBody
        font.family: root.mono ? Theme.fontMono : Theme.fontSans
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideMiddle
    }
    IconButton {
        id: copyBtn
        visible: root.copyable
        property bool done: false
        iconName: done ? "check" : "copy"
        active: done
        size: 26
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
