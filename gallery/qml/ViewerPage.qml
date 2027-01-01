// 看图: ZoomPanView and ThumbnailGrid (an image viewer's two halves).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    maxContentWidth: 1120 // a canvas page: wider than the text column
    readonly property string assets: "qrc:/qt/qml/Gallery/assets/"
    readonly property var photos: {
        const titles = ["黄昏.jpg", "晴空.jpg", "夜色.jpg", "晚霞.jpg", "薄荷.jpg", "远山.jpg"];
        const badges = ["", "4K", "", "GIF", "", "12P"];
        const out = [];
        for (let i = 0; i < 18; ++i)
            out.push({ source: assets + "photo-" + (i % 6 + 1) + ".jpg", title: titles[i % 6].replace(".", "-" + (i + 1) + "."),
                       badge: badges[i % 6], subtitle: (1.2 + i * 0.7).toFixed(1) + " MB" });
        out.splice(7, 0, { source: assets + "missing.jpg", title: "损坏的文件.jpg", badge: "" });
        return out;
    }

    function openRename() { grid.forceActiveFocus(); grid.select(2, 0); grid.renameIndex = 2; }
    function closeAll() { gridMenu.close(); grid.renameIndex = -1; checkGrid.checkMode = false; }
    function showCheck() { checkGrid.checkMode = true; checkGrid.setSelection([0, 2, 3]); scrollTo(checkSection); }

    title: "看图"
    subtitle: "缩放平移容器与缩略图网格: 滚轮在光标处缩放, 拖动平移, 双击在适应和 100% 之间切换; 网格按需解码小图."

    Demo {
        name: "ZoomPanView"
        note: "滚轮 / Ctrl+滚轮 / 捏合缩放, 拖动平移, 双击 适应 ⇄ 100% (doubleClickZooms: false 交给宿主), + - 0 1 与方向键; visibleRect 是屏幕上的内容区域; 换图直接贴合, animateContentChange 打开后换图也有缩放动画"
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 240
            radius: Theme.radiusMd
            color: Theme.muted
            border.color: Theme.border
            ZoomPanView {
                id: zoomer
                property bool small: false
                anchors.fill: parent
                anchors.margins: 1
                Image { anchors.fill: parent; source: page.assets + (zoomer.small ? "photo-1.jpg" : "photo-large.jpg"); smooth: true; mipmap: true }
            }
            Rectangle {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: Theme.space3
                width: info.implicitWidth + 16
                height: 26
                radius: Theme.radiusSm
                color: Theme.popover
                border.color: Theme.borderStrong
                Text {
                    id: info
                    anchors.centerIn: parent
                    readonly property rect r: zoomer.visibleRect
                    text: Math.round(zoomer.zoom * 100) + "%  ·  " + (zoomer.atRest ? zoomer.fitMode : "自由")
                          + "  ·  可见 " + Math.round(r.x) + "," + Math.round(r.y) + "  " + Math.round(r.width) + "×" + Math.round(r.height)
                    color: Theme.popoverForeground
                    font.pixelSize: Theme.fontCaption
                    font.family: Theme.fontMono
                }
            }
        }
        RowLayout {
            spacing: Theme.space2
            SegmentedControl {
                size: "sm"
                model: ["fit", "fill", "actual"]
                currentIndex: ["fit", "fill", "actual"].indexOf(zoomer.fitMode)
                onActivated: i => zoomer.fitMode = ["fit", "fill", "actual"][i]
            }
            IconButton { iconName: "zoom-out"; tip: "缩小 (-)"; onClicked: zoomer.zoomOut() }
            IconButton { iconName: "zoom-in"; tip: "放大 (+)"; onClicked: zoomer.zoomIn() }
            Button { size: "sm"; kind: "ghost"; text: "100%"; onClicked: zoomer.actualSize() }
            Button { size: "sm"; kind: "ghost"; text: "适应"; onClicked: zoomer.fit() }
            Button { size: "sm"; kind: "ghost"; text: "换图"; onClicked: zoomer.small = !zoomer.small }
            ToggleSwitch { checked: zoomer.animateContentChange; onToggled: zoomer.animateContentChange = checked }
            Text { text: "换图动画"; color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption }
        }
    }

    Demo {
        name: "ThumbnailGrid"
        note: "虚拟化网格, 异步加载 + 占位 + 淡入, 可选第二行说明 (showSubtitles); 方向键 / Home / End / PageUp / PageDown, Ctrl / Shift 多选, Enter 打开; 右键菜单, F2 改名 (编辑框在缩略图下), 输入名字跳转"
        ThumbnailGrid {
            id: grid
            Layout.fillWidth: true
            Layout.preferredHeight: 300
            cellSize: 150
            showSubtitles: true
            model: page.photos
            typeAheadRole: "title"
            renamable: true
            onActivated: i => win.toast("打开 " + page.photos[i].title, "info")
            onRenameCommitted: (i, text) => win.toast(page.photos[i].title + " → " + text, "info")
            onContextRequested: (i, x, y) => {
                gridMenu.row = i;
                gridMenu.model = i < 0 ? [{ id: "all", text: "全选", icon: "check-check", shortcut: "Ctrl+A" }]
                                       : [{ id: "open", text: "打开", icon: "image", shortcut: "Enter" },
                                          { id: "rename", text: "重命名", icon: "pencil", shortcut: "F2" }];
                gridMenu.popup(grid, x, y);
            }
            Component.onCompleted: { select(1, 0); select(4, Qt.ControlModifier); select(5, Qt.ControlModifier); }
        }
        Text {
            text: "已选 " + grid.selectionCount + " 项: " + grid.selection.join(", ")
            color: Theme.mutedForeground
            font.pixelSize: Theme.fontSmall
        }
    }

    Demo {
        id: checkSection
        name: "ThumbnailGrid: 选择模式与行按钮"
        note: "cellActionIcon: 悬停格子时右上角一个圆按钮 (cellActionTriggered), 角标让到它左边; checkMode: 每格一个空圈, 单击勾选, Shift 连选, 双击不打开"
        RowLayout {
            spacing: Theme.space2
            Button {
                size: "sm"
                kind: checkGrid.checkMode ? "primary" : "secondary"
                iconName: "check"
                text: checkGrid.checkMode ? "完成" : "选择"
                onClicked: checkGrid.checkMode = !checkGrid.checkMode
            }
            Text {
                text: checkGrid.checkMode ? "已选 " + checkGrid.selectionCount + " 项" : "悬停一格, 点右上角 × 移除"
                color: Theme.mutedForeground
                font.pixelSize: Theme.fontSmall
            }
        }
        ThumbnailGrid {
            id: checkGrid
            Layout.fillWidth: true
            Layout.preferredHeight: 170
            cellSize: 150
            aspect: 0.5625
            model: page.photos.slice(0, 6)
            cellActionIcon: "x"
            cellActionTip: "移除"
            onCellActionTriggered: i => win.toast("移除 " + page.photos[i].title, "info")
            onActivated: i => win.toast("打开 " + page.photos[i].title, "info")
        }
    }

    Menu {
        id: gridMenu
        property int row: -1
        property bool renameAfter: false
        onTriggered: id => {
            if (id === "open") grid.activated(row);
            else if (id === "all") grid.selectAll();
            else if (id === "rename") renameAfter = true;
        }
        onClosed: if (renameAfter) Qt.callLater(() => { grid.renameIndex = row; renameAfter = false; })
    }
}
