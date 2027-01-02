// ColorField: a colour value you can type or pick: a swatch button that opens a ColorPicker popup, and a hex field.
//   ColorField { value: prim.accent; onEdited: hex => engine.setPrimitive("dark", "accent", hex) }
// edited(hex) fires live while dragging in the picker, on Enter / focus out in the hex field, and on a swatch pick.
// swatches: optional quick picks shown in the popup under the picker.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

RowLayout {
    id: root
    property string value: "#000000"
    property var swatches: []
    property int fieldWidth: 96
    readonly property bool valid: /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$/.test(hexField.text)
    property alias popupOpen: popup.visible
    signal edited(string hex)

    function openPicker() { popup.open(); }
    onValueChanged: if (!hexField.activeFocus) hexField.text = value // typing breaks the field's binding
    spacing: Theme.space2

    B.AbstractButton {
        id: swatch
        implicitWidth: Theme.controlHeightSm
        implicitHeight: Theme.controlHeightSm
        focusPolicy: Qt.StrongFocus
        hoverEnabled: true
        Accessible.name: qsTr("选择颜色 %1").arg(root.value)
        onClicked: popup.visible ? popup.close() : popup.open()
        scale: pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic } }
        background: Rectangle {
            Ripple { anchors.fill: parent; radius: parent.radius; control: swatch }
            radius: Theme.radiusSm
            color: root.value
            border.width: 1
            border.color: swatch.hovered || popup.visible ? Theme.borderStrong : Theme.border
            FocusRing { shown: swatch.visualFocus; radius: Theme.radiusSm + 3 }
        }

        B.Popup {
            id: popup
            x: root.width - width // right-aligned with the field (it usually sits at a row's right edge)
            y: swatch.height + Theme.space1
            padding: Theme.space3
            margins: Theme.space2
            focus: true
            transformOrigin: B.Popup.TopRight
            background: PopupSurface { radius: Theme.radiusLg }
            enter: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
                    NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
                }
            }
            exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.durFast } }
            contentItem: ColumnLayout {
                spacing: Theme.space3
                ColorPicker {
                    id: picker
                    color: root.value
                    onMoved: c => root.edited(c.toString())
                    Keys.onReturnPressed: popup.close()
                }
                Flow {
                    visible: root.swatches.length > 0
                    Layout.preferredWidth: picker.implicitWidth
                    spacing: 6
                    Repeater {
                        model: root.swatches
                        delegate: B.AbstractButton {
                            id: quick
                            required property string modelData
                            implicitWidth: 20
                            implicitHeight: 20
                            focusPolicy: Qt.StrongFocus
                            Accessible.name: modelData
                            onClicked: root.edited(modelData)
                            background: Rectangle {
                                Ripple { anchors.fill: parent; radius: parent.radius; control: quick }
                                radius: 10
                                color: quick.modelData
                                border.width: root.value.toLowerCase() === quick.modelData.toLowerCase() ? 2 : 1
                                border.color: root.value.toLowerCase() === quick.modelData.toLowerCase() ? Theme.textPrimary : Theme.border
                                FocusRing { shown: quick.visualFocus; radius: 13 }
                            }
                        }
                    }
                }
            }
        }
    }
    TextField {
        id: hexField
        implicitWidth: root.fieldWidth
        size: "sm"
        font.family: Theme.fontMono
        text: root.value
        error: text.length > 0 && !root.valid
        Accessible.name: qsTr("十六进制颜色")
        onEditingFinished: if (root.valid && text.toLowerCase() !== root.value.toLowerCase()) root.edited(text)
    }
}
