// InsetGroup: a Codex-style inset grouped list: a rounded panel one tiny tonal step above the page, a 1 px low
// contrast hairline around it, and 1 px hairlines between rows that stop short of the panel edge. Flat: no shadow.
//   InsetGroup {
//       SettingRow { title: "半透明侧栏"; ToggleSwitch {} }
//       SettingRow { title: "对比度"; Slider { implicitWidth: 160 } }
//   }
//   InsetGroup { header: "浅色主题"; SettingRow { ... } }   // optional quiet header row inside the panel
// Rows are stacked with no spacing; every visible child with a `divider` property (SettingRow) gets one above it
// except the first, so hiding a row never leaves a double line. Rows bring their own height (SettingRow: ~44 px).
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string header: ""
    property int hpad: Theme.space4
    default property alias rows: body.data

    function relink() {
        let n = 0;
        for (let i = 0; i < body.children.length; ++i) {
            const row = body.children[i];
            if (row.divider === undefined)
                continue;
            row.divider = row.visible && n > 0;
            if (row.visible)
                ++n;
        }
    }

    Layout.fillWidth: true
    implicitWidth: col.implicitWidth + 2 * hpad
    implicitHeight: col.implicitHeight + 2 * Theme.hairline
    radius: Theme.radiusXl
    color: Theme.card
    border.width: Theme.hairline
    border.color: Theme.border
    Behavior on color { ColorAnimation { duration: Theme.durFast } }
    Component.onCompleted: relink()

    ColumnLayout {
        id: col
        x: root.hpad
        y: Theme.hairline
        width: root.width - 2 * root.hpad
        spacing: 0
        Text {
            visible: root.header.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            verticalAlignment: Text.AlignVCenter
            text: root.header
            color: Theme.textSecondary
            font.pixelSize: Theme.fontBody
            font.weight: Font.Medium
            elide: Text.ElideRight
            Accessible.role: Accessible.Heading
        }
        Rectangle { visible: root.header.length > 0; Layout.fillWidth: true; implicitHeight: Theme.hairline; color: Theme.divider }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 0
            onChildrenChanged: Qt.callLater(root.relink)
        }
    }
}
