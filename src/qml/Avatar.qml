// Avatar: picture in a circle (or rounded square), with a fallback initial on a stable colour.
// The initial is the first letter or digit of `name` (CJK and accented letters kept whole); emoji and
// symbols are skipped (HxUtil.initialOf). Without any letter it shows a user icon.
//   Avatar { source: user.photo; name: user.name; size: 32 }
import QtQuick
import QtQuick.Effects

Item {
    id: root
    property url source: ""
    property string name: ""
    property int size: 32
    property bool round: true
    property color statusColor: "transparent" // a small status dot at the bottom right when set

    readonly property string initial: HxUtil.initialOf(name)
    readonly property bool hasImage: img.status === Image.Ready
    readonly property color tint: Theme.chartPalette[HxUtil.bucketOf(name, Theme.chartPalette.length)]
    readonly property real cornerRadius: round ? size / 2 : Math.max(6, size / 4)

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        visible: !root.hasImage
        color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, Theme.dark ? 0.22 : 0.16)
        border.color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.3)
        Text {
            anchors.centerIn: parent
            visible: root.initial !== ""
            text: root.initial
            color: Theme.dark ? Qt.lighter(root.tint, 1.25) : Qt.darker(root.tint, 1.2)
            font.pixelSize: Math.round(root.size * 0.42)
            font.weight: Font.DemiBold
        }
        Icon {
            anchors.centerIn: parent
            visible: root.initial === ""
            name: "user"
            size: Math.round(root.size * 0.5)
            color: root.tint
        }
    }
    Image {
        id: img
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.cornerRadius
        layer.enabled: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        visible: root.hasImage
        source: img
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
    Rectangle {
        visible: root.statusColor.a > 0
        width: Math.max(8, root.size * 0.28)
        height: width
        radius: width / 2
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        color: root.statusColor
        border.width: 2
        border.color: Theme.background
    }
}
