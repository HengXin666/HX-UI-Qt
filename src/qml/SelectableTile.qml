// SelectableTile: compact selectable tile for a grid of choices, like Clash Verge's proxy node cards:
// title, subtitle (type, tags), and a trailing value coloured by thresholds (e.g. latency in ms).
//   SelectableTile {
//       title: "香港 01"; subtitle: "Shadowsocks · UDP"; value: 84; unit: "ms"
//       thresholds: [200, 500]   // <= 200 success, <= 500 warning, above danger; <= 0 shows `emptyText`
//       selected: current === title; onClicked: current = title
//   }
// lowerIsBetter: false flips the colours (e.g. speed). busy shows a spinner instead of the value.
// No border at rest: a soft fill, a lighter one on hover; selected = the selected fill and an accent ring.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: tile
    property string title
    property string subtitle: ""
    property real value: -1
    property string unit: ""
    property string valueText: value > 0 ? Math.round(value) + (unit ? " " + unit : "") : emptyText
    property string emptyText: "—"
    property var thresholds: [200, 500]
    property bool lowerIsBetter: true
    property bool selected: false
    property bool busy: false
    property string iconName: ""

    readonly property color valueColor: {
        if (value <= 0)
            return Theme.textFaint;
        const good = lowerIsBetter ? value <= thresholds[0] : value >= thresholds[1];
        const ok = lowerIsBetter ? value <= thresholds[1] : value >= thresholds[0];
        return good ? Theme.textSecondary : ok ? Theme.warning : Theme.destructive;
    }

    implicitHeight: 54
    implicitWidth: 200
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.RadioButton
    Accessible.name: title

    background: Rectangle {
        radius: Theme.radiusLg
        color: tile.selected ? Theme.selected : tile.pressed ? Theme.pressed : tile.hovered ? Theme.accent : Theme.muted
        border.width: tile.selected ? 1.5 : 0
        border.color: Theme.brand
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Ripple { anchors.fill: parent; radius: parent.radius; control: tile; strength: 0.14 }
        FocusRing { shown: tile.visualFocus; radius: Theme.radiusLg + 3 }
    }
    contentItem: RowLayout {
        spacing: 10
        Icon { visible: tile.iconName !== ""; name: tile.iconName; size: 16; color: tile.selected ? Theme.textPrimary : Theme.textSecondary }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Text {
                id: titleText
                Layout.fillWidth: true
                text: tile.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: tile.subtitle
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
                elide: Text.ElideRight
            }
        }
        Spinner { visible: tile.busy; size: 14; running: visible }
        Text {
            visible: !tile.busy
            text: tile.valueText
            color: tile.valueColor
            font.pixelSize: Theme.fontSmall
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }
    leftPadding: 14
    rightPadding: 12
    Tooltip { text: tile.title; shown: tile.hovered && titleText.truncated }
}
