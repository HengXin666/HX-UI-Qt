// ThemePreview: a small live window drawn in one variant's derived palette (HxThemeEngine dark / lightPalette), so
// the variant being edited can be seen even while the app shows the other one.
//   ThemePreview { variant: "light" }            // follows every edit to that variant
// Shows the sidebar step, a selected row, the three text levels, a primary button, the accent (toggle, link,
// focus ring), a soft card and the semantic colours, with the variant's radii and fonts.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string variant: Theme.dark ? "dark" : "light"
    readonly property var p: variant === "dark" ? Theme.engine.darkPalette : Theme.engine.lightPalette
    readonly property string sans: p.fontUi ? p.fontUi : Theme.fontSans

    implicitWidth: 440
    implicitHeight: 188
    radius: p.radiusLg
    color: p.background
    border.width: Theme.hairline
    border.color: p.border
    clip: true
    Behavior on color { ColorAnimation { duration: Theme.durBase } }

    // ---- sidebar ----
    Rectangle {
        id: side
        x: 1; y: 1
        width: 132; height: parent.height - 2
        radius: root.radius - 1
        color: root.p.sidebar
        Rectangle { anchors.right: parent.right; width: parent.radius; height: parent.height; color: parent.color }
        Column {
            x: Theme.space2; y: Theme.space3
            width: parent.width - 2 * Theme.space2
            spacing: 2
            Text { leftPadding: Theme.space2; bottomPadding: Theme.space1; text: qsTr("工作区"); color: root.p.textFaint; font.pixelSize: 10; font.family: root.sans }
            Repeater {
                model: [qsTr("概览"), qsTr("会话"), qsTr("设置")]
                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    width: parent.width; height: 24
                    radius: root.p.radiusMd
                    color: index === 1 ? root.p.selected : "transparent"
                    Text {
                        x: Theme.space2; anchors.verticalCenter: parent.verticalCenter
                        text: parent.modelData
                        color: parent.index === 1 ? root.p.textPrimary : root.p.textSecondary
                        font.pixelSize: 11; font.family: root.sans
                    }
                }
            }
        }
    }
    Rectangle { x: side.width + 1; y: 1; width: 1; height: parent.height - 2; color: root.p.divider }

    // ---- main ----
    ColumnLayout {
        x: side.width + 1 + Theme.space4
        y: Theme.space4
        width: root.width - x - Theme.space4
        spacing: Theme.space2
        Text { text: qsTr("标题 Aa"); color: root.p.textPrimary; font.pixelSize: 15; font.weight: Font.DemiBold; font.family: root.sans }
        Text {
            Layout.fillWidth: true
            text: qsTr("次级说明文字, 弱一级的提示.")
            color: root.p.textSecondary; font.pixelSize: 11; font.family: root.sans; elide: Text.ElideRight
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 40
            radius: root.p.radiusMd
            color: root.p.card
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space3
                anchors.rightMargin: Theme.space3
                spacing: Theme.space2
                Text { Layout.fillWidth: true; text: qsTr("自动更新"); color: root.p.textPrimary; font.pixelSize: 11; font.family: root.sans }
                Rectangle { // a toggle, on, in the accent
                    implicitWidth: 26; implicitHeight: 15; radius: 7.5
                    color: root.p.accent
                    Rectangle { x: parent.width - width - 2; y: 2; width: 11; height: 11; radius: 5.5; color: root.p.accentInk }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2
            Rectangle {
                implicitWidth: primaryLabel.implicitWidth + 20; implicitHeight: 24
                radius: root.p.radiusMd
                color: root.p.primary
                Text { id: primaryLabel; anchors.centerIn: parent; text: qsTr("继续"); color: root.p.primaryInk; font.pixelSize: 11; font.weight: Font.Medium; font.family: root.sans }
            }
            Rectangle {
                implicitWidth: ghostLabel.implicitWidth + 20; implicitHeight: 24
                radius: root.p.radiusMd
                color: "transparent"
                border.width: 2; border.color: root.p.focusRing
                Text { id: ghostLabel; anchors.centerIn: parent; text: qsTr("焦点"); color: root.p.textPrimary; font.pixelSize: 11; font.family: root.sans }
            }
            Text { text: qsTr("链接"); color: root.p.link; font.pixelSize: 11; font.underline: true; font.family: root.sans }
            Item { Layout.fillWidth: true }
            Repeater {
                model: ["success", "warning", "danger", "info"]
                delegate: Rectangle { required property string modelData; implicitWidth: 8; implicitHeight: 8; radius: 4; color: root.p[modelData] }
            }
        }
        Text { text: qsTr("弱文字 · 12:04"); color: root.p.textFaint; font.pixelSize: 10; font.family: root.sans }
    }
}
