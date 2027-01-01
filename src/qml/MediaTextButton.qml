// MediaTextButton: a text control in a bar over video ("选集", "倍速", "字幕"): white label that turns the brand
// colour while hovered, pressed or `active` (e.g. its MediaPopup is open). 32 px high, dark in both themes.
//   MediaTextButton { text: "倍速"; active: speedPopup.opened; onClicked: speedPopup.toggle() }
import QtQuick
import QtQuick.Controls.Basic as B

B.AbstractButton {
    id: root
    property bool active: false
    property int fontSize: Theme.fontBody

    implicitWidth: label.implicitWidth + 2 * Theme.space2
    implicitHeight: 32
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    Accessible.name: text

    background: Item { Ripple { anchors.fill: parent; radius: Theme.radiusSm; control: root; color: Theme.mediaInk; strength: 0.18 } FocusRing { shown: root.visualFocus; radius: Theme.radiusSm } }
    contentItem: Text {
        id: label
        text: root.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.active || root.hovered || root.pressed ? Theme.brand : Theme.mediaInk
        font.pixelSize: root.fontSize
        font.weight: Font.Medium
        font.features: { "tnum": 1 }
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
    }
}
