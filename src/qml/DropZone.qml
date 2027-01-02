// DropZone: a drop target for links, torrents and files over a window or a panel; highlights while an acceptable
// drag is over it and emits what was dropped.
//   DropZone { anchors.fill: parent; onDropped: (urls, text) => tasks.addFrom(urls, text) }
//   DropZone { placeholder: true; onBrowseRequested: fileDialog.open() }   // an empty-state box that also opens a picker
// urls: the dropped urls (files and links, as url strings); text: the dragged text (a link copied from a page
// often comes as text only). acceptUrls / acceptText pick what counts; `filter(urls, text)` can refuse more (e.g.
// only .torrent files). Without placeholder the zone is invisible until a drag enters and never takes the mouse;
// with it a dashed box invites a drop, and a click, Enter or Space asks for a picker (browseRequested). The
// highlight fades and scales with Theme.durFast; reduced motion shows it at once. highlighted forces the
// accepting look (a host's own drag, demos).
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

Item {
    id: root
    property string title: "松开以添加下载"
    property string subtitle: "链接, 种子或文件"
    property string placeholderText: "把链接或文件拖到这里, 或点击选择"
    property string iconName: "arrow-down-to-line"
    property bool placeholder: false
    property bool highlighted: false
    property bool acceptUrls: true
    property bool acceptText: true
    property var filter: null
    readonly property bool dragging: area.containsDrag
    readonly property bool accepting: highlighted || (area.containsDrag && area.ok)
    signal dropped(var urls, string text)
    signal browseRequested()

    function acceptable(urls, text) {
        const hasUrls = acceptUrls && urls && urls.length > 0;
        const hasText = acceptText && !!text && text.trim().length > 0;
        if (!hasUrls && !hasText) return false;
        return !filter || !!filter(hasUrls ? urls : [], hasText ? text : "");
    }
    function urlStrings(list) { return Array.from(list || []).map(u => u.toString()); }

    implicitWidth: 320
    implicitHeight: placeholder ? 120 : 0
    activeFocusOnTab: placeholder
    Accessible.role: placeholder ? Accessible.Button : Accessible.NoRole
    Accessible.name: placeholderText
    Keys.onSpacePressed: if (placeholder) browseRequested()
    Keys.onReturnPressed: if (placeholder) browseRequested()
    Keys.onEnterPressed: if (placeholder) browseRequested()

    DropArea {
        id: area
        property bool ok: false
        anchors.fill: parent
        onEntered: drag => {
            ok = root.acceptable(root.urlStrings(drag.urls), drag.hasText ? drag.text : "");
            drag.accepted = ok;
        }
        onExited: ok = false
        onDropped: drop => {
            const urls = root.urlStrings(drop.urls), text = drop.hasText ? drop.text : "";
            ok = false;
            if (!root.acceptable(urls, text)) return;
            drop.acceptProposedAction();
            root.dropped(root.acceptUrls ? urls : [], root.acceptText ? text : "");
        }
    }

    // the empty-state box: dashed outline, a click opens the host's picker
    Item {
        id: box
        anchors.fill: parent
        visible: root.placeholder
        opacity: root.accepting ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusLg
            color: boxMouse.containsMouse ? Theme.hover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.durFast } }
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: boxMouse.containsMouse ? Theme.ring : Theme.borderStrong
                strokeWidth: 1.5
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                fillColor: "transparent"
                PathRectangle { x: 1; y: 1; width: box.width - 2; height: box.height - 2; radius: Theme.radiusLg }
            }
        }
        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width - 2 * Theme.space4, implicitWidth)
            spacing: Theme.space2
            Icon { Layout.alignment: Qt.AlignHCenter; name: root.iconName; size: 22; color: Theme.mutedForeground }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.placeholderText
                wrapMode: Text.WordWrap
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontSmall
            }
        }
        Ripple { anchors.fill: parent; radius: Theme.radiusLg; control: boxMouse; active: root.placeholder }
        MouseArea {
            id: boxMouse
            anchors.fill: parent
            enabled: root.placeholder
            hoverEnabled: true
            cursorShape: Theme.clickCursor
            onClicked: { root.forceActiveFocus(Qt.MouseFocusReason); root.browseRequested(); }
        }
        FocusRing { shown: root.activeFocus && root.placeholder; radius: Theme.radiusLg + 3 }
    }

    // the accepting highlight, over whatever the zone covers
    Item {
        id: glow
        anchors.fill: parent
        opacity: root.accepting ? 1 : 0
        visible: opacity > 0
        scale: root.accepting ? 1 : 0.985
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut } }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusLg
            color: Qt.rgba(Theme.card.r, Theme.card.g, Theme.card.b, 0.93)
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusLg
            color: Theme.brandSoft
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.brand
                strokeWidth: 2
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                fillColor: "transparent"
                PathRectangle { x: 1; y: 1; width: glow.width - 2; height: glow.height - 2; radius: Theme.radiusLg }
            }
        }
        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width - 2 * Theme.space4, implicitWidth)
            spacing: Theme.space2
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 44
                implicitHeight: 44
                radius: 22
                color: Theme.brand
                Icon { anchors.centerIn: parent; name: root.iconName; size: 22; color: Theme.brandForeground }
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.title
                elide: Text.ElideRight
                color: Theme.foreground
                font.pixelSize: Theme.fontLarge
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                horizontalAlignment: Text.AlignHCenter
                text: root.subtitle
                elide: Text.ElideRight
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontSmall
            }
        }
    }
}
