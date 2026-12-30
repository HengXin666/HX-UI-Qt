// CheckCard: one check's verdict as a tile: icon, title, status pill, a few facts and a detail line.
//   CheckCard {
//       iconName: "globe"; title: "出口 IP"; tone: "danger"; statusText: "泄露"
//       facts: [{ label: "代理", value: "203.0.113.9 · JP" }, { label: "直连", value: "198.51.100.1 · CN", tone: "danger" }]
//       detail: "WebRTC 拿到的是直连地址"
//   }
// tone: success | warning | danger | neutral | info (as Badge); busy shows a spinner in place of the pill.
// interactive: hover, focus and clicked(); selected tints it like a chosen tile. A tone change animates.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: root
    property string iconName: ""
    property string title
    property string tone: "neutral"
    property string statusText: ""
    property var facts: []
    property string detail: ""
    property bool busy: false
    property bool interactive: false
    property bool selected: false

    readonly property color toneColor: tone === "danger" ? Theme.destructive : tone === "warning" ? Theme.warning
        : tone === "success" ? Theme.success : tone === "info" ? Theme.info : Theme.mutedForeground

    function factColor(t) {
        return t === "danger" ? Theme.destructive : t === "warning" ? Theme.warning
             : t === "success" ? Theme.success : t === "info" ? Theme.info : Theme.foreground;
    }

    implicitWidth: 260
    implicitHeight: body.implicitHeight + Theme.space4 * 2
    focusPolicy: interactive ? Qt.StrongFocus : Qt.NoFocus
    hoverEnabled: interactive
    Accessible.name: title + " " + statusText

    background: Rectangle {
        radius: Theme.radiusLg
        color: root.selected ? Theme.brandSoft : root.hovered ? Qt.tint(Theme.card, Theme.hover) : Theme.card
        border.width: 1
        border.color: root.selected ? Qt.rgba(Theme.brand.r, Theme.brand.g, Theme.brand.b, 0.55)
                    : root.tone === "danger" ? Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, 0.55)
                    : root.hovered ? Theme.borderStrong : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { ColorAnimation { duration: Theme.durBase } }
        clip: true
        // the tone as a strip along the top edge
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 3
            color: root.toneColor
            opacity: root.tone === "neutral" ? 0 : 0.9
            Behavior on color { ColorAnimation { duration: Theme.durBase } }
        }
        FocusRing { shown: root.visualFocus; radius: Theme.radiusLg + 3 }
        HoverHandler { enabled: root.interactive; cursorShape: Qt.PointingHandCursor }
    }

    contentItem: Item {
        ColumnLayout {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.space4
            spacing: Theme.space2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2
                Rectangle {
                    implicitWidth: 28; implicitHeight: 28; radius: 14
                    color: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, 0.14)
                    Behavior on color { ColorAnimation { duration: Theme.durBase } }
                    Icon { anchors.centerIn: parent; name: root.iconName || "circle-dot"; size: 15; color: root.toneColor }
                }
                Text {
                    Layout.fillWidth: true
                    text: root.title
                    color: Theme.foreground
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Spinner { visible: root.busy; size: 14 }
                Badge {
                    visible: !root.busy && root.statusText.length > 0
                    text: root.statusText
                    tone: root.tone
                    dot: true
                }
            }

            Repeater {
                model: root.facts
                delegate: RowLayout {
                    id: fact
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    Text {
                        Layout.preferredWidth: 52
                        text: fact.modelData.label || ""
                        color: Theme.textFaint
                        font.pixelSize: Theme.fontCaption
                        elide: Text.ElideRight
                    }
                    Text {
                        id: value
                        Layout.fillWidth: true
                        text: fact.modelData.value || "—"
                        color: root.factColor(fact.modelData.tone || "")
                        font.pixelSize: Theme.fontSmall
                        font.family: Theme.fontMono
                        elide: Text.ElideMiddle
                        HoverHandler { id: valueHover; enabled: value.truncated }
                        Tooltip { text: value.text; shown: valueHover.hovered && value.truncated }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.detail
                color: root.tone === "danger" ? root.toneColor : Theme.mutedForeground
                font.pixelSize: Theme.fontCaption
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                lineHeight: 1.15
            }
        }
    }
}
