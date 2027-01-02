// 下载: TransferRow in a task list, SegmentMap (a download's segments, a torrent's pieces), SpeedGraph,
// SegmentTable linked with its SegmentMap (hover either side), SegmentLegend.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    property int current: 0
    readonly property real isoSize: 5.8 * Demo.GB
    readonly property var isoSegments: Demo.segments(isoSize,
        ["done", "done", "active", "active", "slow", "active", "failed", "pending"],
        [1, 1, 0.82, 0.64, 0.31, 0.55, 0.12, 0]).map((sg, i) => Object.assign(sg,
        { speed: [0, 0, 3.1, 2.8, 0.4, 2.6, 0, 0][i] * Demo.MB }))
    readonly property var torrentPieces: Demo.pieces(7, 1400, 0.55)
    readonly property var down: Demo.speedSeries(11, 61, 12.6 * Demo.MB, 3 * Demo.MB, 38)
    readonly property var up: Demo.speedSeries(23, 61, 420 * 1024, 160 * 1024, -1)

    function pin() { graph.hoverIndex = 44; page.current = 1; segMap.highlight = 3; segTable.highlight = 3; }
    function closeAll() {
        graph.hoverIndex = -1;
        page.current = 0;
        segMap.highlight = Qt.binding(() => segTable.hoverRow);
        segTable.highlight = Qt.binding(() => segMap.hoverIndex);
    }

    title: "下载"
    subtitle: "下载管理器的部件: 任务行, 分片 / 分块图, 速度曲线. 宿主拥有任务, 组件只显示并通过信号请求 暂停 / 继续 / 打开."

    ListModel {
        id: tasks
        ListElement { name: "ubuntu-24.04.1-desktop-amd64.iso"; total: 6227702579; done: 3906250000; speed: 13002342; up: 0; status: "downloading"; err: ""; seg: true }
        ListElement { name: "[Nekomoe kissaten] Sousou no Frieren - 12 [1080p][HEVC].mkv"; total: 1503238553; done: 932067900; speed: 4404019; up: 389120; status: "downloading"; err: ""; seg: false }
        ListElement { name: "qt-everywhere-src-6.8.2.tar.xz"; total: 1124073472; done: 412316860; speed: 0; up: 0; status: "paused"; err: ""; seg: false }
        ListElement { name: "HXLoLi_Studio-0.9.0-x86_64.AppImage"; total: 98566144; done: 98566144; speed: 0; up: 0; status: "done"; err: ""; seg: false }
        ListElement { name: "dataset-2026-12-full.zip"; total: 3758096384; done: 118489088; speed: 0; up: 0; status: "failed"; err: "服务器返回 403 Forbidden, 链接可能已过期"; seg: false }
        ListElement { name: "archlinux-2026.12.01-x86_64.iso"; total: 0; done: 0; speed: 0; up: 0; status: "queued"; err: ""; seg: false }
        ListElement { name: "get?id=42"; total: 0; done: 0; speed: 0; up: 0; status: "connecting"; err: ""; seg: false }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            Layout.preferredWidth: 3
            Layout.alignment: Qt.AlignTop
            name: "TransferRow"
            note: "悬停, 聚焦或选中时出现 复制链接 (extraActions), 暂停 / 继续, 打开文件夹, 更多; Space 暂停 / 继续, Enter 打开, 右键更多. 大小未知时不放假动画 (indeterminateBar: false), 状态词由宿主给 (statusText)"
            actions: [ Badge { text: "2 个下载中"; tone: "brand"; dot: true } ]
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Repeater {
                    model: tasks
                    delegate: TransferRow {
                        id: trow
                        required property var model
                        required property int index
                        Layout.fillWidth: true
                        name: model.name
                        totalBytes: model.total
                        doneBytes: model.done
                        speed: model.speed
                        upSpeed: model.up
                        status: model.status
                        error: model.err
                        segments: model.seg ? page.isoSegments : undefined
                        selected: page.current === index
                        statusText: model.status === "connecting" ? "解析链接" : ""
                        sizeText: model.status === "connecting" ? "等待服务器返回文件名与大小" : ""
                        indeterminateBar: false
                        extraActions: [
                            IconButton {
                                size: 28
                                focusPolicy: Qt.NoFocus
                                iconName: "link"
                                tip: "复制链接"
                                onClicked: win.toast("已复制链接: " + trow.model.name, "success")
                            }
                        ]
                        onClicked: page.current = index
                        onPauseRequested: tasks.setProperty(index, "status", "paused")
                        onResumeRequested: tasks.setProperty(index, "status", "downloading")
                        onOpenFolderRequested: win.toast("打开所在文件夹: " + model.name, "info")
                        onMoreRequested: (x, y) => menu.popup(trow, x, y)
                    }
                }
            }
        }
        ColumnLayout {
            Layout.preferredWidth: 2
            Layout.alignment: Qt.AlignTop
            spacing: Theme.space4
            Demo {
                name: "SegmentMap"
                note: "8 个连接的分片 (segments), 悬停框出所在分片 (highlight / hoverIndex); 1400 块的种子 (levels, 0..255), 多于格子时取平均"
                SegmentMap {
                    id: isoMap
                    Layout.fillWidth: true
                    highlight: hoverIndex
                    segments: page.isoSegments
                    total: page.isoSize
                    thickness: 10
                    legend: true
                }
                SegmentMap {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.space2
                    levels: page.torrentPieces
                    rows: 6
                    cellSize: 9
                }
            }
            Demo {
                name: "SpeedGraph"
                note: "最近 60 秒; 纵轴按 1024 取整, 悬停或 ← / → 看某一秒"
                SpeedGraph {
                    id: graph
                    Layout.fillWidth: true
                    down: page.down
                    up: page.up
                    chartHeight: 120
                }
            }
        }
    }

    Section {
        Layout.fillWidth: true
        name: "SegmentTable · SegmentLegend"
        note: "每个连接一行; 悬停行框出图上的分片, 悬停图点亮对应行 (highlight / hoverRow / hoverIndex). 图例只在有分片较慢或失败时列出这两项"
        SegmentMap {
            id: segMap
            Layout.fillWidth: true
            segments: page.isoSegments
            total: page.isoSize
            thickness: 10
            cellSize: 2
            highlight: segTable.hoverRow
        }
        SegmentLegend {
            Layout.fillWidth: true
            segments: page.isoSegments
        }
        SegmentTable {
            id: segTable
            Layout.fillWidth: true
            Layout.topMargin: Theme.space2
            segments: page.isoSegments
            highlight: segMap.hoverIndex
        }
    }

    Menu {
        id: menu
        MenuItem { text: "复制链接"; iconName: "link" }
        MenuItem { text: "重新下载"; iconName: "refresh-cw" }
        MenuSeparator {}
        MenuItem { text: "删除任务"; iconName: "trash" }
    }
}
