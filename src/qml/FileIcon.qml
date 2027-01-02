// FileIcon: the icon of a file or folder from a VS Code file icon theme (FileIcons.theme; default the bundled
// Material Icon Theme 5.41.0, MIT, third_party/material-icon-theme). Port of HX-UI 2.28 FileIcon (commit 2e2006b,
// src/components/ui/file-icon.tsx): the name resolves as VS Code does (FileIcons), a light page uses the theme's
// light variants, `kind` is a semantic kind (skill, readme, package, src, tests, ...) landing on the theme's own icon.
//   FileIcon { name: "package.json" }
//   FileIcon { name: "src"; folder: true; open: expanded; size: 20 }
//   FileIcon { name: "AGENTS.md"; kind: "rules" }
// The SVG is rendered at the device pixel size (sourceSize). A theme with no icon for it draws nothing.
import QtQuick
import QtQuick.Window

Item {
    id: root
    property string name: ""
    property bool folder: false
    property bool open: false
    property string kind: ""
    property int size: 16
    property bool light: !Theme.dark // the theme's light variants on a light page
    readonly property string iconSource: (FileIcons.revision, FileIcons.source(name, folder, open, light, kind))
    readonly property alias source: img.source
    readonly property alias status: img.status // Image.Ready once drawn

    // Image's implicit size is read-only (it follows the pixmap), so the icon is an Item of `size` holding the Image.
    implicitWidth: size
    implicitHeight: size
    Accessible.role: Accessible.Graphic
    Accessible.name: name

    Image {
        id: img
        anchors.fill: parent
        source: root.iconSource
        sourceSize.width: root.size * Screen.devicePixelRatio
        sourceSize.height: root.size * Screen.devicePixelRatio
        fillMode: Image.PreserveAspectFit
        smooth: true
    }
}
