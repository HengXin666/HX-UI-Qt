// Banner: inline message across a page or card. tone: info | success | warning | error.
// A quiet neutral fill (no tinted box, no border); only the small leading icon carries the tone.
//   Banner { tone: "warning"; title: "订阅即将过期"; text: "还剩 3 天"; actionText: "续费"; dismissible: true }
// Dismissing collapses it with a fade (instant under reduced motion) and emits dismissed().
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string tone: "info"
    property string title: ""
    property string text: ""
    property string actionText: ""
    property bool dismissible: false
    property bool shown: true
    signal action()
    signal dismissed()

    readonly property color toneColor: tone === "success" ? Theme.success : tone === "warning" ? Theme.warning
                                     : tone === "error" ? Theme.destructive : Theme.textSecondary
    readonly property string toneIcon: tone === "success" ? "circle-check" : tone === "warning" ? "triangle-alert"
                                     : tone === "error" ? "circle-x" : "info"

    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: shown ? row.implicitHeight + 2 * Theme.space3 : 0
    visible: implicitHeight > 0.5
    opacity: shown ? 1 : 0
    clip: true
    radius: Theme.radiusLg
    color: Theme.muted
    Behavior on implicitHeight { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.space3
        anchors.leftMargin: Theme.space4
        spacing: Theme.space3
        Icon { name: root.toneIcon; size: 15; color: root.toneColor; Layout.alignment: Qt.AlignTop; Layout.topMargin: 1 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                visible: text.length > 0
                text: root.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontBody
                font.weight: Font.Medium
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }
            Text {
                visible: text.length > 0
                text: root.text
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSmall
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }
        }
        Button {
            visible: root.actionText.length > 0
            size: "sm"
            kind: "secondary"
            text: root.actionText
            onClicked: root.action()
        }
        IconButton {
            visible: root.dismissible
            iconName: "x"
            size: 24
            iconSize: 14
            tip: qsTr("关闭")
            onClicked: { root.shown = false; root.dismissed(); }
        }
    }
}
