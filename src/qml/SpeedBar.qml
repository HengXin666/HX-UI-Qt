// SpeedBar: a small frameless always-on-top window with the live speed (like a desktop lyric bar or a net-speed
// ball). Drag it anywhere; it remembers where (QtCore Settings, category `settingsCategory`). clickThrough lets the
// mouse pass to what is underneath (it can then only be moved after turning it off again). barOpacity fades it.
// Wayland compositors may ignore always-on-top and the saved position (they place windows themselves).
//   SpeedBar { visible: settings.speedBar; up: traffic.up; down: traffic.down; upValues: ...; downValues: ... }
import QtQuick
import QtQuick.Window
import QtCore

Window {
    id: bar
    property alias up: face.up
    property alias down: face.down
    property alias upValues: face.upValues
    property alias downValues: face.downValues
    property alias showGraph: face.showGraph
    property alias offline: face.offline
    property alias upColor: face.upColor
    property alias downColor: face.downColor
    property alias tintedText: face.tintedText
    property bool clickThrough: false
    property real barOpacity: 0.95
    property string settingsCategory: "speedBar"
    signal activated() // double click: e.g. show the main window

    width: face.implicitWidth + 12
    height: face.implicitHeight + 12
    color: "transparent"
    opacity: barOpacity
    title: "speed"
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
           | Qt.NoDropShadowWindowHint | (clickThrough ? Qt.WindowTransparentForInput : 0)

    Settings {
        id: saved
        category: bar.settingsCategory
        property int x: -1
        property int y: -1
    }
    Component.onCompleted: {
        if (saved.x >= 0 && saved.y >= 0) {
            bar.x = saved.x;
            bar.y = saved.y;
        } else if (bar.screen) {
            bar.x = bar.screen.virtualX + bar.screen.width - bar.width - 24;
            bar.y = bar.screen.virtualY + bar.screen.height - bar.height - 64;
        }
    }
    onXChanged: savePos.restart()
    onYChanged: savePos.restart()
    Timer {
        id: savePos
        interval: 400
        onTriggered: { saved.x = bar.x; saved.y = bar.y; }
    }

    SpeedBarContent {
        id: face
        anchors.centerIn: parent
    }
    MouseArea {
        anchors.fill: parent
        enabled: !bar.clickThrough
        cursorShape: Qt.SizeAllCursor
        onPressed: bar.startSystemMove()
        onDoubleClicked: bar.activated()
    }
}
