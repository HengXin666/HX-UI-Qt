// MarkdownLabel: Markdown text (release notes, changelogs) whose links take the brand colour and open in the browser.
//   MarkdownLabel { Layout.fillWidth: true; text: release.body }
// Qt's Markdown text ignores linkColor, so links ([text](url) and bare http(s) URLs) are passed as inline HTML.
import QtQuick

Text {
    id: root
    property string markdown: ""
    textFormat: Text.MarkdownText
    text: tint(markdown, Theme.brand)
    wrapMode: Text.Wrap
    color: Theme.foreground
    font.pixelSize: Theme.fontSmall
    lineHeight: 1.15
    onLinkActivated: link => Qt.openUrlExternally(link)

    function tint(md, colour) {
        const a = (url, label) => '<a href="' + url + '"><font color="' + colour + '">' + label + '</font></a>';
        return md.replace(/\[([^\]]+)\]\((https?:\/\/[^)\s]+)\)/g, (m, label, url) => a(url, label))
                 .replace(/(^|\s)(https?:\/\/[^\s<]+)/g, (m, pre, url) => pre + a(url, url));
    }

    HoverHandler { cursorShape: root.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
