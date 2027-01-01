// GlyphButton: a control drawn as its glyph alone, as on a dynamic island or a lock-screen player: no background,
// the glyph dims and shrinks a little while pressed. With `text` it is a pill instead: `filled` gives a solid pill
// (white on the black island: the one action that says yes), otherwise just the label.
//   GlyphButton { glyph: "play-fill"; size: 30; onClicked: ... }         // filled transport glyph
//   GlyphButton { iconName: "skip-forward"; size: 22; tip: "下一首" }     // any Lucide icon, stroked
//   GlyphButton { text: "允许"; filled: true }                            // white pill, dark label
//   GlyphButton { text: "拒绝" }                                          // label only
// Filled transport glyphs (Lucide has strokes only): play-fill, pause-fill, backward-fill, forward-fill, stop-fill,
// next-fill (play triangle and bar: next episode / track), prev-fill (its mirror: previous).
// `color` defaults to white because the island is black in both themes; `ink` is the label colour on a filled pill.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Shapes

B.AbstractButton {
    id: root
    property string glyph: ""      // one of the filled glyphs above
    property string iconName: ""   // a Lucide icon when glyph is empty
    property int size: 22          // glyph size, or the label size for a text button
    property color color: "#ffffff"
    property color ink: "#000000"
    property bool filled: false
    property string tip: ""
    readonly property bool isText: text !== ""
    readonly property var paths: ({
        "play-fill": "M7 4.5v15a1 1 0 0 0 1.5.86l12.5-7.5a1 1 0 0 0 0-1.72L8.5 3.64A1 1 0 0 0 7 4.5z",
        "pause-fill": "M6 4h4v16H6z M14 4h4v16h-4z",
        "backward-fill": "M11 6.5v11a.8.8 0 0 1-1.25.66L2.5 12.66a.8.8 0 0 1 0-1.32l7.25-5.5A.8.8 0 0 1 11 6.5z M21.5 6.5v11a.8.8 0 0 1-1.25.66L13 12.66a.8.8 0 0 1 0-1.32l7.25-5.5a.8.8 0 0 1 1.25.66z",
        "forward-fill": "M2.5 6.5v11a.8.8 0 0 0 1.25.66L11 12.66a.8.8 0 0 0 0-1.32L3.75 5.84A.8.8 0 0 0 2.5 6.5z M13 6.5v11a.8.8 0 0 0 1.25.66l7.25-5.5a.8.8 0 0 0 0-1.32l-7.25-5.5A.8.8 0 0 0 13 6.5z",
        "stop-fill": "M6 6h12v12H6z",
        "next-fill": "M4.5 5.6v12.8a.9.9 0 0 0 1.38.76l9.6-6.4a.9.9 0 0 0 0-1.52l-9.6-6.4A.9.9 0 0 0 4.5 5.6z M17.5 5.5a1 1 0 0 1 1-1h.5a1 1 0 0 1 1 1v13a1 1 0 0 1-1 1h-.5a1 1 0 0 1-1-1z",
        "prev-fill": "M19.5 5.6v12.8a.9.9 0 0 1-1.38.76l-9.6-6.4a.9.9 0 0 1 0-1.52l9.6-6.4A.9.9 0 0 1 19.5 5.6z M6.5 5.5a1 1 0 0 0-1-1H5a1 1 0 0 0-1 1v13a1 1 0 0 0 1 1h.5a1 1 0 0 0 1-1z"
    })
    readonly property string pathData: paths[glyph] || ""

    implicitWidth: isText ? label.implicitWidth + (filled ? size * 1.6 : size * 0.6) : size + 12
    implicitHeight: isText ? Math.round(size * 2.3) : size + 12
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    opacity: enabled ? 1 : 0.35
    Accessible.name: tip !== "" ? tip : text
    B.ToolTip.visible: tip !== "" && hovered
    B.ToolTip.text: tip
    B.ToolTip.delay: 600

    background: Rectangle {
        radius: height / 2
        color: root.filled ? root.color : "transparent"
        opacity: root.filled ? (root.pressed ? 0.8 : root.hovered ? 0.92 : 1) : 1
        Ripple { anchors.fill: parent; radius: parent.radius; control: root; centered: !root.isText
                 color: root.filled ? root.ink : root.color; strength: 0.16 }
        FocusRing { shown: root.visualFocus; radius: parent.radius + 3 }
    }
    contentItem: Item {
        scale: root.pressed ? 0.9 : 1
        opacity: root.pressed ? 0.6 : root.hovered || root.filled ? 1 : 0.92
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutQuad } }

        Text {
            id: label
            visible: root.isText
            anchors.centerIn: parent
            text: root.text
            color: root.filled ? root.ink : root.color
            font.pixelSize: root.size
            font.weight: root.filled ? Font.DemiBold : Font.Medium
        }
        Shape {
            visible: !root.isText && root.pathData !== ""
            anchors.centerIn: parent
            width: 24
            height: 24
            scale: root.size / 24
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.color
                strokeColor: "transparent"
                PathSvg { path: root.pathData }
            }
        }
        Icon {
            visible: !root.isText && root.pathData === ""
            anchors.centerIn: parent
            name: root.iconName
            size: root.size
            color: root.color
        }
    }
    HoverHandler { cursorShape: Theme.clickCursor } // the pointing hand when Theme.pointerCursors is on
}
