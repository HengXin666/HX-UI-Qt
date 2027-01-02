// WeekdayPicker: which days of the week, as a row of chips 一 二 三 四 五 六 日 (Monday first by default).
//   WeekdayPicker { days: [1, 2, 3, 4, 5]; onPicked: d => save(d) }   // 0 = 周日 … 6 = 周六, as cron counts
// `days` is kept in display order; `picked(days)` fires once per toggle. At least `minimum` days stay on (default
// 1: the last one cannot be turned off; 0 allows none). `firstDay: 0` starts the week on Sunday. `names` are the
// chip labels indexed by day (0 = Sunday). Keyboard: Tab to a chip, Space toggles it.
pragma ComponentBehavior: Bound
import QtQuick

Row {
    id: root
    property var days: [0, 1, 2, 3, 4, 5, 6]
    property int firstDay: 1
    property int minimum: 1
    property var names: [qsTr("日"), qsTr("一"), qsTr("二"), qsTr("三"), qsTr("四"), qsTr("五"), qsTr("六")]
    property int chipWidth: 30
    readonly property var order: [0, 1, 2, 3, 4, 5, 6].map(i => (i + firstDay) % 7)
    signal picked(var days)

    function isOn(d) { return (days || []).indexOf(d) >= 0; }
    function toggle(d) {
        const cur = days || [];
        const on = cur.indexOf(d) >= 0;
        if (on && cur.length <= minimum) return false;
        const next = on ? cur.filter(x => x !== d) : cur.concat([d]);
        days = order.filter(x => next.indexOf(x) >= 0);
        picked(days);
        return true;
    }

    spacing: 2
    Accessible.role: Accessible.Grouping
    Repeater {
        model: root.order
        Tag {
            required property int modelData
            objectName: "day" + modelData
            width: root.chipWidth
            text: root.names[modelData]
            selected: root.isOn(modelData)
            Accessible.role: Accessible.CheckBox
            Accessible.checked: selected
            onClicked: root.toggle(modelData)
        }
    }
}
