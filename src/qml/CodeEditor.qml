// CodeEditor: monospace plain-text editor with line numbers and an error line highlight (configs, YAML,
// JSON, scripts). No syntax colouring; NoWrap so gutter numbers match logical lines.
//   CodeEditor { text: config; errorLine: 12; errorText: "缩进不对"; onTextChanged: ... }
// errorLine is 1-based (-1 = none). readOnly makes it a viewer. Tab inserts `tabText` (two spaces).
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Rectangle {
    id: root
    property var contextMenu: null // replaces the built-in 剪切 / 复制 / 粘贴 / 全选 menu
    property alias text: area.text
    property alias readOnly: area.readOnly
    property alias placeholderText: area.placeholderText
    property alias textArea: area
    property int errorLine: -1
    property string errorText: ""
    property string tabText: "  "
    property int fontSize: Theme.fontSmall + 1

    readonly property real lineH: area.lineCount > 0 ? area.contentHeight / area.lineCount : fm.lineSpacing
    implicitWidth: 480
    implicitHeight: 260
    radius: Theme.radiusLg
    color: Theme.card // Codex code block: card fill, a hairline edge; focus turns the edge to the accent
    border.width: area.activeFocus ? 1 : Theme.hairline
    border.color: area.activeFocus ? Theme.focusRing : Theme.border
    clip: true
    Behavior on border.color { ColorAnimation { duration: Theme.durFast } }

    FontMetrics { id: fm; font: area.font }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 1
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            // gutter: one Text with every number, scrolled with the editor
            Item {
                Layout.fillHeight: true
                Layout.preferredWidth: Math.max(36, numbers.implicitWidth + 22)
                clip: true
                Rectangle {
                    visible: root.errorLine > 0 && root.errorLine <= area.lineCount
                    width: parent.width
                    height: root.lineH
                    y: area.topPadding + (root.errorLine - 1) * root.lineH - flick.contentY
                    color: Theme.destructiveSoft
                }
                Text {
                    id: numbers
                    x: parent.width - width - 10
                    y: area.topPadding - flick.contentY
                    text: {
                        let s = "";
                        for (let i = 1; i <= Math.max(1, area.lineCount); ++i)
                            s += (i > 1 ? "\n" : "") + i;
                        return s;
                    }
                    font: area.font
                    color: Theme.textFaint
                    horizontalAlignment: Text.AlignRight
                    lineHeightMode: Text.FixedHeight
                    lineHeight: root.lineH
                }
                Rectangle { anchors.right: parent.right; width: Theme.hairline; height: parent.height; color: Theme.divider }
            }
            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
                contentWidth: Math.max(width, area.implicitWidth)
                contentHeight: Math.max(height, area.implicitHeight)
                B.ScrollBar.vertical: ScrollBar {}
                B.ScrollBar.horizontal: ScrollBar {}

                // drawn under the content item (not inside it) so it spans the visible width however short
                // the lines are; follows vertical scrolling like the gutter
                Rectangle {
                    parent: flick
                    z: -1
                    visible: root.errorLine > 0 && root.errorLine <= area.lineCount
                    width: flick.width
                    height: root.lineH
                    y: area.topPadding + (root.errorLine - 1) * root.lineH - flick.contentY
                    color: Theme.destructiveSoft
                    Rectangle { width: 2; height: parent.height; color: Theme.destructive }
                }
                B.TextArea.flickable: B.TextArea {
                    id: area
                    font.family: Theme.fontMono
                    font.pixelSize: root.fontSize
                    color: Theme.foreground
                    placeholderTextColor: Theme.textFaint
                    selectionColor: Theme.brandSoft
                    selectedTextColor: Theme.foreground
                    selectByMouse: true
                    wrapMode: TextEdit.NoWrap
                    textFormat: TextEdit.PlainText
                    leftPadding: 10
                    rightPadding: 16
                    topPadding: 8
                    bottomPadding: 8
                    background: null
                    ContextMenuArea { anchors.fill: parent; textTarget: area; menu: root.contextMenu }
                    Keys.onTabPressed: event => {
                        if (readOnly) { event.accepted = false; return; }
                        insert(cursorPosition, root.tabText);
                    }
                }
            }
        }
        Rectangle {
            visible: root.errorLine > 0 && root.errorText.length > 0
            Layout.fillWidth: true
            implicitHeight: errRow.implicitHeight + 14
            color: "transparent" // quiet footer: a hairline and the tone only in the icon
            Rectangle { width: parent.width; height: Theme.hairline; color: Theme.divider }
            RowLayout {
                id: errRow
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8
                Icon { name: "circle-x"; size: 14; color: Theme.destructive }
                Text {
                    Layout.fillWidth: true
                    text: qsTr("第 %1 行: %2").arg(root.errorLine).arg(root.errorText)
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSmall
                    elide: Text.ElideRight
                }
            }
        }
    }
}
