// TopologyGraph: live traffic topology in columns (入口 → 规则 → 代理组 → 出口), Sankey style. Node height and
// ribbon width ∝ value; the layout (C++ TopologyLayout) orders each column to cut crossings, keeps slots
// stable across updates and folds a column past maxPerColumn into one "其他 N 项" node.
//   TopologyGraph {
//       columns: ["入口", "规则", "代理组", "出口"]
//       nodes: [{ id: "tun", column: 0, label: "TUN", sublabel: "utun", icon: "network", tone: "info", value: 0 }, ...]
//       links: [{ source: "tun", target: "rule:cn", value: 524288 }, ...]
//       label: v => HxUtil.formatBytes(v) + "/s"
//       animated: true
//       onNodeClicked: id => ...;  onLinkClicked: (source, target) => ...
//   }
// node.value may be 0: a node is at least as big as its in / out link sums. brand is passed through untouched.
// tone: brand | success | warning | danger | info | neutral, else a palette colour picked from the id.
// nodeDelegate: the content inside a node card; it declares `node`, `valueText` and `toneColor` (see TopologyNode).
// highlightNode: light the paths through one node from outside (a selection), as hover does, without a tooltip.
// hoverNode / hoverLink: what the pointer is over; set hoverNode to show a hover state (tooltip beside the node).
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var nodes: []
    property var links: []
    property var columns: ["入口", "规则", "代理组", "出口"]
    property var label: v => HxUtil.formatBytes(v) + "/s"
    property int maxPerColumn: 12
    property real nodeWidth: 168
    property real minNodeHeight: 34
    property real maxNodeHeight: 132 // 0 = the busiest column fills the height
    property bool animated: false
    property bool gradient: true
    property string highlightNode: ""
    property string otherLabel: "其他 %1 项"
    property Component nodeDelegate: Component { TopologyNode {} }
    property Component emptyState: Component { EmptyState { iconName: "route"; title: "暂无流量"; text: "有连接经过时这里显示路径" } }
    signal nodeClicked(string id)
    signal linkClicked(string source, string target)

    property string hoverNode: ""
    property string hoverLink: ""
    property string focusNode: ""
    readonly property string activeNode: hoverLink !== "" ? "" : hoverNode || focusNode || highlightNode
    // what is lit: null = everything at rest
    readonly property var lit: {
        layout.revision;
        if (hoverLink !== "") {
            const ends = hoverLink.split("\u001f");
            return { nodes: { [ends[0]]: true, [ends[1]]: true }, links: { [hoverLink]: true } };
        }
        return activeNode !== "" ? layout.trace(activeNode) : null;
    }
    readonly property bool running: animated && layout.flowing && visible && !Theme.reducedMotion
        && Window.visibility !== Window.Hidden && Window.visibility !== Window.Minimized

    function toneColor(tone, id) {
        switch (tone) {
        case "brand": return Theme.brand;
        case "success": return Theme.success;
        case "warning": return Theme.warning;
        case "danger": return Theme.destructive;
        case "info": return Theme.info;
        case "neutral": return Theme.mutedForeground;
        }
        return Theme.chartPalette[HxUtil.bucketOf(id, Theme.chartPalette.length)];
    }

    implicitWidth: 760
    implicitHeight: 420

    TopologyLayout {
        id: layout
        nodes: root.nodes
        links: root.links
        columns: root.columns.length
        width: area.width
        height: area.height
        nodeWidth: root.nodeWidth
        minNodeHeight: root.minNodeHeight
        maxNodeHeight: root.maxNodeHeight
        maxPerColumn: root.maxPerColumn
        otherLabel: root.otherLabel
    }

    // column titles over each column
    Repeater {
        model: root.columns
        delegate: Text {
            required property string modelData
            required property int index
            x: root.columns.length > 1 ? index * (area.width - root.nodeWidth) / (root.columns.length - 1) + Theme.space1 : 0
            text: modelData
            color: Theme.textFaint
            font.pixelSize: Theme.fontCaption
            font.weight: Font.Medium
            font.letterSpacing: 0.4
        }
    }

    Item {
        id: area
        anchors.fill: parent
        anchors.topMargin: Theme.fontCaption + Theme.space3
        visible: layout.linkCount > 0

        HoverHandler { id: pointer }

        Repeater {
            model: layout.linkModel
            delegate: TopologyLink {
                required property string key
                required property string source
                required property string target
                required property real value
                required x0
                required y0
                required x1
                required y1
                required band
                required property string sourceTone
                required property string targetTone
                anchors.fill: parent
                color0: root.toneColor(sourceTone, source)
                color1: root.toneColor(targetTone, target)
                gradient: root.gradient
                strength: root.lit === null ? (Theme.dark ? 0.34 : 0.3) : root.lit.links[key] ? 0.72 : 0.07
                flowing: root.running && value > 0 && (root.lit === null || !!root.lit.links[key])
                onHoveredChanged: {
                    if (hovered) root.hoverLink = key;
                    else if (root.hoverLink === key) root.hoverLink = "";
                }
                onClicked: root.linkClicked(source, target)
            }
        }

        Repeater {
            model: layout.nodeModel
            delegate: Item {
                id: cell
                required property string key
                required property real nx
                required property real ny
                required property real nw
                required property real nh
                required property real value
                required property string label
                required property string sublabel
                required property string icon
                required property string brand
                required property string tone
                required property int folded
                required property var node
                readonly property color toneColor: root.toneColor(tone, key)
                readonly property bool dimmed: root.lit !== null && !root.lit.nodes[key]

                x: nx
                y: ny
                width: nw
                height: nh
                opacity: dimmed ? 0.35 : 1
                activeFocusOnTab: true
                Behavior on x { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                onActiveFocusChanged: {
                    if (activeFocus) root.focusNode = key;
                    else if (root.focusNode === key) root.focusNode = "";
                }
                Keys.onReturnPressed: root.nodeClicked(key)
                Keys.onEnterPressed: root.nodeClicked(key)
                Keys.onSpacePressed: root.nodeClicked(key)

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusSm
                    color: nodeHover.hovered ? Theme.popoverHover : Theme.popover
                    border.color: nodeHover.hovered || root.activeNode === cell.key ? Theme.borderStrong : Theme.border
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                    Rectangle {
                        x: 3; y: 5
                        width: 3
                        height: parent.height - 10
                        radius: 1.5
                        color: cell.toneColor
                    }
                    FocusRing { shown: cell.activeFocus; radius: Theme.radiusSm + 3 }
                }
                Loader {
                    id: content
                    anchors.fill: parent
                    sourceComponent: root.nodeDelegate
                }
                Binding { when: content.item !== null; target: content.item; property: "node"; value: ({ id: cell.key, label: cell.label, sublabel: cell.sublabel, icon: cell.icon, brand: cell.brand, tone: cell.tone, value: cell.value, folded: cell.folded, data: cell.node }) }
                Binding { when: content.item !== null; target: content.item; property: "valueText"; value: root.label(cell.value) }
                Binding { when: content.item !== null; target: content.item; property: "toneColor"; value: cell.toneColor }

                HoverHandler {
                    id: nodeHover
                    cursorShape: Qt.PointingHandCursor
                    onHoveredChanged: {
                        if (hovered) root.hoverNode = cell.key;
                        else if (root.hoverNode === cell.key) root.hoverNode = "";
                    }
                }
                TapHandler { onTapped: root.nodeClicked(cell.key) }
            }
        }

        // tooltip: at the pointer, or beside the node when hovered from outside (hoverNode set) or focused
        Rectangle {
            id: tip
            readonly property var info: {
                layout.revision;
                const key = root.hoverLink || root.hoverNode || root.focusNode;
                const d = key !== "" ? layout.describe(key) : null;
                return d && d.title !== undefined ? d : null;
            }
            readonly property bool atPointer: pointer.hovered && (root.hoverLink !== "" || root.hoverNode !== "")
            visible: info !== null
            z: 10
            width: tipText.implicitWidth + 2 * Theme.space2 + 2
            height: tipText.implicitHeight + 2 * Theme.space1 + 4
            radius: Theme.radiusSm - 2
            color: Theme.popover
            border.color: Theme.borderStrong
            readonly property point at: atPointer ? Qt.point(pointer.point.position.x + 14, pointer.point.position.y + 16)
                : info ? Qt.point(info.x + info.w + Theme.space2, info.y) : Qt.point(0, 0)
            x: Math.max(0, Math.min(at.x, area.width - width))
            y: Math.max(0, Math.min(at.y, area.height - height))
            Text {
                id: tipText
                anchors.centerIn: parent
                textFormat: Text.StyledText
                text: !tip.info ? "" : (tip.info.title + "<br><font color='" + Theme.mutedForeground + "'>"
                      + root.label(tip.info.value) + (tip.info.detail ? " · " + tip.info.detail : "") + "</font>")
                color: Theme.popoverForeground
                font.pixelSize: Theme.fontSmall
            }
        }
    }

    Loader {
        anchors.centerIn: parent
        active: layout.linkCount === 0
        sourceComponent: root.emptyState
    }
}
