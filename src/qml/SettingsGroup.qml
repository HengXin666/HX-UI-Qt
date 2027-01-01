// SettingsGroup: a titled block of setting rows inside a SettingsSection (Codex-style: a soft fill, rows split by
// hairlines, no border). Rows are SettingRow (or anything with `title` / `text` / optional `keywords`); the group
// draws the hairlines itself, so a row filtered out by the page's search leaves no double line.
//   SettingsGroup {
//       title: "启动"
//       SettingRow { title: "登录时启动"; text: "只在托盘"; ToggleSwitch {} }
//       SettingRow { title: "检查更新"; property string keywords: "update"; SegmentedControl { ... } }
//   }
// filter(query) shows the rows whose title, text or keywords contain the query and returns how many; the group
// hides when none do (`visible` is bound to hasMatches: a group that sets its own `visible` is not filtered).
// SettingsPage calls it; it is rarely called by hand. A row's own `visible` binding is replaced by the filter.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title: ""
    property string description: ""
    readonly property int matchCount: count
    property int count: 0
    property bool hasMatches: true
    default property alias rows: body.data

    function matches(item, q) {
        if (q.length === 0)
            return true;
        const hay = [item.title, item.text, item.keywords, root.title].filter(s => typeof s === "string").join(" ").toLowerCase();
        return q.toLowerCase().split(/\s+/).every(w => hay.indexOf(w) >= 0);
    }
    function filter(query) {
        const q = (query || "").trim();
        let n = 0;
        for (let i = 0; i < body.children.length; ++i) {
            const row = body.children[i];
            if (row.title === undefined)
                continue;
            const on = matches(row, q);
            row.visible = on;
            if (row.divider !== undefined)
                row.divider = on && n > 0;
            if (on)
                ++n;
        }
        count = n;
        hasMatches = n > 0;
        return n;
    }

    Layout.fillWidth: true
    visible: hasMatches
    spacing: Theme.space2
    Component.onCompleted: filter("")

    ColumnLayout {
        visible: root.title.length > 0 || root.description.length > 0
        Layout.fillWidth: true
        Layout.leftMargin: 2
        spacing: 2
        Text {
            visible: text.length > 0
            Layout.fillWidth: true
            text: root.title
            color: Theme.textPrimary
            font.pixelSize: Theme.fontBody
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            Accessible.role: Accessible.Heading
        }
        Text {
            visible: text.length > 0
            Layout.fillWidth: true
            text: root.description
            color: Theme.textSecondary
            font.pixelSize: Theme.fontSmall
            wrapMode: Text.Wrap
        }
    }
    Inset {
        Layout.fillWidth: true
        tone: "subtle"
        padding: Theme.space4
        spacing: Theme.space3
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: Theme.space3
        }
    }
}
