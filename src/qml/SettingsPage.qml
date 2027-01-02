// SettingsPage: a whole settings screen, as Codex Settings: a section list on the left (search on top), the chosen
// section's groups of rows on the right in a capped, centred column. Typing in the search shows every matching row
// across all sections, grouped under their section; clearing it returns to the chosen section.
//   SettingsPage {
//       anchors.fill: parent
//       SettingsSection {
//           title: "通用"; iconName: "settings"
//           SettingsGroup { title: "启动"; SettingRow { title: "登录时启动"; ToggleSwitch {} } }
//       }
//       SettingsSection { title: "外观"; iconName: "palette"; SettingsGroup { ThemeEditor {} } }
//   }
// columnLayout: true (or a narrow page, < compactWidth) stacks every section in one column instead of the list.
// Keyboard: Ctrl+F focuses the search, Up / Down in the list switch sections, Esc clears the search.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Item {
    id: root
    default property alias sections: column.data
    property int currentIndex: 0
    property bool columnLayout: false
    property int compactWidth: 680
    property int navWidth: 212
    property int maxContentWidth: 720
    property alias query: search.text
    property string searchPlaceholder: qsTr("搜索设置")
    readonly property bool single: columnLayout || width < compactWidth
    readonly property bool searching: query.trim().length > 0
    readonly property var sectionItems: {
        column.children.length; // re-evaluate when sections come and go
        const out = [];
        for (let i = 0; i < column.children.length; ++i)
            if (typeof column.children[i].filter === "function" && column.children[i].title !== undefined)
                out.push(column.children[i]);
        return out;
    }
    property int matchCount: 0

    function refresh() {
        let total = 0;
        sectionItems.forEach((s, i) => {
            const n = s.filter(query);
            total += n;
            s.visible = searching ? n > 0 : (single || i === currentIndex);
        });
        matchCount = total;
    }
    function focusSearch() { search.forceActiveFocus(); search.selectAll(); }

    onQueryChanged: { refresh(); flick.contentY = 0; }
    onCurrentIndexChanged: { list.currentIndex = currentIndex; refresh(); flick.contentY = 0; if (!searching) enter.restart(); }
    onSingleChanged: refresh()
    onSectionItemsChanged: refresh()
    Component.onCompleted: refresh()

    Shortcut { sequences: [StandardKey.Find]; enabled: root.visible; onActivated: root.focusSearch() }

    // ---- section list ----
    ColumnLayout {
        id: nav
        visible: !root.single
        width: root.single ? 0 : root.navWidth
        height: parent.height
        spacing: Theme.space2
        SearchField {
            id: search
            Layout.fillWidth: true
            Layout.topMargin: Theme.space4
            Layout.leftMargin: Theme.space3
            Layout.rightMargin: Theme.space3
            size: "sm"
            placeholderText: root.searchPlaceholder
            Keys.onDownPressed: list.forceActiveFocus()
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            leftMargin: Theme.space3
            rightMargin: Theme.space3
            spacing: 1
            clip: true
            model: root.sectionItems
            onCurrentIndexChanged: root.currentIndex = currentIndex
            Component.onCompleted: currentIndex = root.currentIndex
            boundsBehavior: Flickable.StopAtBounds
            HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
            B.ScrollBar.vertical: ScrollBar {}
            activeFocusOnTab: true
            highlightFollowsCurrentItem: true
            highlightMoveDuration: Theme.durBase
            highlightMoveVelocity: -1
            highlightResizeDuration: 0
            highlight: Rectangle {
                radius: Theme.radiusMd
                color: Theme.selected
                opacity: root.searching ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                FocusRing { shown: list.activeFocus; radius: Theme.radiusMd + 3 }
            }
            delegate: Item {
                id: navItem
                required property var modelData
                required property int index
                readonly property bool current: index === root.currentIndex && !root.searching
                width: ListView.view.width - 2 * Theme.space3
                height: Theme.controlHeight
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.title
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusMd
                    color: navMouse.containsMouse && !navItem.current ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }
                MouseArea {
                    id: navMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Theme.clickCursor
                    onClicked: { search.clear(); root.currentIndex = navItem.index; }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space3
                    spacing: Theme.space3
                    Icon {
                        visible: navItem.modelData.iconName !== ""
                        name: navItem.modelData.iconName
                        size: 16
                        color: navItem.current ? Theme.textPrimary : Theme.textSecondary
                    }
                    Text {
                        Layout.fillWidth: true
                        text: navItem.modelData.title
                        color: navItem.current ? Theme.textPrimary : Theme.textSecondary
                        font.pixelSize: Theme.fontBody
                        font.weight: navItem.current ? Font.Medium : Font.Normal
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
    Divider { visible: !root.single; orientation: Qt.Vertical; x: nav.width; height: parent.height }

    // ---- content ----
    Flickable {
        id: flick
        x: root.single ? 0 : nav.width + 1
        width: root.width - x
        height: root.height
        clip: true
        contentHeight: content.implicitHeight + 2 * Theme.space6
        boundsBehavior: Flickable.StopAtBounds
        HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
        B.ScrollBar.vertical: ScrollBar {}
        ColumnLayout {
            id: content
            property real rise: 0
            width: Math.min(flick.width - 2 * Theme.space6, root.maxContentWidth)
            x: Math.round((flick.width - width) / 2)
            y: Theme.space6 + rise
            spacing: Theme.space8
            // single column: the search sits over the sections
            SearchField {
                visible: root.single
                Layout.fillWidth: true
                size: "sm"
                placeholderText: root.searchPlaceholder
                text: search.text
                onTextChanged: search.text = text
            }
            Text {
                visible: root.searching && root.matchCount === 0
                Layout.fillWidth: true
                Layout.topMargin: Theme.space8
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("没有与“%1”匹配的设置").arg(root.query.trim())
                color: Theme.textFaint
                font.pixelSize: Theme.fontBody
            }
            ColumnLayout {
                id: column
                Layout.fillWidth: true
                spacing: Theme.space8
            }
        }
        // a section switch: the column fades in and rises 8 px (reduced motion: at once)
        ParallelAnimation {
            id: enter
            NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: Theme.durBase; easing.type: Easing.OutCubic }
            NumberAnimation { target: content; property: "rise"; from: 8; to: 0; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }
    }
}
