// Inspector: the property panel for a Workbench: grouped key / value rows, collapsible groups, copyable values.
//   Workbench {
//       title: "检查器"
//       Inspector {
//           groups: [
//               { title: "选中", rows: [ { key: "名称", value: "photo-1.jpg" }, { key: "大小", value: "1.2 MB" } ] },
//               { title: "颜色", collapsed: true, rows: [ { key: "background", value: "#181818", mono: true } ] }
//           ]
//           onCopied: (key, value) => window.toast("已复制 " + key)
//       }
//   }
// Row fields: key, value, mono (monospace value), swatch (true = colour chip before the value; a #rrggbb value
// gets one anyway), copyable (default: the Inspector's `copyable`). Group fields: title, rows, collapsed (initial).
// Keyboard: Tab reaches each group header (Space / Enter folds it) and each copyable row (Enter or Ctrl+C copies);
// Up / Down walk the rows. Folding animates the group's height; the fold state survives new `groups` values.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var groups: []
    property bool copyable: true
    property real keyFraction: 0.42 // the key column's share of the width
    property var folded: ({})       // title -> bool, set by the user; falls back to the group's `collapsed`
    property string copiedId: ""
    signal copied(string key, string value)

    function isFolded(g) { return folded[g.title] !== undefined ? folded[g.title] : g.collapsed === true; }
    function toggle(g) {
        const f = Object.assign({}, folded);
        f[g.title] = !isFolded(g);
        folded = f;
    }
    function copy(id, key, value) {
        HxUtil.copyText(value);
        copiedId = id;
        copiedTimer.restart();
        copied(key, value);
    }

    Layout.fillWidth: true
    spacing: Theme.space1
    Timer { id: copiedTimer; interval: 1400; onTriggered: root.copiedId = "" }

    Repeater {
        model: root.groups
        delegate: ColumnLayout {
            id: group
            required property var modelData
            required property int index
            readonly property bool open: !root.isFolded(modelData)
            Layout.fillWidth: true
            spacing: 0

            // ---- header ----
            Item {
                id: header
                Layout.fillWidth: true
                implicitHeight: Theme.controlHeightSm
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: group.modelData.title
                Keys.onSpacePressed: root.toggle(group.modelData)
                Keys.onReturnPressed: root.toggle(group.modelData)
                Keys.onEnterPressed: root.toggle(group.modelData)
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusSm
                    color: headerMouse.containsMouse ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }
                FocusRing { shown: header.activeFocus; radius: Theme.radiusSm + 3 }
                MouseArea {
                    id: headerMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggle(group.modelData)
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 2
                    anchors.rightMargin: Theme.space2
                    spacing: Theme.space1
                    Icon {
                        name: "chevron-right"
                        size: 14
                        color: Theme.textFaint
                        rotation: group.open ? 90 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: group.modelData.title
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fontSmall
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: !group.open
                        text: (group.modelData.rows || []).length
                        color: Theme.textFaint
                        font.pixelSize: Theme.fontCaption
                    }
                }
            }

            // ---- rows (height animates when folding) ----
            Item {
                id: bodyClip
                Layout.fillWidth: true
                Layout.bottomMargin: group.open ? Theme.space2 : 0
                implicitHeight: group.open ? rows.implicitHeight : 0
                clip: true
                Behavior on implicitHeight { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
                Column {
                    id: rows
                    width: parent.width
                    opacity: group.open ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    Repeater {
                        model: group.modelData.rows || []
                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property string rid: group.index + ":" + index
                            readonly property string val: String(modelData.value === undefined ? "" : modelData.value)
                            readonly property bool canCopy: modelData.copyable !== undefined ? modelData.copyable : root.copyable
                            readonly property bool isColor: modelData.swatch === true || /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(val)
                            readonly property bool done: root.copiedId === rid
                            width: rows.width
                            height: Math.max(Theme.rowHeight - 6, valueText.implicitHeight + 8)
                            activeFocusOnTab: canCopy && group.open
                            Accessible.role: Accessible.StaticText
                            Accessible.name: modelData.key + " " + val
                            Keys.onReturnPressed: if (canCopy) root.copy(rid, modelData.key, val)
                            Keys.onEnterPressed: if (canCopy) root.copy(rid, modelData.key, val)
                            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
                            Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
                            Keys.onPressed: event => {
                                if (canCopy && event.matches(StandardKey.Copy)) { root.copy(rid, modelData.key, val); event.accepted = true; }
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.radiusSm
                                color: rowMouse.containsMouse && row.canCopy ? Theme.hover : "transparent"
                                Behavior on color { ColorAnimation { duration: Theme.durFast } }
                            }
                            FocusRing { shown: row.activeFocus; anchors.margins: -1; radius: Theme.radiusSm + 1 }
                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: row.canCopy ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: if (row.canCopy) root.copy(row.rid, row.modelData.key, row.val)
                            }
                            Text {
                                id: keyText
                                x: Theme.space2 + 14
                                width: (row.width - x) * root.keyFraction - Theme.space2
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.modelData.key
                                color: Theme.textSecondary
                                font.pixelSize: Theme.fontSmall
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                id: chip
                                visible: row.isColor
                                x: keyText.x + keyText.width + Theme.space2
                                anchors.verticalCenter: parent.verticalCenter
                                width: 12; height: 12; radius: 3
                                color: row.isColor ? row.val : "transparent"
                                border.width: Theme.hairline
                                border.color: Theme.border
                            }
                            Text {
                                id: valueText
                                x: row.isColor ? chip.x + chip.width + 6 : keyText.x + keyText.width + Theme.space2
                                width: row.width - x - Theme.space2 - 18
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.val
                                color: Theme.textPrimary
                                font.pixelSize: Theme.fontSmall
                                font.family: row.modelData.mono ? Theme.fontMono : Theme.fontSans
                                elide: row.modelData.mono ? Text.ElideMiddle : Text.ElideRight
                            }
                            Icon {
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.space2
                                anchors.verticalCenter: parent.verticalCenter
                                name: row.done ? "check" : "copy"
                                size: 13
                                color: row.done ? Theme.success : Theme.textFaint
                                opacity: row.done || (row.canCopy && (rowMouse.containsMouse || row.activeFocus)) ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                            }
                        }
                    }
                }
            }
        }
    }
}
