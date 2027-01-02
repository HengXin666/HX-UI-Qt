// 文件: TreeList over a small folder tree (demoTree from main.cpp) next to a DetailList of its files, the
// parts of a file picker or manager; PathBar is on 按钮与输入. The list shows the file manager parts: a
// model-driven context Menu, F2 rename, type-to-jump, drops onto folder rows, column grips, keep-by-key.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    property string sortKey: "name"
    property bool ascending: true
    property string last: "右键行或空白处, F2 改名, 直接输入名字跳转, 拖文件到文件夹行"

    // screenshot extras (gallery Main.qml): the context menu on a row, and a rename in progress
    function openMenu() { list.forceActiveFocus(); list.select(3, 0); list.contextAt(0, 0, true); }
    function openRename() { list.forceActiveFocus(); list.select(5, 0); list.renameIndex = 5; }
    // the 打开方式 submenu open: programs with their own icons (an image file, a theme icon, a Lucide fallback)
    function openWith() {
        openMenu();
        Qt.callLater(() => { ctx.currentIndex = 1; ctx.itemAt(1).triggered(); });
    }
    function closeAll() { ctx.close(); list.renameIndex = -1; }

    title: "文件"
    subtitle: "文件树与详细列表。"

    ListModel {
        id: files
        ListElement { name: "2026"; iconName: "folder"; sizeText: ""; modifiedText: "2026-12-20 18:02"; dim: false; size: 0; folder: true }
        ListElement { name: "东京"; iconName: "folder"; sizeText: ""; modifiedText: "2026-11-03 09:41"; dim: false; size: 0; folder: true }
        ListElement { name: ".thumbnails"; iconName: "folder"; sizeText: ""; modifiedText: "2026-10-01 12:00"; dim: true; size: 0; folder: true }
        ListElement { name: "IMG_0412.jpg"; iconName: "image"; sizeText: "3.2 MB"; modifiedText: "2026-12-24 21:15"; dim: false; size: 3355443; folder: false }
        ListElement { name: "IMG_0413.jpg"; iconName: "image"; sizeText: "2.9 MB"; modifiedText: "2026-12-24 21:16"; dim: false; size: 3040870; folder: false }
        ListElement { name: "夜景 合成.png"; iconName: "image"; sizeText: "18.4 MB"; modifiedText: "2026-12-25 00:03"; dim: false; size: 19293798; folder: false }
        ListElement { name: "旅行记录.md"; iconName: "file-text"; sizeText: "6.1 KB"; modifiedText: "2026-12-26 10:20"; dim: false; size: 6246; folder: false }
        ListElement { name: "片段.mkv"; iconName: "film"; sizeText: "412 MB"; modifiedText: "2026-12-22 19:48"; dim: false; size: 432013312; folder: false }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 380
        spacing: Theme.space3
        Card {
            Layout.preferredWidth: 260
            Layout.fillHeight: true
            title: "文件夹"
            fillContent: true
            TreeList {
                id: tree
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: demoTree
                Component.onCompleted: { expandRecursively(-1, 2); reveal(demoTree.index(0, 0, demoTree.index(0, 0))); }
                contextMenu: treeMenu // right click or Menu key on a folder: made current, then the menu
            }
        }
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            title: "图片"
            fillContent: true
            subtitle: files.count + " 项 · 选中 " + list.selectionCount + " · " + page.last
            DetailList {
                id: list
                headerColor: Theme.card
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: files
                titleRole: "name"
                titleSortKey: "name"
                sortKey: page.sortKey
                ascending: page.ascending
                columns: [{ role: "sizeText", title: "大小", width: 90, align: "right", sortKey: "size" },
                          { role: "modifiedText", title: "修改时间", width: 150, sortKey: "modified" }]
                onColumnWidthsChanged: page.last = "列宽 " + columnWidths.join(" / ")
                keyRole: "name"
                typeAheadRole: "name"
                folderRole: "folder"
                renamable: true
                acceptDrops: true
                onSortRequested: (key, asc) => { page.sortKey = key; page.ascending = asc; }
                onContextRequested: (i, x, y) => {
                    ctx.row = i;
                    ctx.model = i < 0 ? page.blankMenu : page.rowMenu(files.get(i).folder);
                    ctx.popup(list, x, y);
                }
                onRenameCommitted: (i, text) => { files.setProperty(i, "name", text); page.last = "改名为 " + text; }
                onDropOnIndex: (i, urls, action) => page.last = urls.length + " 个文件放进 " + (i < 0 ? "当前文件夹" : files.get(i).name)
                Component.onCompleted: { select(3, 0); select(5, Qt.ControlModifier); }
            }
        }
    }

    readonly property var blankMenu: [
        { id: "new-folder", text: "新建文件夹", icon: "folder-plus", shortcut: "Ctrl+Shift+N" },
        { id: "paste", text: "粘贴", icon: "clipboard", shortcut: "Ctrl+V", enabled: false },
        { separator: true },
        { text: "排序方式", icon: "arrow-up-down", children: [
            { id: "sort-name", text: "名称", checkable: true, checked: true }, { id: "sort-size", text: "大小", checkable: true } ] }
    ]
    function rowMenu(folder) {
        return [
            { id: "open", text: folder ? "打开" : "用默认程序打开", icon: folder ? "folder-open" : "external-link", shortcut: "Enter" },
            { text: "打开方式", icon: "layers", children: [
                { id: "app/studio", text: "HXLoLi Studio", icon: Demo.studioIcon },
                { id: "app/pxy", text: "hx-pxy", icon: Demo.icon },
                { id: "app/gwenview", text: "Gwenview", themeIcon: "org.kde.gwenview", icon: "image" },
                { separator: true }, { id: "app/other", text: "其他程序…", icon: "app-window" } ] },
            { id: "cut", text: "剪切", icon: "scissors", shortcut: "Ctrl+X" },
            { id: "copy", text: "复制", icon: "copy", shortcut: "Ctrl+C" },
            { id: "rename", text: "重命名", icon: "pencil", shortcut: "F2" },
            { separator: true },
            { id: "trash", text: "移到回收站", icon: "trash-2", shortcut: "Del", danger: true }
        ];
    }
    Menu {
        id: ctx
        property int row: -1
        property int renameAfter: -1
        onTriggered: id => {
            if (id === "rename")
                renameAfter = row;
            page.last = "菜单: " + id;
        }
        // start the rename once the menu has closed and handed the focus back, or the editor would lose it at once
        onClosed: if (renameAfter >= 0) Qt.callLater(() => { list.renameIndex = renameAfter; renameAfter = -1; })
    }
    Menu {
        id: treeMenu
        MenuItem { text: "在新标签页打开"; iconName: "folder-open"; shortcut: "Ctrl+Enter" }
        MenuItem { text: "复制路径"; iconName: "copy"; shortcut: "Ctrl+Shift+C" }
        MenuItem { text: "重命名"; iconName: "pencil"; shortcut: "F2" }
        MenuSeparator {}
        MenuItem { text: "删除…"; iconName: "trash-2"; shortcut: "Delete"; danger: true }
    }
}
