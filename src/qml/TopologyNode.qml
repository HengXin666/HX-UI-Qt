// TopologyNode: the default content of a TopologyGraph node: a mark on a tone tint (the brand's BrandIcon when
// `brand` is set or the label names a known brand, else the Lucide `icon`, else the label's first letter), the
// label and sublabel, and the value at the right. A custom nodeDelegate declares the same three properties and the
// graph fills them; it may reuse this and change one part.
//   nodeDelegate: Component { TopologyNode {} }
// node: { id, label, sublabel, icon, brand, tone, value, folded, data (the input node object) }
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var node: ({})
    property string valueText: ""
    property color toneColor: Theme.brand
    readonly property bool roomy: height >= 46
    readonly property string brandSlug: {
        const b = root.node.brand || HxBrands.brandFor(root.node.label || "")
        return b !== "" && HxBrands.has(b) ? b : ""
    }
    readonly property string iconName: brandSlug === "" ? (root.node.icon || "") : ""

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.space2 + 2
        anchors.rightMargin: Theme.space2
        spacing: Theme.space2

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 22
            implicitHeight: 22
            radius: Theme.radiusSm - 2
            color: Qt.rgba(root.toneColor.r, root.toneColor.g, root.toneColor.b, Theme.dark ? 0.2 : 0.14)
            BrandIcon {
                anchors.centerIn: parent
                visible: root.brandSlug !== ""
                brand: root.brandSlug
                size: 14
                colored: true
            }
            Icon {
                anchors.centerIn: parent
                visible: root.iconName !== ""
                name: root.iconName
                size: 13
                color: root.toneColor
            }
            Text {
                anchors.centerIn: parent
                visible: root.brandSlug === "" && root.iconName === ""
                text: HxUtil.initialOf(root.node.label || "") || "·"
                color: root.toneColor
                font.pixelSize: Theme.fontSmall
                font.weight: Font.DemiBold
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1
            RowLayout {
                spacing: Theme.space2
                Text {
                    Layout.fillWidth: true
                    text: root.node.label || ""
                    color: Theme.foreground
                    font.pixelSize: Theme.fontSmall
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Text { visible: !root.roomy; text: root.valueText; color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption; font.family: Theme.fontMono }
            }
            RowLayout {
                visible: root.roomy
                spacing: Theme.space2
                Text {
                    Layout.fillWidth: true
                    text: root.node.sublabel || ""
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontCaption
                    elide: Text.ElideRight
                }
                Text { text: root.valueText; color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption; font.family: Theme.fontMono }
            }
        }
    }
}
