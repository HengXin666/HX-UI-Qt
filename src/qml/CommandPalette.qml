// CommandPalette: the Ctrl+K panel. A centred floating panel over a scrim: a search line, grouped results with
// icons and shortcut hints, fuzzy filtering as you type (HxFuzzy), Up / Down (or Ctrl+N / Ctrl+P) to move, Enter
// to run, Esc to close. Opens with a fade and a 0.98 -> 1 scale; the selection block slides between rows.
//   CommandPalette {
//       id: palette
//       placeholderText: "搜索页面和命令…"
//       model: [
//           { group: "页面", title: "按钮", icon: "square", keywords: "button", action: () => page = 3 },
//           { group: "命令", title: "切换暗色", icon: "moon", shortcut: "Ctrl+Shift+L", action: toggleTheme },
//           { group: "命令", title: "收起侧栏", subtitle: "Sidebar", icon: "panel-left", action: () => ... }
//       ]
//       onTriggered: item => console.log(item.title)   // after the item's own action ran
//   }
//   AppWindow { commandPalette: palette }   // Ctrl+K opens it; or palette.open() / palette.open("主题")
// Item fields: title (required), group, icon, subtitle, shortcut ("Ctrl+K" shows as keycaps), keywords (matched
// but not shown), action (called on Enter / click), enabled (false = shown dimmed, not runnable).
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.Popup {
    id: root
    property var model: []
    property string placeholderText: qsTr("搜索命令…")
    property string emptyText: qsTr("没有匹配的结果")
    property bool showHints: true
    property int maxListHeight: 360
    property alias query: input.text
    readonly property int currentIndex: list.currentIndex
    readonly property var results: HxFuzzy.rank((model || []).map((m, i) => { const c = Object.assign({ _i: i }, m); delete c.action; return c; }),
                                                input.text, ["title", "keywords", "subtitle", "group"], "group")
    signal triggered(var item)
    onResultsChanged: first()

    function open(text) {
        input.text = text || "";
        first();
        visible = true;
    }
    function runnable(i) { return i >= 0 && i < results.length && results[i].enabled !== false; }
    // step through the rows, skipping disabled ones (wraps around)
    function move(step) {
        const n = results.length;
        for (let k = 1, i = list.currentIndex; k <= n; ++k) {
            i = (i + step + n) % n;
            if (runnable(i)) { list.currentIndex = i; return; }
        }
    }
    function first() {
        list.currentIndex = 0;
        if (!runnable(0))
            move(1);
    }
    function trigger(i) {
        if (i < 0 || i >= results.length)
            return;
        const item = model[results[i]._i];
        if (item.enabled === false)
            return;
        close();
        if (typeof item.action === "function")
            item.action();
        triggered(item);
    }
    // the title with the matched characters in bold (StyledText; the rest escaped)
    function marked(text, matches) {
        const esc = c => c === "<" ? "&lt;" : c === ">" ? "&gt;" : c === "&" ? "&amp;" : c;
        if (!matches || matches.length === 0)
            return text.split("").map(esc).join("");
        const hit = new Set(matches);
        let out = "";
        for (let k = 0; k < text.length; ++k)
            out += hit.has(k) ? "<b>" + esc(text[k]) + "</b>" : esc(text[k]);
        return out;
    }

    parent: B.Overlay.overlay
    modal: true
    focus: true
    width: Math.min(580, parent ? parent.width - 2 * Theme.space6 : 580)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round(parent.height * 0.14) : 0
    padding: 0
    closePolicy: B.Popup.CloseOnEscape | B.Popup.CloseOnPressOutside
    onOpened: input.forceActiveFocus()
    onClosed: input.text = ""

    B.Overlay.modal: Rectangle { color: Theme.scrim }
    background: PopupSurface { radius: Theme.radiusXl; elevation: 2; liquid: true }
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.98; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }
    }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.durFast } }

    contentItem: ColumnLayout {
        spacing: 0
        // ---- search line ----
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.controlHeightLg + Theme.space3
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            spacing: Theme.space3
            Icon { name: "search"; size: 16; color: Theme.textFaint }
            TextInput {
                id: input
                Layout.fillWidth: true
                color: Theme.textPrimary
                selectionColor: Theme.accentSoft
                selectedTextColor: Theme.textPrimary
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontLarge
                clip: true
                Accessible.role: Accessible.EditableText
                Accessible.name: root.placeholderText
                Keys.onUpPressed: root.move(-1)
                Keys.onDownPressed: root.move(1)
                Keys.onReturnPressed: root.trigger(list.currentIndex)
                Keys.onEnterPressed: root.trigger(list.currentIndex)
                Keys.onPressed: event => {
                    if (event.modifiers & Qt.ControlModifier && (event.key === Qt.Key_N || event.key === Qt.Key_P)) {
                        root.move(event.key === Qt.Key_N ? 1 : -1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                        const step = Math.max(1, Math.floor(list.height / Theme.controlHeightLg));
                        list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + (event.key === Qt.Key_PageDown ? step : -step)));
                        if (!root.runnable(list.currentIndex))
                            root.move(event.key === Qt.Key_PageDown ? 1 : -1);
                        event.accepted = true;
                    }
                }
                Text {
                    anchors.fill: parent
                    visible: input.text.length === 0
                    text: root.placeholderText
                    color: Theme.textFaint
                    font: input.font
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
            }
        }
        Divider {}
        // ---- results ----
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: count === 0 ? 0 : Math.min(contentHeight + 2 * Theme.space2, root.maxListHeight)
            topMargin: Theme.space2
            bottomMargin: Theme.space2
            leftMargin: Theme.space2
            rightMargin: Theme.space2
            clip: true
            model: root.results
            boundsBehavior: Flickable.StopAtBounds
            HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
            keyNavigationEnabled: false
            highlightFollowsCurrentItem: true
            highlightMoveDuration: Theme.durFast
            highlightMoveVelocity: -1
            highlightResizeDuration: 0
            layer.enabled: GraphicsInfo.api === GraphicsInfo.Software && contentHeight > height // software: clip icons
            B.ScrollBar.vertical: ScrollBar {}
            highlight: Rectangle { radius: Theme.radiusMd; color: Theme.popoverHover }
            section.property: "group"
            section.delegate: Text {
                required property string section
                width: ListView.view.width - 2 * Theme.space2
                height: section.length ? implicitHeight : 0
                leftPadding: Theme.space3
                topPadding: Theme.space2
                bottomPadding: 6
                visible: section.length > 0
                text: section
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
                font.weight: Font.Medium
            }
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem
                readonly property bool runnable: modelData.enabled !== false
                width: ListView.view.width - 2 * Theme.space2
                height: Theme.controlHeightLg
                opacity: runnable ? 1 : 0.45
                Accessible.role: Accessible.MenuItem
                Accessible.name: modelData.title
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: row.runnable ? Theme.clickCursor : Qt.ArrowCursor
                    // only a real pointer move selects: the list scrolling under a resting pointer must not
                    onPositionChanged: if (!row.current && row.runnable) list.currentIndex = row.index
                    onClicked: root.trigger(row.index)
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space3
                    spacing: Theme.space3
                    Icon {
                        visible: (row.modelData.icon || "") !== ""
                        name: row.modelData.icon || ""
                        size: 16
                        color: row.current ? Theme.textPrimary : Theme.textSecondary
                    }
                    Text {
                        text: root.marked(row.modelData.title, row.modelData.matches)
                        textFormat: Text.StyledText
                        color: Theme.textPrimary
                        font.pixelSize: Theme.fontBody
                        elide: Text.ElideRight
                        Layout.maximumWidth: row.width * 0.6
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: row.modelData.subtitle || ""
                        color: Theme.textFaint
                        font.pixelSize: Theme.fontSmall
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillWidth: true; visible: !(row.modelData.subtitle) }
                    Keycaps { keys: row.modelData.shortcut || "" }
                }
            }
        }
        Text {
            visible: list.count === 0
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.controlHeightLg * 2
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.emptyText
            color: Theme.textFaint
            font.pixelSize: Theme.fontBody
        }
        // ---- key hints ----
        Divider { visible: root.showHints }
        RowLayout {
            visible: root.showHints
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.controlHeight
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            spacing: Theme.space4
            Text {
                Layout.fillWidth: true
                text: list.count > 0 ? qsTr("%1 项").arg(list.count) : ""
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
            }
            Repeater {
                model: [["↑↓", qsTr("选择")], ["↵", qsTr("执行")], ["Esc", qsTr("关闭")]]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 6
                    Keycaps { keys: parent.modelData[0] }
                    Text { text: parent.modelData[1]; color: Theme.textFaint; font.pixelSize: Theme.fontCaption }
                }
            }
        }
    }

    // a shortcut as small keycaps: "Ctrl+Shift+K" -> [Ctrl] [Shift] [K]
    component Keycaps: Row {
        property string keys
        visible: keys.length > 0
        spacing: 3
        Repeater {
            model: parent.keys.length ? parent.keys.split("+") : []
            delegate: Rectangle {
                required property string modelData
                width: Math.max(18, cap.implicitWidth + 10)
                height: 18
                radius: Theme.radiusSm
                color: "transparent"
                border.width: Theme.hairline
                border.color: Theme.border
                Text {
                    id: cap
                    anchors.centerIn: parent
                    text: parent.modelData
                    color: Theme.textFaint
                    font.pixelSize: Theme.fontCaption
                    font.family: Theme.fontSans
                }
            }
        }
    }
}
