// 文件: TreeList over a small folder tree (demoTree from main.cpp) next to a DetailList of its files, the
// parts of a file picker or manager; PathBar is on 按钮与输入.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property string sortKey: "name"
    property bool ascending: true

    title: "文件"
    subtitle: "TreeList 懒展开的树 (←→ 收起展开, ↑↓ 移动); DetailList 带图标和可排序列, 多选与拖出同 ThumbnailGrid"

    ListModel {
        id: files
        ListElement { name: "2026"; iconName: "folder"; sizeText: ""; modifiedText: "2026-12-20 18:02"; dim: false; size: 0 }
        ListElement { name: "东京"; iconName: "folder"; sizeText: ""; modifiedText: "2026-11-03 09:41"; dim: false; size: 0 }
        ListElement { name: ".thumbnails"; iconName: "folder"; sizeText: ""; modifiedText: "2026-10-01 12:00"; dim: true; size: 0 }
        ListElement { name: "IMG_0412.jpg"; iconName: "image"; sizeText: "3.2 MB"; modifiedText: "2026-12-24 21:15"; dim: false; size: 3355443 }
        ListElement { name: "IMG_0413.jpg"; iconName: "image"; sizeText: "2.9 MB"; modifiedText: "2026-12-24 21:16"; dim: false; size: 3040870 }
        ListElement { name: "夜景 合成.png"; iconName: "image"; sizeText: "18.4 MB"; modifiedText: "2026-12-25 00:03"; dim: false; size: 19293798 }
        ListElement { name: "旅行记录.md"; iconName: "file-text"; sizeText: "6.1 KB"; modifiedText: "2026-12-26 10:20"; dim: false; size: 6246 }
        ListElement { name: "片段.mkv"; iconName: "film"; sizeText: "412 MB"; modifiedText: "2026-12-22 19:48"; dim: false; size: 432013312 }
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
            }
        }
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            title: "图片"
            fillContent: true
            subtitle: files.count + " 项 · 选中 " + list.selectionCount
            DetailList {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: files
                titleRole: "name"
                titleSortKey: "name"
                sortKey: page.sortKey
                ascending: page.ascending
                columns: [{ role: "sizeText", title: "大小", width: 90, align: "right", sortKey: "size" },
                          { role: "modifiedText", title: "修改时间", width: 150, sortKey: "modified" }]
                onSortRequested: (key, asc) => { page.sortKey = key; page.ascending = asc; }
                Component.onCompleted: { select(3, 0); select(5, Qt.ControlModifier); }
            }
        }
    }
}
