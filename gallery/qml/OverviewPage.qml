// 概览: a Studio-style dashboard built from Card, StatTile, Sparkline, AreaChart and list rows.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    property bool live: false
    property var cpu: Demo.series(3, 30, 26, 18, 4, 60)
    property var frame: Demo.series(11, 30, 9, 5, 2, 18)
    property var up: Demo.series(5, 60, 220, 260, 10, 900)
    property var down: Demo.series(9, 60, 1400, 1300, 80, 5200)
    property int tick: 0

    title: "性能"
    subtitle: "只在这一页打开时采样, 每秒一次, 保留近 30 秒. CPU 按占单核的百分比算."
    actions: [
        SegmentedControl { size: "sm"; model: ["30 秒", "5 分钟", "1 小时"] },
        Button { size: "sm"; iconName: "refresh-cw"; text: "刷新" }
    ]

    // live demo: one sample a second, only while the page is shown
    Timer {
        running: page.live
        interval: 1000
        repeat: true
        onTriggered: {
            page.tick++;
            const r = Demo.rng(page.tick * 31 + 7);
            page.cpu = page.cpu.slice(1).concat([Math.max(4, Math.min(60, page.cpu[page.cpu.length - 1] + (r() - 0.5) * 14))]);
            page.frame = page.frame.slice(1).concat([Math.max(2, Math.min(18, page.frame[page.frame.length - 1] + (r() - 0.5) * 4))]);
            page.up = page.up.slice(1).concat([Math.max(10, page.up[page.up.length - 1] + (r() - 0.5) * 200)]);
            page.down = page.down.slice(1).concat([Math.max(80, page.down[page.down.length - 1] + (r() - 0.5) * 900)]);
        }
    }
    // screenshots: pin a hover so the tooltip, crosshair and dots show
    function pinHover() { netChart.hoverIndex = 44; stackChart.hoverIndex = 52; }
    function closeAll() { netChart.hoverIndex = -1; stackChart.hoverIndex = -1; }
    function avg(a) { let s = 0; for (const v of a) s += v; return s / Math.max(1, a.length); }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Card {
            title: "CPU (本进程)"
            Layout.preferredWidth: 1
            RowLayout {
                spacing: Theme.space6
                StatTile { value: page.cpu[page.cpu.length - 1].toFixed(1) + "%"; caption: "当前"; tint: Theme.brand }
                StatTile { value: page.avg(page.cpu).toFixed(1) + "%"; caption: "30 秒平均" }
            }
            Sparkline { Layout.fillWidth: true; implicitHeight: 70; values: page.cpu; color: Theme.brand; capacity: 30; maxValue: 40 }
        }
        Card {
            title: "歌词渲染 (每帧)"
            Layout.preferredWidth: 1
            RowLayout {
                spacing: Theme.space6
                StatTile { value: page.frame[page.frame.length - 1].toFixed(2) + " ms"; caption: "libass + 混合"; tint: Theme.info }
                StatTile { value: (page.frame[page.frame.length - 1] / 2).toFixed(2) + " ms"; caption: "裁剪缩放" }
                StatTile { value: "24.0"; caption: "帧率" }
            }
            Sparkline { Layout.fillWidth: true; implicitHeight: 70; values: page.frame; color: Theme.info; capacity: 30; maxValue: 12 }
        }
    }

    Card {
        title: "网络 (每秒)"
        actions: [ Badge { text: "规则模式"; tone: "brand"; dot: true } ]
        RowLayout {
            spacing: Theme.space6
            StatTile { value: HxUtil.formatBytes(page.up[page.up.length - 1] * 1024); unit: "/s"; caption: "上传"; tint: Theme.chart1 }
            StatTile { value: HxUtil.formatBytes(page.down[page.down.length - 1] * 1024); unit: "/s"; caption: "下载"; tint: Theme.chart2 }
            StatTile { value: "2.41 GB"; caption: "今日流量"; trend: "+12%"; trendGood: false }
            StatTile { value: "38"; caption: "活动连接" }
        }
        AreaChart {
            id: netChart
            Layout.fillWidth: true
            chartHeight: 110
            yTickBase: 1024
            capacity: 60
            series: [{ name: "下载", values: page.down, color: Theme.chart2 }, { name: "上传", values: page.up, color: Theme.chart1 }]
            label: v => HxUtil.formatBytes(v * 1024) + "/s"
        }
        AreaChart {
            id: stackChart
            Layout.fillWidth: true
            chartHeight: 80
            yTickBase: 1024
            capacity: 60
            stacked: true
            series: [{ name: "直连", values: page.up, color: Theme.success }, { name: "代理", values: page.down, color: Theme.brand }]
            label: v => HxUtil.formatBytes(v * 1024) + "/s"
        }
        // gaps: NaN / null slots were not recorded, so the line and area break there
        AreaChart {
            Layout.fillWidth: true
            chartHeight: 80
            yTickBase: 1024
            capacity: 60
            series: [{ name: "有空缺", values: page.down.map((v, i) => i % 24 >= 10 && i % 24 < 15 || i % 24 === 18 ? NaN : v), color: Theme.chart3 }]
            label: v => HxUtil.formatBytes(v * 1024) + "/s"
        }
    }

    Card {
        title: "细节"
        GridLayout {
            columns: 4
            columnSpacing: 40
            rowSpacing: 12
            StatTile { value: "1049 MB"; caption: "内存 (RSS)" }
            StatTile { value: "32"; caption: "线程" }
            StatTile { value: "×1.00"; caption: "画布倍数" }
            StatTile { value: "1724 × 413"; caption: "歌词输出 (物理像素)" }
            StatTile { value: "0.0 ms"; caption: "时钟平均偏差" }
            StatTile { value: "播放器"; caption: "歌词来源" }
            StatTile { value: "playing"; caption: "桌面歌词" }
            StatTile { value: "HDMI-A-3"; caption: "所在屏幕" }
        }
    }

    Card {
        title: "本地缓存  ·  278.5 MB"
        spacing: Theme.space1
        Repeater {
            model: [
                { name: "曲库文件", hint: "从博客曲库下载的音频, ASS 与字体, 下次播放会重新下载", bytes: 248.9 * 1048576, files: 167 },
                { name: "歌词渲染目录", hint: "每首歌的字体目录与 fontconfig 缓存, 删掉后打开时重建", bytes: 253.2 * 1024, files: 27 },
                { name: "封面缩略图", hint: "本地歌曲的封面, 删掉后会重新从标签里读", bytes: 29.0 * 1048576, files: 211 }
            ]
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Theme.space3
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: modelData.name; color: Theme.foreground; font.pixelSize: Theme.fontBody }
                    Text { text: modelData.hint; color: Theme.textFaint; font.pixelSize: Theme.fontCaption; Layout.fillWidth: true; elide: Text.ElideRight }
                }
                Text {
                    text: HxUtil.formatBytes(modelData.bytes) + "  ·  " + modelData.files + " 个文件"
                    color: Theme.mutedForeground
                    font.pixelSize: Theme.fontSmall
                    font.features: { "tnum": 1 }
                }
                IconButton { iconName: "trash"; tip: "清理" + modelData.name }
            }
        }
    }
}
