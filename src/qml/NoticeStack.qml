// NoticeStack: the shown notices of a NoticeHost as a column of cards, oldest first (newer cards join at the far
// side, so a card never moves under the pointer). Taller than `maxHeight` it scrolls and keeps the newest in view.
// NoticeWindow puts one in a desktop window; drop it into a page to show the same cards inline.
//   NoticeStack { host: myHost; width: 380 }
//   NoticeStack { host: myHost; delegate: MyCard {} }   // a custom card: model roles key, title, text, icon, tone,
//                                                       // actions, timeoutMs, keyboard, payload, state, shown
// The default card answers with host.resolve(key, action), closes with host.hide(key) and holds a timed notice
// while hovered.
import QtQuick
import QtQuick.Controls.Basic as QQC

Item {
    id: root
    property NoticeHost host: null
    property int maxHeight: 100000
    property int spacing: Theme.space2
    property Component delegate: defaultCard
    readonly property int contentHeight: column.implicitHeight

    implicitWidth: 380
    implicitHeight: Math.min(column.implicitHeight, maxHeight)

    Component {
        id: defaultCard
        NoticeCard {
            id: card
            required key
            required title
            required text
            required tone
            required actions
            required property string icon
            required property bool shown
            iconName: icon
            width: column.width
            visible: shown
            onActivated: actionId => root.host.resolve(key, actionId)
            onClosed: root.host.hide(key)
            onHoveredChanged: root.host.hold(key, hovered)
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
        clip: column.implicitHeight > height
        interactive: clip
        onContentHeightChanged: contentY = Math.max(0, contentHeight - height) // newest in view
        QQC.ScrollBar.vertical: ScrollBar { policy: flick.clip ? QQC.ScrollBar.AlwaysOn : QQC.ScrollBar.AsNeeded }

        Column {
            id: column
            width: flick.width - (flick.clip ? Theme.space3 : 0) // gutter for the scroll bar
            spacing: root.spacing
            Repeater {
                model: root.host ? root.host.model : null
                delegate: root.delegate
            }
        }
    }
}
