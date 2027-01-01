// LatencyPill: a node's delay as quiet tinted figures (no pill at rest, a hover fill); click to (re)test.
//   delay: ms; 0 = untested ("—"); < 0 or "timeout" = 超时.  testing: spinner while a test runs.  size: sm | md
//   tiers: < 200 success, 200-299 lime, 300-499 warning, >= 500 orange, timeout destructive, untested neutral
//   quiet: untested and timeout become a calm grey outline, for grids where many nodes are dead
//   LatencyPill { delay: node.delay; testing: node.busy; onClicked: api.test(node.name) }
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.AbstractButton {
    id: root
    property var delay: 0
    property bool testing: false
    property string size: "md"
    property string tip: "" // overrides the default hint
    property bool quiet: false

    readonly property bool timedOut: delay === "timeout" || Number(delay) < 0
    readonly property int ms: timedOut ? 0 : Math.max(0, Math.round(Number(delay) || 0))
    readonly property string tier: timedOut ? "timeout" : ms === 0 ? "untested" : ms < 200 ? "fast"
        : ms < 300 ? "fair" : ms < 500 ? "medium" : "slow"
    readonly property bool calm: quiet && (tier === "timeout" || tier === "untested")
    readonly property color tone: calm ? (hovered ? Theme.mutedForeground : Theme.textFaint)
        : tier === "fast" ? Theme.success : tier === "fair" ? Theme.latencyFair
        : tier === "medium" ? Theme.warning : tier === "slow" ? Theme.latencySlow
        : tier === "timeout" ? Theme.destructive : Theme.textFaint
    readonly property bool small: size === "sm"

    implicitHeight: small ? 18 : 22
    implicitWidth: Math.max(small ? 44 : 56, row.implicitWidth + (small ? 12 : 16))
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.name: hint.text

    background: Rectangle {
        Ripple { anchors.fill: parent; radius: parent.radius; control: root }
        id: bg
        radius: Theme.radiusSm
        color: root.pressed ? Theme.pressed : root.hovered ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        FocusRing { shown: root.visualFocus; radius: parent.radius + 3 }
    }

    contentItem: Item {
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 4
            Spinner {
                visible: root.testing
                running: visible
                size: root.small ? 9 : 11
                color: root.tone
            }
            Rectangle { // a small status dot carries the tier; the figures stay readable ink
                visible: !root.testing && !root.calm && root.tier !== "untested"
                implicitWidth: 6; implicitHeight: 6; radius: 3
                color: root.tone
                Behavior on color { ColorAnimation { duration: Theme.durBase } }
            }
            Text {
                text: root.tier === "timeout" ? qsTr("超时") : root.tier === "untested" ? "—" : root.ms + (root.small ? "" : " ms")
                color: root.calm || root.tier === "untested" ? root.tone : root.tier === "timeout" ? Theme.destructive : Theme.textSecondary
                opacity: root.testing ? 0.55 : 1
                font.pixelSize: root.small ? Theme.fontCaption : Theme.fontSmall
                font.weight: Font.Medium
                font.features: { "tnum": 1 }
                Behavior on color { ColorAnimation { duration: Theme.durBase } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            }
        }
    }

    Tooltip {
        id: hint
        shown: root.hovered
        text: root.tip !== "" ? root.tip
            : root.testing ? qsTr("测速中…")
            : root.tier === "untested" ? qsTr("未测速 · 点击测速")
            : root.tier === "timeout" ? qsTr("超时 · 点击重测")
            : qsTr("延迟 %1 ms · 点击重测").arg(root.ms)
    }
}
