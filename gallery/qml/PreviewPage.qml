// 预览: PreviewOverlay (Quick Look) over a ThumbnailGrid: Space (the grid's spaceSelects: false hands it to the
// page), Enter / double-click or 预览 opens the current file,
// ← → walk the files, Esc or Space closes; the body is whatever the host puts in (an image, text).
import QtQuick
import QtQuick.Controls.Basic as B
import QtQuick.Layouts
import HxUi

Page {
    id: page
    readonly property string assets: "qrc:/qt/qml/Gallery/assets/"
    readonly property var files: {
        const names = ["黄昏.jpg", "晴空.jpg", "夜色.jpg", "晚霞.jpg", "薄荷.jpg", "远山.jpg"];
        const out = names.map((n, i) => ({ source: assets + "photo-" + (i + 1) + ".jpg", title: n, size: (1.4 + i * 0.8).toFixed(1) + " MB", text: "" }));
        out.push({ source: "", title: "旅行记录.md", size: "6.1 KB",
                   text: "# 东京 · 2026 年 11 月\n\n- 11/3 浅草寺, 隅田川夜景\n- 11/4 上野公园, 银杏正黄\n- 11/5 镰仓 江之电, 海边日落\n\n照片在 ~/照片/东京, 原图另存 /mnt/备份/2026." });
        return out;
    }
    property int idx: 0
    readonly property var cur: files[idx]

    function openPreview() { idx = 2; peek.open(); }
    function closeAll() { peek.close(); }

    Keys.onSpacePressed: peek.toggle() // the grid leaves a plain Space to us

    title: "预览"
    subtitle: "PreviewOverlay: 空格预览浮层. 盖在窗口上的居中面板, 标题栏有文件名, 打开和关闭; 内容区是插槽, 放 Image, 文本或 ZoomPanView."

    Section {
        name: "PreviewOverlay"
        note: "网格 spaceSelects: false 时空格交给宿主打开预览; ← → 发 previousRequested / nextRequested (宿主换内容, 面板不动), Esc 或 Space 关闭, 点背景关闭; 打开 / 关闭用 Theme.dur* 淡入缩放, 减少动效时直接到终态"
        actions: [
            Button { size: "sm"; kind: "primary"; iconName: "eye"; text: "预览"; onClicked: peek.open() }
        ]
        ThumbnailGrid {
            id: grid
            Layout.fillWidth: true
            Layout.preferredHeight: 300
            cellSize: 150
            spaceSelects: false
            model: page.files
            currentIndex: page.idx
            onCurrentIndexChanged: if (currentIndex >= 0) page.idx = currentIndex
            onActivated: i => { page.idx = i; peek.open(); }
        }
    }

    PreviewOverlay {
        id: peek
        title: page.cur.title
        subtitle: page.cur.size + "  ·  " + (page.idx + 1) + " / " + page.files.length
        iconName: page.cur.text ? "file-text" : "image"
        hasPrevious: page.idx > 0
        hasNext: page.idx < page.files.length - 1
        contentPadding: !!page.cur.text
        onPreviousRequested: page.idx--
        onNextRequested: page.idx++
        onOpenRequested: { win.toast("用默认程序打开 " + page.cur.title, "info"); close(); }

        Rectangle {
            anchors.fill: parent
            visible: !page.cur.text
            color: Theme.muted
            bottomLeftRadius: Theme.radiusXl
            bottomRightRadius: Theme.radiusXl
            Image {
                anchors.fill: parent
                anchors.margins: Theme.space4
                source: page.cur.source
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
            }
        }
        B.ScrollView {
            anchors.fill: parent
            visible: !!page.cur.text
            Text {
                width: peek.availableWidth - 2 * Theme.space4
                text: page.cur.text
                textFormat: Text.MarkdownText
                wrapMode: Text.Wrap
                color: Theme.popoverForeground
                font.pixelSize: Theme.fontBody
                lineHeight: 1.3
            }
        }
    }
}
