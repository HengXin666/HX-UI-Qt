// Page: a scrolling content page: title, subtitle and header actions, then the body.
//   Page {
//       title: "性能"; subtitle: "只在这一页打开时采样"
//       actions: [ Button { text: "刷新"; iconName: "refresh-cw" } ]
//       Section { ... }  Section { ... }
//   }
// Body children stack in a ColumnLayout (fill width). The column is capped at maxContentWidth
// (Theme.maxContentWidth, ~820 px) and centred, so a wide window never stretches text into one long line; set
// it to 0 for full-width pages (tables, canvases). A page fades in and rises 8 px when it is created (a page
// switch); reduced motion shows it at once; inside a PageHost the host animates the switch instead.
// scrollTo(item) brings a body item into view.
// scrollable: false pins the page to the window height instead: the body fills what is left under the
// header, so a table or log view inside it can take Layout.fillHeight and scroll by itself.
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts

Flickable {
    id: page
    property string title: ""
    property string subtitle: ""
    property int padding: Theme.space6
    property int maxContentWidth: Theme.maxContentWidth // 0 = no cap
    property int spacing: Theme.space6
    property real entered: 1
    property bool scrollable: true
    property alias actions: actionRow.data
    default property alias content: body.data

    function scrollTo(item) {
        const p = item.mapToItem(col, 0, 0);
        contentY = Math.max(0, Math.min(p.y + col.y - padding, contentHeight - height));
    }

    clip: true
    // the software scene graph does not clip Shape icons (they would paint outside the page); a layer does
    layer.enabled: GraphicsInfo.api === GraphicsInfo.Software && contentHeight > height && entered === 1
    // the page paints its own background: a layer starts from a cleared (black) texture, and a page stacked over
    // another (a transition) must not show through
    Rectangle {
        parent: page
        z: -1
        anchors.fill: parent
        color: Theme.background
    }
    contentWidth: width
    contentHeight: scrollable ? col.implicitHeight + 2 * padding : height
    interactive: scrollable
    boundsBehavior: Flickable.StopAtBounds
    HxSmoothScroll.duration: Theme.durBase // smooth wheel, 1:1 touchpad
    B.ScrollBar.vertical: ScrollBar { visible: page.scrollable }

    // that software layer can lose the transparent areas of a tall page (they read black): paint the background in it
    Rectangle { parent: page; z: -1; anchors.fill: parent; color: Theme.background; visible: page.layer.enabled }

    Component.onCompleted: if (Theme.durBase > 0 && !(parent && parent.pageHostSlot === true)) enter.start()
    NumberAnimation {
        id: enter
        target: page
        property: "entered"
        from: 0
        to: 1
        duration: Theme.durBase
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.easeOut
    }

    ColumnLayout {
        id: col
        y: page.padding + 8 * (1 - page.entered)
        opacity: page.entered
        width: page.maxContentWidth > 0 ? Math.min(page.width - 2 * page.padding, page.maxContentWidth) : page.width - 2 * page.padding
        x: (page.width - width) / 2
        height: page.scrollable ? implicitHeight : page.height - 2 * page.padding
        spacing: page.spacing

        RowLayout {
            visible: page.title.length > 0 || actionRow.children.length > 0
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.space2
            spacing: Theme.space3
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.space1
                Text {
                    visible: text.length > 0
                    text: page.title
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontHeading
                    font.weight: Font.DemiBold
                }
                Text {
                    visible: text.length > 0
                    text: page.subtitle
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontBody
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
            }
            Row { id: actionRow; spacing: Theme.space2; Layout.alignment: Qt.AlignVCenter }
        }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: !page.scrollable
            spacing: page.spacing
        }
    }
}
