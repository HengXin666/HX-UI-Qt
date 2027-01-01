// Ctrl+K page switcher (the AppWindow command palette slot): a centred floating list, typing filters it,
// Up / Down move, Enter opens, Esc closes. Scales in from 0.96 with a fade; reduced motion opens at once.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts
import HxUi

B.Popup {
    id: root
    property var pages: []
    property var groups: []
    signal picked(int index)

    readonly property var matches: {
        const q = field.text.trim().toLowerCase();
        return pages.map((p, i) => Object.assign({ index: i }, p))
                    .filter(p => q === "" || p.title.toLowerCase().indexOf(q) >= 0 || p.file.indexOf(q) >= 0
                                 || groups[p.group].indexOf(q) >= 0);
    }
    function choose(i) {
        if (i < 0 || i >= matches.length)
            return;
        picked(matches[i].index);
        close();
    }

    parent: B.Overlay.overlay
    modal: true
    focus: true
    width: 520
    height: Math.min(440, col.implicitHeight + 2 * padding)
    x: Math.round((parent.width - width) / 2)
    y: Math.round(parent.height * 0.16)
    padding: Theme.space2
    onOpened: { field.text = ""; list.currentIndex = 0; field.forceActiveFocus(); }

    B.Overlay.modal: Rectangle { color: Theme.scrim; opacity: 0.5 }
    background: PopupSurface { radius: Theme.radiusXl; elevation: 2 }
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
            NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
        }
    }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.durFast } }

    contentItem: ColumnLayout {
        id: col
        spacing: Theme.space2
        SearchField {
            id: field
            Layout.fillWidth: true
            size: "lg"
            placeholderText: "跳转到页面…"
            Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
            Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
            Keys.onReturnPressed: root.choose(list.currentIndex)
            Keys.onEnterPressed: root.choose(list.currentIndex)
            onTextChanged: list.currentIndex = 0
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 360)
            clip: true
            model: root.matches
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            layer.enabled: GraphicsInfo.api === GraphicsInfo.Software && contentHeight > height // software: clip the icons
            delegate: B.ItemDelegate {
                id: row
                required property var modelData
                required property int index
                width: ListView.view.width
                height: Theme.controlHeight + 4
                hoverEnabled: true
                onClicked: root.choose(index)
                onHoveredChanged: if (hovered) list.currentIndex = index
                background: Rectangle {
                    radius: Theme.radiusMd
                    color: row.ListView.isCurrentItem ? Theme.popoverHover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }
                contentItem: RowLayout {
                    spacing: Theme.space3
                    Icon { name: row.modelData.icon; size: 16; color: Theme.textSecondary }
                    Text { text: row.modelData.title; color: Theme.textPrimary; font.pixelSize: Theme.fontBody; Layout.fillWidth: true }
                    Text { text: root.groups[row.modelData.group]; color: Theme.textFaint; font.pixelSize: Theme.fontSmall }
                }
            }
        }
        Text {
            visible: list.count === 0
            Layout.fillWidth: true
            Layout.margins: Theme.space3
            text: "没有匹配的页面"
            color: Theme.textFaint
            font.pixelSize: Theme.fontBody
        }
    }
}
