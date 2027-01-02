// 新建下载: FileTreeSelector for a torrent's files, DropZone as an empty-state box and as a window overlay.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    property string lastDrop: ""
    function sortBig() { sortMode.currentIndex = 1; }
    function closeAll() { sortMode.currentIndex = 0; }

    title: "新建下载"
    subtitle: "选种子里要下的文件, 拖入链接或文件新建任务. 选择结果是文件序号 (checkedFiles), 交给下载引擎."

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            Layout.preferredWidth: 3
            Layout.alignment: Qt.AlignTop
            name: "FileTreeSelector"
            note: "由路径建目录树, 文件夹三态勾选 (部分选中显示 −), 全选 / 全不选 / 反选, 已选数量与大小. Space 勾选当前行, Ctrl+A 全选, Ctrl+I 反选. 排序: 文件夹在前或最大的在前 (sortBySize)"
            actions: [ SegmentedControl { id: sortMode; size: "sm"; model: ["文件夹在前", "最大的在前"] } ]
            FileTreeSelector {
                id: selector
                sortBySize: sortMode.currentIndex === 1
                Layout.fillWidth: true
                Layout.preferredHeight: 420
                files: Demo.torrentFiles()
                // the extras and one subtitle unticked, so the folders show both partial and empty boxes
                Component.onCompleted: checkedFiles = [0, 1, 2, 3, 4, 5, 6, 11]
            }
        }
        ColumnLayout {
            Layout.preferredWidth: 2
            Layout.alignment: Qt.AlignTop
            spacing: Theme.space4
            Demo {
                name: "DropZone · 空状态"
                note: "placeholder: 虚线框, 点击 / Enter / Space 请求选择文件 (browseRequested); 拖入时变成高亮"
                DropZone {
                    Layout.fillWidth: true
                    implicitHeight: 128
                    placeholder: true
                    onBrowseRequested: win.toast("打开文件选择器", "info")
                    onDropped: (urls, text) => page.lastDrop = urls.length ? urls.join("\n") : text
                }
                Text {
                    visible: page.lastDrop.length > 0
                    Layout.fillWidth: true
                    text: "收到: " + page.lastDrop
                    elide: Text.ElideMiddle
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontCaption
                }
            }
            Demo {
                name: "DropZone · 覆盖层"
                note: "盖在任务列表上, 平时不可见也不拦鼠标; 有可接受的拖入时淡入 (这里 highlighted 固定显示)"
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 196
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 2
                        TransferRow { Layout.fillWidth: true; name: "debian-13.2.0-amd64-netinst.iso"; totalBytes: 662700032; doneBytes: 301989888; speed: 8493465; status: "downloading" }
                        TransferRow { Layout.fillWidth: true; name: "Frieren - NCOP.mkv"; totalBytes: 224395264; doneBytes: 224395264; status: "done" }
                        TransferRow { Layout.fillWidth: true; name: "cover.png"; totalBytes: 6710886; doneBytes: 0; status: "queued" }
                    }
                    DropZone {
                        id: overlay
                        anchors.fill: parent
                        highlighted: true
                        title: "松开以添加 3 个链接"
                        subtitle: "magnet:?xt=urn:btih:… 等 3 项"
                        onDropped: (urls, text) => page.lastDrop = urls.length ? urls.join("\n") : text
                    }
                }
            }
        }
    }
}
