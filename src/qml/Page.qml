// Page: a scrolling content page: title, subtitle and header actions, then the body.
//   Page {
//       title: "性能"; subtitle: "只在这一页打开时采样"
//       actions: [ Button { text: "刷新"; iconName: "refresh-cw" } ]
//       Card { ... }  Card { ... }
//   }
// Body children stack in a ColumnLayout (fill width). maxContentWidth caps very wide windows.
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
    property int maxContentWidth: 0 // 0 = no cap
    property int spacing: Theme.space4
    property bool scrollable: true
    property alias actions: actionRow.data
    default property alias content: body.data

    function scrollTo(item) {
        const p = item.mapToItem(col, 0, 0);
        contentY = Math.max(0, Math.min(p.y + col.y - padding, contentHeight - height));
    }

    clip: true
    contentWidth: width
    contentHeight: scrollable ? col.implicitHeight + 2 * padding : height
    interactive: scrollable
    boundsBehavior: Flickable.StopAtBounds
    B.ScrollBar.vertical: ScrollBar { visible: page.scrollable }

    ColumnLayout {
        id: col
        y: page.padding
        width: page.maxContentWidth > 0 ? Math.min(page.width - 2 * page.padding, page.maxContentWidth) : page.width - 2 * page.padding
        x: (page.width - width) / 2
        height: page.scrollable ? implicitHeight : page.height - 2 * page.padding
        spacing: page.spacing

        RowLayout {
            visible: page.title.length > 0 || actionRow.children.length > 0
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.space1
            spacing: Theme.space3
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.space1
                Text {
                    visible: text.length > 0
                    text: page.title
                    color: Theme.foreground
                    font.pixelSize: Theme.fontTitle + 2
                    font.weight: Font.DemiBold
                }
                Text {
                    visible: text.length > 0
                    text: page.subtitle
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontSmall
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
