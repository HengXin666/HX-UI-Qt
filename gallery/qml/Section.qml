// Gallery block: a Card titled with the component name and a one-line note on what it is for.
import QtQuick
import QtQuick.Layouts
import HxUi

Card {
    id: root
    property string name
    property string note: ""
    title: name
    subtitle: note
    Layout.fillWidth: true
}
