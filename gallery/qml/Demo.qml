// Gallery block: a borderless Section titled with the component name and a one-line note on what it is for.
import QtQuick
import QtQuick.Layouts
import HxUi

Section {
    id: root
    property string name
    property string note: ""
    title: name
    description: note
    Layout.fillWidth: true
}
