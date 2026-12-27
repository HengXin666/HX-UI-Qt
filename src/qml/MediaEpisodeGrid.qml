// MediaEpisodeGrid: Bilibili's 选集 picker for a MediaPopup: numbered cells in rows, the current episode in the
// brand colour, finished ones dimmed, a thin progress line under a started one; hovering a cell shows its title.
//   MediaEpisodeGrid { model: [{ label: "1", title: "第 1 話", progress: 0.4, finished: false }, ...]
//                      current: 0; onPicked: i => openEpisode(i) }
// `title` heads the grid ("选集" by default) with "current / count" after it; `columns` caps cells per row.
import QtQuick
import QtQuick.Controls.Basic as B

Column {
    id: root
    property var model: []
    property int current: -1
    property string title: "选集"
    property int columns: 6
    property int cellWidth: 44
    property int cellHeight: 32
    readonly property int count: model ? model.length : 0
    readonly property int hoveredIndex: priv.hovered
    signal picked(int index)

    QtObject { id: priv; property int hovered: -1 }

    spacing: Theme.space2
    padding: Theme.space2

    Row {
        spacing: Theme.space2
        Text {
            text: root.title
            color: Theme.mediaInk
            font.pixelSize: Theme.fontBody
            font.weight: Font.DemiBold
        }
        Text {
            anchors.baseline: parent.children[0].baseline
            text: (root.current >= 0 ? root.current + 1 : "-") + " / " + root.count
            color: Theme.mediaInkMuted
            font.pixelSize: Theme.fontCaption
            font.features: { "tnum": 1 }
        }
    }
    Grid {
        id: grid
        columns: Math.max(1, Math.min(root.columns, root.count))
        spacing: Theme.space1 + 2
        Repeater {
            model: root.model
            delegate: B.AbstractButton {
                id: cell
                required property var modelData
                required property int index
                readonly property bool isCurrent: index === root.current
                readonly property real progress: modelData.progress || 0
                width: root.cellWidth
                height: root.cellHeight
                hoverEnabled: true
                focusPolicy: Qt.StrongFocus
                Accessible.name: modelData.title || modelData.label
                onHoveredChanged: if (hovered) priv.hovered = index; else if (priv.hovered === index) priv.hovered = -1
                onClicked: root.picked(index)
                background: Rectangle {
                    radius: Theme.radiusSm - 2
                    color: cell.isCurrent ? Qt.rgba(Theme.brand.r, Theme.brand.g, Theme.brand.b, 0.18)
                         : cell.hovered ? Theme.mediaHover : Qt.rgba(1, 1, 1, 0.06)
                    border.color: cell.isCurrent ? Theme.brand : "transparent"
                    Rectangle { // watched part of a started, unfinished episode, on a faint track
                        visible: !cell.modelData.finished && cell.progress > 0.01 && !cell.isCurrent
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: Theme.space2
                        anchors.rightMargin: Theme.space2
                        anchors.bottomMargin: 3
                        height: 2
                        radius: 1
                        color: Theme.mediaTrack
                        Rectangle { width: parent.width * Math.min(1, cell.progress); height: parent.height; radius: 1; color: Theme.brand }
                    }
                    FocusRing { shown: cell.visualFocus; radius: parent.radius + 2 }
                }
                contentItem: Text {
                    text: cell.modelData.label
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: cell.isCurrent ? Theme.brand : Theme.mediaInk
                    opacity: cell.modelData.finished && !cell.isCurrent ? 0.45 : 1
                    font.pixelSize: Theme.fontBody
                    font.weight: cell.isCurrent ? Font.DemiBold : Font.Normal
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
    Text { // the hovered (or current) episode's title
        width: grid.width
        readonly property int shownIndex: priv.hovered >= 0 ? priv.hovered : root.current
        text: shownIndex >= 0 && shownIndex < root.count ? (root.model[shownIndex].title || "") : ""
        visible: text.length > 0
        elide: Text.ElideRight
        color: Theme.mediaInkMuted
        font.pixelSize: Theme.fontSmall
    }
}
