// TimePicker: a time of day. A button showing HH:MM (24 h); clicking opens an hour grid and a row of minutes.
//   TimePicker { hour: 2; minute: 0; onPicked: (h, m) => save(h, m) }
// `picked(hour, minute)` fires once per change (set, a click, a key), never for a binding or the same time.
// Keys on the button: Up / Down step by `step` minutes (wrapping at midnight), PageUp / PageDown by an hour,
// Space / Enter open the popup. In the popup Tab moves over the hours and minutes, Space picks, Esc closes.
// `minuteChoices` are the minutes offered; a current minute not among them is added so it shows as chosen.
// Picking a minute closes the popup (the hour stays open for a second pick).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Button {
    id: picker
    property int hour: 0
    property int minute: 0
    property int step: 15
    property var minuteChoices: [0, 10, 15, 20, 30, 40, 45, 50]
    readonly property bool popupOpen: pop.opened
    signal picked(int hour, int minute)

    function pad(n) { return (n < 10 ? "0" : "") + n; }
    function set(h, m) {
        h = ((h % 24) + 24) % 24;
        m = ((m % 60) + 60) % 60;
        if (h === hour && m === minute) return;
        hour = h;
        minute = m;
        picked(h, m);
    }
    function stepBy(delta) {
        const t = (((hour * 60 + minute + delta) % 1440) + 1440) % 1440;
        set(Math.floor(t / 60), t % 60);
    }
    function open() { pop.open(); }
    function close() { pop.close(); }

    size: "sm"
    variant: "outline"
    iconName: "clock"
    text: pad(hour) + ":" + pad(minute)
    font.features: { "tnum": 1 }
    Accessible.name: text
    onClicked: pop.opened ? pop.close() : pop.open()
    Keys.onUpPressed: stepBy(step)
    Keys.onDownPressed: stepBy(-step)
    Keys.onPressed: e => {
        if (e.key === Qt.Key_PageUp || e.key === Qt.Key_PageDown) {
            stepBy(e.key === Qt.Key_PageUp ? 60 : -60);
            e.accepted = true;
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            pop.opened ? pop.close() : pop.open();
            e.accepted = true;
        }
    }

    B.Popup {
        id: pop
        objectName: "timePopup"
        y: picker.height + Theme.space1
        margins: Theme.space2 // kept inside the window (moved left / up near an edge)
        padding: Theme.space3
        modal: false
        focus: true
        closePolicy: B.Popup.CloseOnEscape | B.Popup.CloseOnPressOutsideParent
        background: PopupSurface { radius: Theme.radiusLg }
        onOpened: hours.itemAt(picker.hour)?.forceActiveFocus(Qt.TabFocusReason)
        // keyboard focus goes back to the button when it was inside the popup (not after a click elsewhere)
        property bool refocus: false
        onAboutToHide: refocus = activeFocus
        onClosed: if (refocus && picker.visible) picker.forceActiveFocus()
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
            NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }
        exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast } }
        contentItem: ColumnLayout {
            spacing: Theme.space2
            Text { text: qsTr("小时"); color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption }
            GridLayout {
                columns: 6
                rowSpacing: Theme.space1
                columnSpacing: Theme.space1
                Repeater {
                    id: hours
                    model: 24
                    Tag {
                        required property int index
                        objectName: "hour" + index
                        Layout.preferredWidth: 40
                        text: picker.pad(index)
                        selected: index === picker.hour
                        onClicked: picker.set(index, picker.minute)
                    }
                }
            }
            Text { text: qsTr("分钟"); color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption }
            Flow {
                Layout.fillWidth: true
                Layout.maximumWidth: 6 * 40 + 5 * Theme.space1
                spacing: Theme.space1
                Repeater {
                    model: picker.minuteChoices.indexOf(picker.minute) >= 0 ? picker.minuteChoices
                           : picker.minuteChoices.concat([picker.minute]).sort((a, b) => a - b)
                    Tag {
                        required property int modelData
                        objectName: "minute" + modelData
                        width: 40
                        text: picker.pad(modelData)
                        selected: modelData === picker.minute
                        onClicked: { picker.set(picker.hour, modelData); pop.close(); }
                    }
                }
            }
        }
    }
}
