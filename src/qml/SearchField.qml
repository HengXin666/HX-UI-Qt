// SearchField: TextField with a search icon, a clear button and Esc to clear.
//   SearchField { placeholderText: "搜索节点"; onTextChanged: filter = text }
// focusField() focuses and selects it (bind a Ctrl+F Shortcut to it).
// Apple-style expanding search: on focus the field springs to `expandedWidth` and a panel grows out of it
// (ExpandTransition) with filter chips and suggestions; it folds back into the field when focus leaves.
//   SearchField { expandedWidth: 360; filters: ["文件", "命令", "设置"]; suggestions: ["主题", { text: "分栏", icon: "columns-2" }]
//                 onSuggestionPicked: s => open(s); onActiveFiltersChanged: refilter() }
// Up / Down move through the suggestions, Enter picks the current one (suggestionPicked(text)); clicking a chip
// toggles it in activeFilters. The panel shows only while the field has focus and there is something to offer.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

TextField {
    id: root
    property int expandedWidth: 0            // > 0: the width it springs to while focused
    property var suggestions: []             // strings or { text, icon }
    property var filters: []                 // chip labels
    property var activeFilters: []
    property int currentSuggestion: -1
    readonly property bool panelOpen: panel.visible
    signal suggestionPicked(string text)
    iconName: "search"
    placeholderText: qsTr("搜索")
    implicitWidth: activeFocus && expandedWidth > 0 ? expandedWidth : 220
    Behavior on implicitWidth { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeSpring } }
    function focusField() { forceActiveFocus(); selectAll(); }
    function textOf(s) { return typeof s === "string" ? s : (s && s.text) || ""; }
    function toggleFilter(f) {
        const on = activeFilters.indexOf(f) < 0;
        activeFilters = on ? activeFilters.concat([f]) : activeFilters.filter(x => x !== f);
    }
    function pick(i) {
        if (i < 0 || i >= suggestions.length)
            return;
        suggestionPicked(textOf(suggestions[i]));
        currentSuggestion = -1;
    }
    onSuggestionsChanged: currentSuggestion = -1
    Keys.onEscapePressed: event => {
        if (text.length) { clear(); event.accepted = true; } else { event.accepted = false; }
    }
    Keys.onDownPressed: if (suggestions.length) currentSuggestion = Math.min(suggestions.length - 1, currentSuggestion + 1)
    Keys.onUpPressed: if (suggestions.length) currentSuggestion = Math.max(-1, currentSuggestion - 1)
    Keys.onReturnPressed: event => { if (currentSuggestion >= 0) pick(currentSuggestion); else event.accepted = false; }
    IconButton {
        visible: root.text.length > 0
        iconName: "x"
        size: 22
        iconSize: 13
        tip: qsTr("清除")
        focusPolicy: Qt.NoFocus
        onClicked: { root.clear(); root.forceActiveFocus(); }
    }

    // kept out of `trailing` (the default property), which lays out the clear button
    readonly property ExpandTransition morph: ExpandTransition { origin: root; surface: root.panel.background ? root.panel.background.parent : null }
    readonly property B.Popup panel: B.Popup {
        parent: root
        y: root.height + Theme.space1
        width: root.width
        padding: Theme.space2
        focus: false
        closePolicy: B.Popup.NoAutoClose
        visible: root.activeFocus && (root.suggestions.length > 0 || root.filters.length > 0)
        enter: root.morph.enter
        exit: root.morph.exit
        background: PopupSurface { radius: Theme.radiusLg; liquid: true }
        contentItem: ColumnLayout {
            spacing: Theme.space1
            Flow {
                visible: root.filters.length > 0
                Layout.fillWidth: true
                Layout.margins: Theme.space1
                spacing: Theme.space1
                Repeater {
                    model: root.filters
                    Tag {
                        required property string modelData
                        text: modelData
                        focusPolicy: Qt.NoFocus
                        selected: root.activeFilters.indexOf(modelData) >= 0
                        onClicked: root.toggleFilter(modelData)
                    }
                }
            }
            Repeater {
                model: root.suggestions
                delegate: Rectangle {
                    id: sug
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: Theme.controlHeight
                    radius: Theme.radiusMd
                    color: root.currentSuggestion === index ? Theme.popoverHover : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.space2
                        anchors.rightMargin: Theme.space2
                        spacing: Theme.space2
                        Icon { name: (typeof sug.modelData === "string" ? "" : sug.modelData.icon) || "search"; size: 14; color: Theme.textFaint }
                        Text { Layout.fillWidth: true; text: root.textOf(sug.modelData); color: Theme.textPrimary
                               font.pixelSize: Theme.fontBody; elide: Text.ElideRight }
                    }
                    HoverHandler { onHoveredChanged: if (hovered) root.currentSuggestion = sug.index }
                    TapHandler { onTapped: root.pick(sug.index) }
                }
            }
        }
    }
}
