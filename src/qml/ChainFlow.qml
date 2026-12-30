// ChainFlow: a left-to-right chain of hops (a request's path, a pipeline), each hop with a status.
//   model: [{ name, label, tone, iconName?, note? }]  tone: success | warning | danger | neutral | info
//   ChainFlow { model: [{ name: "程序", label: "chrome", tone: "success" }, { name: "规则", label: "MATCH",
//                         tone: "danger", note: "UDP 落到直连" }] }
// A danger hop gets a tinted fill, a red border and a marker on its top edge; the link into it turns red and
// dashed. `note` sits under its hop in the hop's colour. flowing: dots travel along the links (a check
// running); off, nothing animates. currentIndex highlights a hop; clicked(index) when the user picks one.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Item {
    id: root
    property var model: []
    property bool flowing: false
    property int currentIndex: -1
    property bool interactive: false
    property int hopMinWidth: 96
    signal clicked(int index)

    function toneColor(tone) {
        return tone === "danger" ? Theme.destructive : tone === "warning" ? Theme.warning
             : tone === "success" ? Theme.success : tone === "info" ? Theme.info : Theme.textFaint;
    }

    implicitWidth: Math.max(1, model.length) * (hopMinWidth + 28)
    implicitHeight: row.implicitHeight + 8 // room for a danger hop's marker above it

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 8
        spacing: 0

        Repeater {
            model: root.model
            delegate: RowLayout {
                id: cell
                required property var modelData
                required property int index
                readonly property color ink: root.toneColor(modelData.tone || "neutral")
                readonly property bool bad: modelData.tone === "danger"
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 0

                // the link into this hop: a line with a chevron, red and dashed into a danger hop
                Item {
                    visible: cell.index > 0
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: hop.height
                    Layout.alignment: Qt.AlignTop
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 2
                        spacing: cell.bad ? 3 : 0
                        Repeater {
                            model: cell.bad ? 4 : 1
                            Rectangle {
                                width: cell.bad ? 3 : 18
                                height: 2
                                radius: 1
                                color: cell.bad ? Theme.destructive : Theme.borderStrong
                                Behavior on color { ColorAnimation { duration: Theme.durBase } }
                            }
                        }
                    }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: 1
                        name: "chevron-right"
                        size: 12
                        color: cell.bad ? Theme.destructive : Theme.textFaint
                    }
                    Rectangle {
                        id: dot
                        visible: root.flowing && !Theme.reducedMotion
                        width: 5; height: 5; radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.brand
                        NumberAnimation on x {
                            running: dot.visible && root.visible
                            from: 0; to: 22
                            duration: Theme.durSlow * 2
                            loops: Animation.Infinite
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: root.hopMinWidth
                    Layout.alignment: Qt.AlignTop
                    spacing: Theme.space1

                    B.AbstractButton {
                        id: hop
                        Layout.fillWidth: true
                        implicitHeight: col.implicitHeight + Theme.space2 * 2
                        focusPolicy: root.interactive ? Qt.StrongFocus : Qt.NoFocus
                        hoverEnabled: root.interactive
                        Accessible.name: (cell.modelData.name || "") + " " + (cell.modelData.label || "")
                        onClicked: if (root.interactive) root.clicked(cell.index)
                        readonly property bool current: root.currentIndex === cell.index
                        HoverHandler { enabled: root.interactive; cursorShape: Qt.PointingHandCursor }

                        background: Rectangle {
                            radius: Theme.radiusMd
                            color: cell.bad ? Theme.destructiveSoft
                                 : hop.current ? Theme.brandSoft : hop.hovered ? Qt.tint(Theme.card, Theme.hover) : Theme.card
                            border.width: cell.bad || hop.current ? 1.5 : 1
                            border.color: cell.bad ? Theme.destructive
                                        : hop.current ? Qt.rgba(Theme.brand.r, Theme.brand.g, Theme.brand.b, 0.6) : Theme.border
                            Behavior on color { ColorAnimation { duration: Theme.durBase } }
                            Behavior on border.color { ColorAnimation { duration: Theme.durBase } }
                            FocusRing { shown: hop.visualFocus; radius: Theme.radiusMd + 3 }
                        }

                        contentItem: Item {
                            ColumnLayout {
                                id: col
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: Theme.space2 + 2
                                anchors.rightMargin: Theme.space2 + 2
                                spacing: 2
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.space1 + 1
                                    Icon {
                                        visible: (cell.modelData.iconName || "") !== ""
                                        name: cell.modelData.iconName || ""
                                        size: 12
                                        color: cell.ink
                                    }
                                    Rectangle {
                                        visible: (cell.modelData.iconName || "") === ""
                                        implicitWidth: 7; implicitHeight: 7; radius: 3.5
                                        color: cell.ink
                                        Behavior on color { ColorAnimation { duration: Theme.durBase } }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: cell.modelData.name || ""
                                        color: Theme.mutedForeground
                                        font.pixelSize: Theme.fontCaption
                                        elide: Text.ElideRight
                                    }
                                }
                                Text {
                                    id: label
                                    Layout.fillWidth: true
                                    text: cell.modelData.label || "—"
                                    color: cell.bad ? Theme.destructive : Theme.foreground
                                    font.pixelSize: Theme.fontSmall
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    HoverHandler { id: labelHover; enabled: label.truncated }
                                    Tooltip { text: label.text; shown: labelHover.hovered && label.truncated }
                                }
                            }
                        }

                        // the marker on a danger hop's top edge: pops in, then a soft halo
                        Rectangle {
                            id: marker
                            visible: cell.bad
                            width: 14; height: 14; radius: 7
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: -height / 2
                            color: Theme.destructive
                            border.width: 2
                            border.color: Theme.card
                            scale: cell.bad ? 1 : 0
                            Behavior on scale { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutBack } }
                            Text {
                                anchors.centerIn: parent
                                text: "!"
                                color: Theme.onSolid
                                font.pixelSize: 9
                                font.weight: Font.Bold
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: cell.modelData.note || ""
                        color: cell.modelData.tone === "danger" || cell.modelData.tone === "warning" ? cell.ink : Theme.textFaint
                        font.pixelSize: Theme.fontCaption
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }
}
