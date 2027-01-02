// 数据可视化: every chart component in a card with realistic data (system metrics, download speeds, player stats),
// plus the HxStats numbers for one sample; ChartFxDemo shows the effect layer every chart carries (ChartEffects). The CPU / GPU line updates once a second while the page is shown.
// Everything below the effect demo is built in Staged blocks after the switch has settled.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    maxContentWidth: 1120
    property bool live: false
    property int tick: 0
    property var cpu: Demo.series(3, 60, 34, 22, 4, 96)
    property var gpu: Demo.series(8, 60, 52, 18, 10, 99)
    property var mem: Demo.series(13, 60, 61, 4, 40, 90)

    // latency samples: a skewed distribution (most fast, a long tail)
    function skewed(seed, n, base, spread) {
        const r = Demo.rng(seed), out = [];
        for (let i = 0; i < n; ++i) out.push(Math.round((base + spread * Math.pow(-Math.log(1 - r() * 0.999), 1.4)) * 10) / 10);
        return out;
    }
    readonly property var pings: skewed(21, 400, 38, 14)
    readonly property var players: {
        const r = Demo.rng(5), names = ["Faker", "Chovy", "ShowMaker", "Knight", "Bdd", "Zeka", "Scout", "Rookie", "Caps", "Doinb",
                                        "Creme", "Yagao", "Xiaohu", "Uzi", "Ruler", "Viper", "Gumayusi", "Deft", "JackeyLove", "Elk"];
        return names.map(n => { const dmg = 480 + r() * 420; return { label: n, x: Math.round(dmg), y: Math.round((38 + dmg / 30 + (r() - 0.5) * 14) * 10) / 10 }; });
    }
    readonly property var commits: {
        const r = Demo.rng(9), out = [];
        for (let i = 0; i < 26 * 7; ++i) { const w = (i % 7) >= 5 ? 0.35 : 1; out.push(r() < 0.18 ? 0 : Math.round(r() * r() * 14 * w)); }
        return out;
    }
    readonly property var activity: {
        const r = Demo.rng(17);
        return [0, 1, 2, 3, 4, 5, 6].map(d => Array.from({ length: 24 }, (_, h) =>
            Math.round(Math.max(0, Math.sin((h - 6) / 24 * Math.PI * 2 - 0.6) + 0.6 + (d >= 5 ? 0.4 : 0)) * 40 * r())));
    }

    title: "数据可视化"
    subtitle: "折线、柱状、环形、分布与统计。悬停或用方向键查看数值。"

    Timer {
        running: page.live
        interval: 1000
        repeat: true
        onTriggered: {
            page.tick++;
            const r = Demo.rng(page.tick * 31 + 7);
            const walk = (a, s, lo, hi) => a.slice(1).concat([Math.max(lo, Math.min(hi, a[a.length - 1] + (r() - 0.5) * s))]);
            page.cpu = walk(page.cpu, 16, 4, 96);
            page.gpu = walk(page.gpu, 12, 10, 99);
            page.mem = walk(page.mem, 2, 40, 90);
        }
    }
    // the cards below the effect demo are built in stages after the switch (Staged); shots build them at once,
    // so the pins reach them through each Staged's item
    function pinHover() { lineChart.hoverIndex = 44; barRow.item.chart.hoverIndex = 3; donutRow.item.chart.hoverIndex = 1; fxDemo.pin(); }
    function closeAll() {
        lineChart.hoverIndex = -1;
        for (const s of [barRow, donutRow]) if (s.item) s.item.chart.hoverIndex = -1;
        fxDemo.unpin();
    }

    component ChartCard: Card {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
    }

    ChartCard {
        title: "系统负载 · 实时"
        subtitle: "LineChart · 每秒一次 · 60 秒"
        actions: [ RowLayout {
            spacing: Theme.space2
            Badge { text: "平均 " + HxChartScale.format(HxStats.mean(page.cpu), "%") }
            Badge { text: "P95 " + HxChartScale.format(HxStats.quantile(page.cpu, 0.95), "%") }
        } ]
        LineChart {
            id: lineChart
            Layout.fillWidth: true
            series: [{ name: "CPU", values: page.cpu }, { name: "GPU", values: page.gpu }, { name: "内存", values: page.mem }]
            unit: "%"; yMin: 0; yMax: 100; capacity: 60; chartHeight: 180
        }
    }
    ChartFxDemo { id: fxDemo }
    Staged {
        stage: 2
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space4
            ChartCard {
                title: "下载速度"
                subtitle: "LineChart · 面积 · 移动平均"
                LineChart {
                    Layout.fillWidth: true
                    readonly property var speed: Demo.series(41, 48, 6.2e6, 5e6, 2e5, 1.4e7)
                    series: [{ name: "速度", values: speed }, { name: "8 点均线", values: HxStats.movingAverage(speed, 8), color: Theme.textSecondary }]
                    unit: "bytes/s"; area: true; legend: true
                }
            }
            ChartCard {
                title: "活动连接"
                subtitle: "LineChart · 阶梯"
                LineChart {
                    Layout.fillWidth: true
                    series: [{ name: "连接", values: Demo.series(77, 30, 42, 30, 8, 90).map(Math.round) }]
                    curve: "step"; labels: Array.from({ length: 30 }, (_, i) => (i - 29) + "m")
                }
            }
        }
    }
    Staged {
        id: barRow
        stage: 3
        RowLayout {
            property alias chart: barChart
            Layout.fillWidth: true
            spacing: Theme.space4
            ChartCard {
                title: "本周流量"
                subtitle: "BarChart · 分组"
                BarChart {
                    id: barChart
                    Layout.fillWidth: true
                    categories: ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
                    series: [{ name: "下载", values: [12.4, 8.1, 15.3, 9.8, 18.2, 31.5, 27.0].map(v => v * 1073741824) },
                             { name: "上传", values: [2.1, 1.4, 3.3, 2.2, 2.8, 5.1, 4.6].map(v => v * 1073741824) }]
                    unit: "bytes"
                }
            }
            ChartCard {
                title: "磁盘占用"
                subtitle: "BarChart · 横向堆叠"
                BarChart {
                    Layout.fillWidth: true
                    horizontal: true; stacked: true; unit: "bytes"
                    categories: ["系统 SSD", "游戏 SSD", "仓库 HDD"]
                    series: [{ name: "游戏", values: [40, 812, 120].map(v => v * 1073741824) },
                             { name: "视频", values: [12, 0, 1830].map(v => v * 1073741824) },
                             { name: "系统", values: [96, 4, 0].map(v => v * 1073741824) }]
                }
            }
        }
    }
    Staged {
        id: donutRow
        stage: 4
        RowLayout {
            property alias chart: donut
            Layout.fillWidth: true
            spacing: Theme.space4
            ChartCard {
                title: "存储构成"
                subtitle: "DonutChart · 悬停外移"
                DonutChart {
                    id: donut
                    Layout.fillWidth: true
                    unit: "bytes"; centerCaption: "已用"
                    slices: [{ name: "游戏", value: 612e9 }, { name: "视频", value: 384e9 }, { name: "照片", value: 128e9 },
                             { name: "文档", value: 41e9 }, { name: "其他", value: 96e9 }]
                }
            }
            ChartCard {
                title: "流量去向"
                subtitle: "DonutChart · 饼图 (hole 0)"
                DonutChart {
                    Layout.fillWidth: true
                    hole: 0; size: 140; unit: "bytes"
                    slices: [{ name: "直连", value: 41.2e9 }, { name: "代理", value: 26.8e9 }, { name: "拦截", value: 3.1e9, color: Theme.danger }]
                }
            }
        }
    }
    Staged {
        stage: 5
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space4
            ChartCard {
                title: "延迟分布 · 400 次"
                subtitle: "Histogram · Freedman–Diaconis 分箱"
                Histogram { Layout.fillWidth: true; values: page.pings; unit: "ms" }
            }
            ChartCard {
                title: "统计 (HxStats)"
                subtitle: "同一组延迟样本"
                Repeater {
                    model: [["平均", HxStats.mean(page.pings)], ["中位数", HxStats.median(page.pings)], ["P95", HxStats.quantile(page.pings, 0.95)],
                            ["标准差", HxStats.stddev(page.pings)], ["最小 / 最大", NaN], ["分箱数", HxStats.binCount(page.pings)]]
                    delegate: KeyValueRow {
                        required property var modelData
                        Layout.fillWidth: true
                        key: modelData[0]
                        value: modelData[0] === "分箱数" ? String(modelData[1])
                             : modelData[0] === "最小 / 最大" ? HxChartScale.format(HxStats.min(page.pings), "ms") + " / " + HxChartScale.format(HxStats.max(page.pings), "ms")
                             : HxChartScale.format(modelData[1], "ms")
                    }
                }
            }
        }
    }
    Staged {
        stage: 6
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space4
            ChartCard {
                title: "选手数据"
                subtitle: "ScatterChart · 线性回归"
                ScatterChart {
                    Layout.fillWidth: true
                    series: [{ name: "中单", points: page.players }]
                    regression: true; xName: "分均伤害"; yName: "胜率"; yUnit: "%"
                }
            }
            ChartCard {
                title: "能力对比"
                subtitle: "RadarChart"
                RadarChart {
                    Layout.fillWidth: true
                    size: 200; maxValue: 100
                    axes: ["输出", "生存", "发育", "视野", "团战", "推进"]
                    series: [{ name: "Faker", values: [92, 78, 85, 70, 90, 74] }, { name: "联赛平均", values: [70, 66, 68, 62, 71, 65], color: Theme.textSecondary }]
                }
            }
        }
    }
    Staged {
        stage: 7
        ChartCard {
            title: "提交记录 · 26 周"
            subtitle: "Heatmap · 日历"
            Heatmap { Layout.fillWidth: true; mode: "calendar"; days: page.commits; endDate: new Date(2027, 0, 1) }
        }
    }
    Staged {
        stage: 8
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space4
            ChartCard {
                title: "一周活跃时段"
                subtitle: "Heatmap · 矩阵"
                Heatmap {
                    Layout.fillWidth: true
                    rows: ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
                    columns: Array.from({ length: 24 }, (_, h) => h % 6 === 0 ? h + "时" : "")
                    values: page.activity; chartHeight: 150
                }
            }
            ChartCard {
                title: "节点延迟"
                subtitle: "BoxPlot · 四分位与离群值"
                BoxPlot {
                    Layout.fillWidth: true
                    unit: "ms"
                    groups: [{ name: "香港", values: page.skewed(31, 80, 30, 5) }, { name: "东京", values: page.skewed(32, 80, 55, 7) },
                             { name: "新加坡", values: page.skewed(33, 80, 70, 6) }, { name: "洛杉矶", values: page.skewed(34, 80, 150, 9) }]
                }
            }
        }
    }
    Staged {
        stage: 9
        ChartCard {
            title: "资源"
            subtitle: "RadialGauge · 阈值着色"
            RowLayout {
                spacing: Theme.space8
                RadialGauge { value: page.cpu[page.cpu.length - 1]; unit: "%"; caption: "CPU"; size: 110
                              thresholds: [{ at: 70, color: Theme.warning }, { at: 90, color: Theme.danger }] }
                RadialGauge { value: page.mem[page.mem.length - 1]; unit: "%"; caption: "内存"; size: 110; sweep: 240
                              thresholds: [{ at: 80, color: Theme.warning }] }
                RadialGauge { value: 93; unit: "%"; caption: "系统盘"; size: 110; thresholds: [{ at: 90, color: Theme.danger }] }
                RadialGauge { value: NaN; caption: "GPU 温度"; size: 110 }
            }
        }
    }
}
