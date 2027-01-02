// MediaUpNextChip: the small "up next" chip at a player's bottom right (Bilibili's 即将播放): a caption, the next
// item's title, an optional countdown and 取消. A click on the chip accepts.
//   MediaUpNextChip { anchors.right: parent.right; anchors.bottom: bar.top; shown: nearEnd && !dismissed
//                     title: "第 2 話"; counting: mpv.eofReached; onAccepted: playNext(); onCancelled: dismissed = true }
// While `counting` it counts `countdown` seconds down once a second (the timer runs only then) and sends
// accepted() at zero. `shown` fades and slides it in (render thread; reduced motion lands at once).
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property bool shown: false
    property string caption: "即将播放"
    property string title: ""
    property string cancelText: "取消"
    property int countdown: 5
    property bool counting: false
    readonly property int secondsLeft: priv.left
    signal cancelled()

    QtObject { id: priv; property int left: root.countdown }
    onCountingChanged: priv.left = countdown
    Timer {
        interval: 1000
        repeat: true
        running: root.counting && root.shown
        onTriggered: { if (--priv.left <= 0) { stop(); root.clicked(); } }
    }

    implicitWidth: row.implicitWidth + Theme.space3 + Theme.space1
    implicitHeight: 40
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: caption + " " + title
    opacity: shown ? 1 : 0
    visible: opacity > 0
    transform: Translate { x: root.shown ? 0 : 12; Behavior on x { enabled: !Theme.reducedMotion; NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } } }
    Behavior on opacity { enabled: !Theme.reducedMotion; OpacityAnimator { duration: Theme.durBase; easing.type: Easing.OutCubic } }

    background: Rectangle {
        Ripple { anchors.fill: parent; radius: parent.radius; control: root; color: Theme.mediaInk; strength: 0.18 }
        radius: Theme.radiusMd
        color: Theme.mediaSurface
        border.color: root.hovered ? Qt.rgba(Theme.brand.r, Theme.brand.g, Theme.brand.b, 0.6) : "transparent"
        FocusRing { shown: root.visualFocus; radius: parent.radius + 3 }
    }
    contentItem: Item {
        Row {
            id: row
            anchors.left: parent.left
            anchors.leftMargin: Theme.space3
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.space2
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.caption
                color: Theme.mediaInkMuted
                font.pixelSize: Theme.fontSmall
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                color: root.hovered ? Theme.brand : Theme.mediaInk
                font.pixelSize: Theme.fontBody
                font.weight: Font.Medium
            }
            Text {
                visible: root.counting
                anchors.verticalCenter: parent.verticalCenter
                text: priv.left + " 秒"
                color: Theme.brand
                font.pixelSize: Theme.fontSmall
                font.features: { "tnum": 1 }
            }
            Rectangle { width: Theme.hairline; height: 14; color: Theme.mediaTrack; anchors.verticalCenter: parent.verticalCenter }
            MediaTextButton {
                anchors.verticalCenter: parent.verticalCenter
                text: root.cancelText
                fontSize: Theme.fontSmall
                onClicked: root.cancelled()
            }
        }
    }
}
