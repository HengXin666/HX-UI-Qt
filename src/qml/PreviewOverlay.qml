// PreviewOverlay: Quick Look style preview over the window (Space on a file): a centred panel with the file
// name, an 打开 button and close, and your preview in the body.
//   PreviewOverlay {
//       id: peek
//       title: current.name; subtitle: "3.2 MB · 4 / 18"
//       hasPrevious: idx > 0; hasNext: idx < count - 1
//       onPreviousRequested: idx--; onNextRequested: idx++
//       onOpenRequested: Qt.openUrlExternally(current.url)
//       Image { anchors.fill: parent; source: current.url; fillMode: Image.PreserveAspectFit; asynchronous: true }
//   }
//   Keys.onSpacePressed: peek.toggle()
// Keys: ← / → ask for the neighbour (the host changes what the body shows; the panel stays), Esc or Space
// closes, as does a click on the backdrop. Body children fill the content area (anchors.fill: parent); a child
// that takes focus and handles arrows itself (ZoomPanView) gets them first. Opens with a short fade + scale
// (Theme.dur*); under reduced motion it appears and goes at once. Closing gives the keyboard back to the item
// that had it when it opened.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

B.Popup {
    id: root
    property string title: ""
    property string subtitle: ""
    property string iconName: "file"
    property string openText: "打开"
    property bool showOpen: true
    property bool hasPrevious: false
    property bool hasNext: false
    property int panelWidth: 880
    property int panelHeight: 620
    property bool contentPadding: true  // false lets an image run to the panel edges
    default property alias content: body.data
    signal previousRequested()
    signal nextRequested()
    signal openRequested()

    function toggle() { opened ? close() : open(); }

    // the keyboard goes back to what had it (the file view) when the preview closes; Qt 6.8 leaves it nowhere
    property Item focusBack: null
    onAboutToShow: focusBack = scope.Window.activeFocusItem
    onClosed: {
        const back = focusBack;
        focusBack = null;
        if (back && back.visible && back.enabled)
            back.forceActiveFocus(Qt.PopupFocusReason);
    }

    readonly property var host: B.ApplicationWindow.window
    readonly property int inset: host && host.frameMargin !== undefined ? host.frameMargin : 0

    parent: B.Overlay.overlay
    modal: true
    focus: true
    closePolicy: B.Popup.CloseOnEscape | B.Popup.CloseOnPressOutside
    anchors.centerIn: parent
    width: Math.min(panelWidth, (parent ? parent.width : panelWidth) - 2 * inset - 2 * Theme.space8)
    height: Math.min(panelHeight, (parent ? parent.height : panelHeight) - 2 * inset - 2 * Theme.space8)
    padding: 0

    B.Overlay.modal: Item {
        Rectangle {
            anchors.fill: parent
            anchors.margins: root.inset
            radius: root.host && root.host.cornerRadius !== undefined ? root.host.cornerRadius : 0
            color: Theme.scrim
        }
    }
    background: PopupSurface {
        radius: Theme.radiusXl
        elevation: 2
    }

    contentItem: FocusScope {
        id: scope
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left) {
                if (root.hasPrevious) root.previousRequested();
            } else if (event.key === Qt.Key_Right) {
                if (root.hasNext) root.nextRequested();
            } else if (event.key === Qt.Key_Space || event.key === Qt.Key_Escape) {
                root.close();
            } else {
                return;
            }
            event.accepted = true;
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space2
                spacing: Theme.space2
                Icon { name: root.iconName; size: 16; color: Theme.mutedForeground; visible: root.iconName !== "" }
                Text {
                    text: root.title
                    color: Theme.popoverForeground
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.DemiBold
                    elide: Text.ElideMiddle
                    Layout.maximumWidth: implicitWidth
                    Layout.minimumWidth: Math.min(implicitWidth, 80)
                }
                Text {
                    text: root.subtitle
                    color: Theme.textFaint
                    font.pixelSize: Theme.fontSmall
                    elide: Text.ElideRight
                    Layout.fillWidth: true // also the spacer before the buttons
                }
                Button {
                    visible: root.showOpen
                    size: "sm"
                    variant: "secondary"
                    iconName: "external-link"
                    text: root.openText
                    focusPolicy: Qt.TabFocus
                    onClicked: root.openRequested()
                }
                IconButton {
                    iconName: "x"
                    tip: "关闭 (Esc)"
                    focusPolicy: Qt.TabFocus
                    onClicked: root.close()
                }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: Theme.hairline; color: Theme.border }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Item {
                    id: body
                    anchors.fill: parent
                    anchors.margins: root.contentPadding ? Theme.space4 : 0
                    clip: true
                }
                IconButton {
                    visible: root.hasPrevious
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.space2
                    anchors.verticalCenter: parent.verticalCenter
                    round: true
                    iconName: "chevron-left"
                    tip: "上一个 (←)"
                    focusPolicy: Qt.TabFocus
                    onClicked: root.previousRequested()
                }
                IconButton {
                    visible: root.hasNext
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.space2
                    anchors.verticalCenter: parent.verticalCenter
                    round: true
                    iconName: "chevron-right"
                    tip: "下一个 (→)"
                    focusPolicy: Qt.TabFocus
                    onClicked: root.nextRequested()
                }
            }
        }
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 1; to: 0.98; duration: Theme.durFast }
    }
}
