// PageHeader: the bar at the top of a page: a title with an optional subtitle on the left, actions on the right, and
// something before the title (a back or sidebar button). A hairline closes it at the bottom. Stateless.
// Port of HX-UI 2.33.0 src/components/ui/page-header.tsx:1-71 (PageHeader, "业务特化" for HX-Email).
//   PageHeader {
//       title: "收件箱"; subtitle: "12 封未读"
//       leading: IconButton { iconName: "panel-left"; tip: "侧栏" }
//       Button { size: "sm"; iconName: "refresh-cw"; text: "刷新" }    // children are the actions
//       Button { size: "sm"; kind: "primary"; text: "写邮件" }
//   }
// The actions never wrap or shrink; the title and subtitle elide. Under `narrowWidth` (HX-UI's sm, 640 px) the side
// padding drops from space6 to space3 and subtitleNarrow "hide" hides the subtitle ("truncate" keeps one line).
// sticky: for a header laid over the top of scrolling content (the caller pins it): the fill turns 72 % opaque and,
// given the content as `backdrop` (a sibling under the header, not its parent), what scrolls under it is blurred by
// Theme.blurGlass (page-header.tsx:40-44). The software renderer keeps the translucent fill without the blur.
// level (1-3) is the heading level readers announce (HX-UI `as` h1 / h2 / h3). fill / edge / minHeight stand for
// --hx-page-header-bg / -border / -height.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Item {
    id: root
    property string title: ""
    property string subtitle: ""
    property int level: 1
    property bool sticky: false
    property Item backdrop: null
    property string subtitleNarrow: "truncate" // truncate | hide
    property int narrowWidth: 640
    property int minHeight: 56 // 3.5rem
    property color fill: sticky ? Qt.rgba(Theme.background.r, Theme.background.g, Theme.background.b, 0.72) : Theme.background
    property color edge: Theme.border
    property alias leading: leadSlot.data
    default property alias actions: actionRow.data
    readonly property bool narrow: width > 0 && width < narrowWidth
    readonly property bool blurring: blur.active

    implicitWidth: row.implicitWidth + row.anchors.leftMargin + row.anchors.rightMargin
    implicitHeight: Math.max(minHeight, row.implicitHeight + 2 * Theme.space2) // py-2
    z: sticky ? 30 : 0 // --hx-page-header-z

    Loader { // what scrolls under a sticky header, blurred; built only while it shows
        id: blur
        anchors.fill: parent
        active: root.sticky && root.backdrop !== null && GraphicsInfo.api !== GraphicsInfo.Software
        sourceComponent: Item {
            ShaderEffectSource {
                id: behind
                sourceItem: root.backdrop
                hideSource: false
                visible: false
                width: root.width
                height: root.height
                sourceRect: { // re-taken when either of them moves
                    const b = root.backdrop;
                    void root.x, void root.y, void b.x, void b.y;
                    const p = root.mapToItem(b, 0, 0);
                    return Qt.rect(p.x, p.y, root.width, root.height);
                }
            }
            MultiEffect {
                anchors.fill: parent
                source: behind
                blurEnabled: true
                blur: 1
                blurMax: Theme.blurGlass
                autoPaddingEnabled: false
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: root.fill
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
    }
    Rectangle { // border-b
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Theme.hairline
        color: root.edge
    }
    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: root.narrow ? Theme.space3 : Theme.space6 // px-3 sm:px-6
        anchors.rightMargin: anchors.leftMargin
        spacing: Theme.space3 // gap-3
        Row {
            id: leadSlot
            visible: children.length > 0
            Layout.alignment: Qt.AlignVCenter
            spacing: Theme.space2
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 0
            Text {
                objectName: "pageHeaderTitle"
                Layout.fillWidth: true
                text: root.title
                color: Theme.textPrimary
                font.pixelSize: Theme.fontLarge // text-base
                font.weight: Font.DemiBold
                lineHeight: 24 // leading-6
                lineHeightMode: Text.FixedHeight
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                Accessible.role: Accessible.Heading
                Accessible.name: text
                Accessible.description: "h" + Math.max(1, Math.min(3, root.level))
            }
            Text {
                objectName: "pageHeaderSubtitle"
                Layout.fillWidth: true
                visible: root.subtitle !== "" && !(root.narrow && root.subtitleNarrow === "hide")
                text: root.subtitle
                color: Theme.textSecondary // muted-foreground
                font.pixelSize: Theme.fontCaption // text-xs
                lineHeight: 16 // leading-4
                lineHeightMode: Text.FixedHeight
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }
        Row {
            id: actionRow
            objectName: "pageHeaderActions"
            visible: children.length > 0
            Layout.alignment: Qt.AlignVCenter
            spacing: Theme.space2 // gap-2
        }
    }
}
