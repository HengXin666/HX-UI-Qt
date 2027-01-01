// PathBar: breadcrumb of a path that turns into a text field for typing one (file managers, pickers).
//   PathBar { segments: ["/home/a", "/home/a/Pictures"]; rootLabel: "主目录"; rootIcon: "house"
//             onActivated: path => open(path); completer: typed => model.complete(typed) }
// segments: absolute paths from the shown root to the current folder; each crumb shows its last part.
// Click a crumb to go there; click the empty part (or call edit()) to type. In edit mode Enter emits
// activated(text) as typed, Esc leaves, Tab takes the first completion, Up / Down move through completer(text)
// results (a function returning paths). editing tells which mode it is in. Tab reaches it; Enter or Space types.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Item {
    id: root
    property var segments: []
    property string rootLabel: ""
    property string rootIcon: "hard-drive"
    property var completer: null
    property string placeholder: qsTr("输入路径, 回车前往")
    readonly property bool editing: field.visible
    signal activated(string path)
    property var contextMenu: null // a Menu on a right click on a segment; contextPath is that segment's path
    property string contextPath: ""

    implicitHeight: Theme.controlHeight
    implicitWidth: 320
    activeFocusOnTab: true
    Keys.onReturnPressed: edit()
    Keys.onEnterPressed: edit()
    Keys.onSpacePressed: edit()

    function lastPart(p) {
        const s = p.replace(/\/+$/, "");
        const i = s.lastIndexOf("/");
        return i < 0 ? s : s.slice(i + 1);
    }
    function edit(initial) {
        field.text = initial !== undefined ? initial : (segments.length ? segments[segments.length - 1] + "/" : "");
        field.visible = true;
        field.forceActiveFocus();
        field.cursorPosition = field.text.length;
        refreshCompletions();
    }
    function leave() { field.visible = false; popup.close(); }
    function commit() {
        const t = list.currentIndex >= 0 ? list.model[list.currentIndex] : field.text;
        leave();
        activated(t);
    }
    function refreshCompletions() {
        list.model = root.completer && field.visible ? root.completer(field.text) : [];
        list.currentIndex = -1;
        if (list.count > 0 && field.activeFocus) popup.open(); else popup.close();
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusMd
        color: field.visible ? Theme.background : Theme.muted
        border.width: Theme.hairline
        border.color: field.activeFocus || root.activeFocus ? Theme.focusRing : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
    }

    MouseArea {
        anchors.fill: parent
        visible: !field.visible
        cursorShape: Qt.IBeamCursor
        onClicked: root.edit()
    }

    Flickable {
        id: crumbs
        visible: !field.visible
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        contentWidth: row.width
        contentX: Math.max(0, row.width - width) // the current folder stays in view on long paths
        clip: true
        interactive: false
        Row {
            id: row
            height: crumbs.height
            spacing: 0
            Repeater {
                model: root.segments
                delegate: Row {
                    id: crumb
                    required property string modelData
                    required property int index
                    readonly property bool last: index === root.segments.length - 1
                    height: row.height
                    Icon {
                        visible: crumb.index > 0
                        name: "chevron-right"
                        size: 14
                        color: Theme.textFaint
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    B.AbstractButton {
                        id: btn
                        height: Theme.controlHeight - 6
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: 6
                        rightPadding: 6
                        focusPolicy: Qt.NoFocus
                        onClicked: if (!crumb.last) root.activated(crumb.modelData)
                        ContextMenuArea { anchors.fill: parent; menu: root.contextMenu; onOpening: root.contextPath = crumb.modelData }
                        background: Rectangle {
                            Ripple { anchors.fill: parent; radius: parent.radius; control: btn }
                            radius: Theme.radiusSm
                            color: btn.pressed ? Theme.pressed : btn.hovered ? Theme.hover : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        }
                        contentItem: Row {
                            spacing: 5
                            Icon {
                                visible: crumb.index === 0 && root.rootIcon !== ""
                                name: root.rootIcon
                                size: 14
                                color: Theme.mutedForeground
                                anchors.verticalCenter: parent.verticalCenter
                                alignText: segLabel
                            }
                            Text {
                                id: segLabel
                                text: crumb.index === 0 && root.rootLabel !== "" ? root.rootLabel
                                      : (root.lastPart(crumb.modelData) || "/")
                                visible: text !== "/" || crumb.index !== 0 || root.rootIcon === ""
                                color: crumb.last ? Theme.foreground : Theme.mutedForeground
                                font.pixelSize: Theme.fontBody
                                font.weight: crumb.last ? Font.Medium : Font.Normal
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }
        }
    }

    B.TextField {
        id: field
        visible: false
        anchors.fill: parent
        leftPadding: 10
        rightPadding: 10
        verticalAlignment: TextInput.AlignVCenter
        font.pixelSize: Theme.fontBody
        font.family: Theme.fontMono
        color: Theme.foreground
        selectionColor: Theme.accentSoft
        selectedTextColor: Theme.foreground
        placeholderText: root.placeholder
        placeholderTextColor: Theme.textFaint
        background: Item {}
        onTextEdited: root.refreshCompletions()
        onActiveFocusChanged: if (!activeFocus && !popup.opened) root.leave()
        Keys.onEscapePressed: root.leave()
        Keys.onReturnPressed: root.commit()
        Keys.onEnterPressed: root.commit()
        // Tab completes while there are completions, otherwise moves focus on as usual
        Keys.onTabPressed: event => {
            if (list.count === 0) {
                event.accepted = false;
                return;
            }
            text = list.model[Math.max(0, list.currentIndex)] + "/";
            root.refreshCompletions();
        }
        Keys.onDownPressed: if (list.count) list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
        Keys.onUpPressed: if (list.count) list.currentIndex = Math.max(-1, list.currentIndex - 1)
    }

    B.Popup {
        id: popup
        y: root.height + 4
        width: root.width
        height: Math.min(list.contentHeight + 8, 260)
        padding: 4
        focus: false
        closePolicy: B.Popup.CloseOnEscape | B.Popup.CloseOnPressOutsideParent
        // a click outside closes the list after the field already lost focus: leave edit mode then
        onClosed: if (!field.activeFocus) root.leave()
        background: PopupSurface {}
        contentItem: ListView {
            id: list
            clip: true
            model: []
            currentIndex: -1
            boundsBehavior: Flickable.StopAtBounds
            HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
            delegate: B.ItemDelegate {
                id: opt
                required property string modelData
                required property int index
                width: ListView.view.width
                height: 28
                leftPadding: 8
                highlighted: ListView.isCurrentItem
                onClicked: { field.text = modelData + "/"; field.forceActiveFocus(); root.refreshCompletions(); }
                background: Rectangle {
                    radius: Theme.radiusSm
                    color: opt.highlighted ? Theme.selected : opt.hovered ? Theme.popoverHover : "transparent"
                }
                contentItem: Text {
                    text: opt.modelData
                    elide: Text.ElideMiddle
                    color: Theme.popoverForeground
                    font.pixelSize: Theme.fontSmall
                    font.family: Theme.fontMono
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
