// ColorPicker: a lightweight colour picker: a saturation / value area, a hue strip and a hex field. No dialog;
// put it inline or in a popup (ColorField does). Emits moved() live while dragging and accepted() on release,
// Enter in the hex field, or a keyboard step.
//   ColorPicker { color: "#339cff"; onMoved: c => preview = c; onAccepted: c => save(c) }
// Keyboard: Tab to the area (arrows move saturation / value, Shift = bigger steps), the strip (Left / Right hue)
// and the hex field. The spectrum is the only colour here not taken from Theme: it is what is being picked.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property color color: "#339cff"
    property real hue: 0
    property real sat: 0
    property real val: 0
    property bool dragging: false
    readonly property color current: Qt.hsva(hue, sat, val, 1)
    readonly property string hex: current.toString()
    signal moved(color c)
    signal accepted(color c)

    function syncFrom(c) {
        if (c.hsvHue >= 0)
            hue = c.hsvHue;
        sat = c.hsvSaturation;
        val = c.hsvValue;
    }
    function set(h, s, v, done) {
        hue = Math.max(0, Math.min(0.9999, h));
        sat = Math.max(0, Math.min(1, s));
        val = Math.max(0, Math.min(1, v));
        moved(current);
        if (done)
            accepted(current);
    }
    onColorChanged: if (!dragging && color.toString() !== hex) syncFrom(color)
    onHexChanged: if (!hexField.activeFocus) hexField.text = hex
    Component.onCompleted: syncFrom(color)

    implicitWidth: 232
    spacing: Theme.space3

    // ---- saturation / value ----
    Item {
        id: area
        Layout.fillWidth: true
        Layout.preferredHeight: 148
        activeFocusOnTab: true
        Accessible.role: Accessible.ColorChooser
        Accessible.name: qsTr("饱和度与明度")
        Keys.onPressed: event => {
            const d = event.modifiers & Qt.ShiftModifier ? 0.1 : 0.02;
            const moves = { [Qt.Key_Left]: [-d, 0], [Qt.Key_Right]: [d, 0], [Qt.Key_Up]: [0, d], [Qt.Key_Down]: [0, -d] };
            const m = moves[event.key];
            if (m) { root.set(root.hue, root.sat + m[0], root.val + m[1], true); event.accepted = true; }
        }
        Rectangle {
            id: field
            anchors.fill: parent
            radius: Theme.radiusMd
            color: Qt.hsva(root.hue, 1, 1, 1)
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.hsva(0, 0, 1, 1) }
                    GradientStop { position: 1; color: Qt.hsva(0, 0, 1, 0) }
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.hsva(0, 0, 0, 0) }
                    GradientStop { position: 1; color: Qt.hsva(0, 0, 0, 1) }
                }
            }
        }
        Rectangle { anchors.fill: parent; radius: Theme.radiusMd; color: "transparent"; border.width: Theme.hairline; border.color: Theme.border }
        Knob { x: root.sat * area.width - width / 2; y: (1 - root.val) * area.height - height / 2; fill: root.current }
        FocusRing { shown: area.activeFocus; radius: Theme.radiusMd + 3 }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            function pick(m, done) { root.set(root.hue, m.x / width, 1 - m.y / height, done); }
            onPressed: m => { root.dragging = true; area.forceActiveFocus(); pick(m, false); }
            onPositionChanged: m => pick(m, false)
            onReleased: m => { pick(m, true); root.dragging = false; }
        }
    }

    // ---- hue ----
    Item {
        id: strip
        Layout.fillWidth: true
        Layout.preferredHeight: 12
        activeFocusOnTab: true
        Accessible.role: Accessible.Slider
        Accessible.name: qsTr("色相")
        Keys.onLeftPressed: event => root.set(root.hue - (event.modifiers & Qt.ShiftModifier ? 0.05 : 0.01), root.sat, root.val, true)
        Keys.onRightPressed: event => root.set(root.hue + (event.modifiers & Qt.ShiftModifier ? 0.05 : 0.01), root.sat, root.val, true)
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0 / 6; color: Qt.hsva(0 / 6, 1, 1, 1) }
                GradientStop { position: 1 / 6; color: Qt.hsva(1 / 6, 1, 1, 1) }
                GradientStop { position: 2 / 6; color: Qt.hsva(2 / 6, 1, 1, 1) }
                GradientStop { position: 3 / 6; color: Qt.hsva(3 / 6, 1, 1, 1) }
                GradientStop { position: 4 / 6; color: Qt.hsva(4 / 6, 1, 1, 1) }
                GradientStop { position: 5 / 6; color: Qt.hsva(5 / 6, 1, 1, 1) }
                GradientStop { position: 1; color: Qt.hsva(0.9999, 1, 1, 1) }
            }
        }
        Knob { x: root.hue * strip.width - width / 2; anchors.verticalCenter: parent.verticalCenter; fill: Qt.hsva(root.hue, 1, 1, 1) }
        FocusRing { shown: strip.activeFocus; radius: height / 2 + 3 }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            function pick(m, done) { root.set((m.x - 4) / strip.width, root.sat, root.val, done); }
            onPressed: m => { root.dragging = true; strip.forceActiveFocus(); pick(m, false); }
            onPositionChanged: m => pick(m, false)
            onReleased: m => { pick(m, true); root.dragging = false; }
        }
    }

    // ---- hex ----
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2
        Rectangle {
            implicitWidth: Theme.controlHeightSm
            implicitHeight: Theme.controlHeightSm
            radius: Theme.radiusSm
            color: root.current
            border.width: 1
            border.color: Theme.border
        }
        TextField {
            id: hexField
            Layout.fillWidth: true
            size: "sm"
            font.family: Theme.fontMono
            text: root.hex
            error: text.length > 0 && !/^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$/.test(text)
            Accessible.name: qsTr("十六进制颜色")
            onEditingFinished: {
                if (error)
                    return;
                const c = Qt.color(text.charAt(0) === "#" ? text : "#" + text);
                root.syncFrom(c);
                root.moved(root.current);
                root.accepted(root.current);
            }
        }
    }

    component Knob: Rectangle {
        property color fill
        width: 14
        height: 14
        radius: 7
        color: fill
        border.width: 2
        border.color: Theme.onSolid
        Rectangle { anchors.fill: parent; anchors.margins: -1; radius: width / 2; color: "transparent"; border.width: 1; border.color: Theme.shadow }
    }
}
