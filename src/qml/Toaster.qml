// Toaster: stacks short notifications at the bottom centre of its parent; each fades out on its own.
//   Toaster { id: toaster }   toaster.show("已复制", "success")   toaster.show("连接失败: 超时", "error", 6000)
// kind: info | success | warning | error. clear() drops them all. At most `maxCount` stay visible; the oldest leaves first.
// AppWindow has one built in: window.toast(text, kind).
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property int maxCount: 3
    property int bottomMargin: 24
    anchors.fill: parent
    z: 1000

    function show(text, kind, ms) {
        const k = kind || "info";
        toasts.append({ text: String(text), kind: k, ms: ms || (k === "error" ? 6000 : 3200) });
        while (toasts.count > maxCount)
            toasts.remove(0);
    }

    function clear() { toasts.clear(); }

    ListModel { id: toasts }

    ListView {
        id: view
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bottomMargin
        width: Math.min(460, parent.width - 48)
        height: contentHeight
        interactive: false
        spacing: 8
        verticalLayoutDirection: ListView.BottomToTop
        model: toasts
        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durBase }
            NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.durFast } }
        displaced: Transition { NumberAnimation { property: "y"; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }

        delegate: Item {
            id: toast
            required property string text
            required property string kind
            required property int ms
            required property int index
            readonly property color tone: kind === "success" ? Theme.success : kind === "warning" ? Theme.warning
                                        : kind === "error" ? Theme.destructive : Theme.brand
            width: view.width
            height: box.height

            Timer { running: true; interval: toast.ms; onTriggered: toasts.remove(toast.index) }

            PopupSurface {
                id: box
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(row.implicitWidth + 30, parent.width)
                height: row.implicitHeight + 18
                radius: Theme.radiusLg
                border.color: toast.kind === "error" ? Qt.rgba(toast.tone.r, toast.tone.g, toast.tone.b, 0.5) : Theme.borderStrong
                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, box.width - 30)
                    spacing: 8
                    Icon {
                        name: toast.kind === "success" ? "circle-check" : toast.kind === "warning" ? "triangle-alert"
                            : toast.kind === "error" ? "circle-x" : "info"
                        size: 16
                        color: toast.tone
                    }
                    Text {
                        Layout.fillWidth: true
                        text: toast.text
                        color: Theme.popoverForeground
                        font.pixelSize: Theme.fontBody
                        elide: Text.ElideRight
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: toasts.remove(toast.index) }
            }
        }
    }
}
