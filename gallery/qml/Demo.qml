// Gallery block: a borderless Section titled with the component name. `note` is kept for the source reader only
// (the gallery does not print a grey explanation under every block).
import QtQuick
import QtQuick.Layouts
import HxUi

Section {
    id: root
    property string name
    property string note: ""
    title: name
    Layout.fillWidth: true
}
