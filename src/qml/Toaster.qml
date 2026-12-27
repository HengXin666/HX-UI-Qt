// Toaster: stacks short notifications at the bottom centre of its parent; each fades out on its own.
//   Toaster { id: toaster }   toaster.show("已复制", "success")   toaster.show("连接失败: 超时", "error", 6000)
// kind: info | success | warning | error. clear() drops them all. At most `maxCount` stay visible; the
// oldest leaves first. Click a toast to dismiss it. AppWindow has one built in: window.toast(text, kind).
// An action button (撤销 after a delete): toaster.show("已移到回收站", "info", 6000, "撤销", () => restore());
// pressing it runs the callback once and dismisses the toast. position: "bottom" (default) | "top", e.g. top
// over video so the stack never covers subtitles.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property int maxCount: 3
    property int bottomMargin: 24
    property string position: "bottom" // bottom | top
    anchors.fill: parent
    z: 1000

    function show(text, kind, ms, actionText, action) {
        const k = kind || "info";
        const id = priv.nextId++;
        if (action)
            priv.actions[id] = action;
        toasts.append({ text: String(text), kind: k, ms: ms || (k === "error" ? 6000 : 3200), actionText: actionText || "", uid: id });
        while (toasts.count > maxCount)
            toasts.remove(0);
    }
    function clear() { toasts.clear(); priv.actions = ({}); }

    QtObject {
        id: priv
        property int nextId: 1
        property var actions: ({}) // uid -> callback, kept out of the ListModel (it cannot hold functions)
    }
    ListModel { id: toasts }

    // newest at the bottom; a Column (not a ListView) so clear() and removals never leave orphans behind
    Column {
        id: view
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.position === "top" ? root.bottomMargin : parent.height - root.bottomMargin - height
        width: Math.min(460, parent.width - 48)
        spacing: 8
        move: Transition {
            NumberAnimation { property: "y"; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }

        Repeater {
            model: toasts
            delegate: Item {
                id: toast
                required property string text
                required property string kind
                required property int ms
                required property int index
                required property string actionText
                required property int uid
                readonly property color tone: kind === "success" ? Theme.success : kind === "warning" ? Theme.warning
                                            : kind === "error" ? Theme.destructive : Theme.brand
                property bool shown: false
                property bool leaving: false

                function dismiss() {
                    if (leaving)
                        return;
                    leaving = true;
                    removal.start();
                }

                width: view.width
                height: box.height
                transformOrigin: Item.Bottom
                opacity: shown && !leaving ? 1 : 0
                scale: shown ? 1 : 0.94
                Component.onCompleted: shown = true
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                Behavior on scale { NumberAnimation { duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }

                Timer { running: true; interval: toast.ms; onTriggered: toast.dismiss() }
                Timer {
                    id: removal
                    interval: Theme.durFast + 10
                    onTriggered: {
                        delete priv.actions[toast.uid];
                        if (toast.index >= 0)
                            toasts.remove(toast.index);
                    }
                }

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
                        Button {
                            visible: toast.actionText.length > 0
                            z: 1
                            kind: "ghost"
                            size: "sm"
                            text: toast.actionText
                            onClicked: {
                                const cb = priv.actions[toast.uid];
                                delete priv.actions[toast.uid];
                                if (cb)
                                    cb();
                                toast.dismiss();
                            }
                        }
                    }
                    MouseArea { anchors.fill: parent; z: -1; onClicked: toast.dismiss() }
                }
            }
        }
    }
}
