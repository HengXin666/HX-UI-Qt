// MorphPill: a small glass capsule (a status, a live value) that morphs open into a panel and back, as the
// iOS / macOS pills that grow into a live chart. One surface does both: it springs from the capsule's rect and
// radius to the panel's (ExpandTransition, geometry mode), the capsule's row fades out early and the panel's
// content fades in late. The capsule keeps its place in the layout; the panel opens over its neighbours.
//   MorphPill {
//       iconName: "activity"; text: "CPU"; value: cpu.toFixed(0) + "%"
//       panelWidth: 360; panelHeight: 200
//       panel: Component { LineChart { series: [{ name: "CPU", values: history }] } }
//   }
// Click, Space or Enter toggles it; Esc or a click on the panel's header folds it. expanded is the state (bind it
// to open from code). The panel content is created on opening and dropped once folded, so a live chart inside it
// does not draw while the pill is closed; feed it only while `expanded` and nothing runs at rest.
// growFrom: "topLeft" (default, the panel opens down and right) | "topRight" | "center" (centred on the pill).
// The surface is a PopupSurface with liquid: true: LiquidGlass under Theme.material "liquid", the elevated fill else.
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root
    property bool expanded: false
    property string iconName: ""
    property string text: ""
    property string value: ""
    property string title: text
    property Component panel: null
    property real panelWidth: 360
    property real panelHeight: 220
    property string growFrom: "topLeft"

    implicitWidth: pillRow.implicitWidth + 2 * Theme.space3
    implicitHeight: Theme.controlHeight
    z: expanded || morph.running ? 10 : 0
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: text
    onExpandedChanged: expanded ? morph.open() : morph.close()
    Keys.onSpacePressed: expanded = !expanded
    Keys.onReturnPressed: expanded = !expanded
    Keys.onEscapePressed: event => { if (expanded) expanded = false; else event.accepted = false; }

    ExpandTransition {
        id: morph
        surface: frame
        from: Qt.rect(0, 0, root.width, root.height) // the capsule, in the frame's parent (this item)
        progress: 0
        radiusFrom: root.height / 2
        radiusTo: Theme.radiusXl
    }
    Item { // the panel's rect; only the morph shape inside it draws
        id: frame
        x: root.growFrom === "topRight" ? root.width - width : root.growFrom === "center" ? (root.width - width) / 2 : 0
        y: root.growFrom === "center" ? (root.height - height) / 2 : 0
        width: Math.max(root.width, root.panelWidth)
        height: Math.max(root.height, root.panelHeight)

        PopupSurface {
            id: surface
            x: morph.localX
            y: morph.localY
            width: morph.localWidth
            height: morph.localHeight
            radius: morph.radius
            liquid: true
            elevation: morph.progress > 0.02 ? 2 : 0
            clip: true
            RowLayout { // the capsule's row, fading out as it opens
                id: pillRow
                x: Theme.space3
                height: root.height
                spacing: Theme.space2
                opacity: morph.originOpacity
                visible: opacity > 0
                Icon { visible: root.iconName !== ""; name: root.iconName; size: 14; color: Theme.textSecondary }
                Text { text: root.text; color: Theme.textPrimary; font.pixelSize: Theme.fontBody }
                Text { visible: root.value !== ""; text: root.value; color: Theme.textSecondary
                       font.pixelSize: Theme.fontBody; font.features: { "tnum": 1 } }
            }
            Item { // the panel: header and content, fading in late
                width: frame.width
                height: frame.height
                opacity: morph.contentOpacity
                visible: morph.progress > 0
                RowLayout {
                    id: header
                    x: Theme.space4
                    width: parent.width - 2 * Theme.space4
                    height: Theme.controlHeightLg
                    spacing: Theme.space2
                    Icon { visible: root.iconName !== ""; name: root.iconName; size: 15; color: Theme.textSecondary }
                    Text { Layout.fillWidth: true; text: root.title; color: Theme.textPrimary
                           font.pixelSize: Theme.fontBody; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    Text { visible: root.value !== ""; text: root.value; color: Theme.textPrimary
                           font.pixelSize: Theme.fontLarge; font.features: { "tnum": 1 } }
                    TapHandler { onTapped: root.expanded = false }
                }
                Loader {
                    x: Theme.space3
                    y: header.height
                    width: parent.width - 2 * Theme.space3
                    height: parent.height - header.height - Theme.space3
                    active: root.panel !== null && (root.expanded || morph.progress > 0)
                    sourceComponent: root.panel
                }
            }
        }
        Item { // the focus ring round the capsule (the surface clips its own children)
            x: surface.x; y: surface.y; width: surface.width; height: surface.height
            FocusRing { shown: root.activeFocus && !root.expanded; radius: surface.radius + 3 }
        }
    }
    TapHandler {
        enabled: !root.expanded
        onTapped: { root.forceActiveFocus(); root.expanded = true; }
    }
}
