// 指标与时间线: HX-UI 2.33 metric.demo.tsx and timeline.demo.tsx. A host's row of four Metric cards (a rise is good
// or bad via invert, with and without sparklines; card / plain; three sizes) and a group chat turn as a Timeline
// (tones tint the nodes, the last entry live; time at the end or in a left column; dots or icons).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "指标与时间线"
    subtitle: "Metric · MetricGroup · Timeline: 指标卡的数值、走势线与涨跌, 时间线的节点、连线与进行中"

    property string variant: "card"
    property string size: "default"
    property bool spark: true
    property string density: "default"
    property string timePosition: "end"
    property bool icons: false

    // screenshot hooks
    function showAlt() {
        variant = "plain"; size = "sm"; timePosition = "start"; icons = true; density = "compact";
        Qt.callLater(() => contentY = Math.max(0, contentHeight - height));
    }
    function closeAll() { contentY = 0; variant = "card"; size = "default"; spark = true; density = "default"; timePosition = "end"; icons = false; }

    readonly property var metrics: [
        { iconName: "cpu", label: "CPU", value: "38", unit: "%", delta: "-6%", trend: "down", invert: true,
          spark: [52, 48, 61, 55, 44, 41, 38], hint: "近 1 小时" },
        { iconName: "git-branch", label: "打开的 PR", value: "12", delta: "+3", trend: "up",
          spark: [6, 7, 7, 9, 8, 10, 12], hint: "对比上周" },
        { iconName: "activity", label: "错误", value: "5", unit: "次", delta: "+2", trend: "up", invert: true,
          tone: "destructive", spark: [1, 0, 2, 1, 3, 3, 5], hint: "今天" },
        { iconName: "timer", label: "构建耗时", value: "2:41", delta: "持平", trend: "flat",
          spark: [160, 158, 170, 162, 161, 161, 161], hint: "最近 20 次中位数" }
    ]
    readonly property var steps: [
        { title: "需求评审 开始", who: "产品组 Agent", time: "09:12", text: "读取 3 份竞品文档, 整理差异表。", tone: "info", icon: "message-square" },
        { title: "生成排期草稿", who: "规划 Agent", time: "09:40", tone: "success", text: "下周 5 个任务, 已分给开发组。", icon: "check" },
        { title: "等待你批准预算", who: "财务 Agent", time: "10:05", tone: "warning", text: "需要你在面板里批准。", icon: "triangle-alert" },
        { title: "构建失败", who: "CI", time: "10:21", tone: "destructive", icon: "triangle-alert" },
        { title: "正在重跑测试", who: "开发组 Agent", time: "刚刚", live: true, icon: "git-branch" }
    ]

    Demo {
        name: "Metric · MetricGroup"
        note: "涨是坏事 (CPU, 错误) 用 invert; tone 染数值与走势线; MetricGroup 按 minColumnWidth 自动换列"
        SettingRow {
            title: "样式"
            SegmentedControl { size: "sm"; model: ["card", "plain"]; currentIndex: page.variant === "plain" ? 1 : 0
                               onActivated: i => page.variant = i === 1 ? "plain" : "card" }
        }
        SettingRow {
            title: "尺寸"
            divider: true
            SegmentedControl { size: "sm"; model: ["sm", "default", "lg"]; currentIndex: ["sm", "default", "lg"].indexOf(page.size)
                               onActivated: i => page.size = ["sm", "default", "lg"][i] }
        }
        SettingRow {
            title: "走势线"
            divider: true
            ToggleSwitch { checked: page.spark; onToggled: page.spark = checked }
        }
        MetricGroup {
            objectName: "galleryMetrics"
            Layout.topMargin: Theme.space3
            minColumnWidth: 180
            Repeater {
                model: page.metrics
                Metric {
                    required property var modelData
                    variant: page.variant
                    size: page.size
                    iconName: modelData.iconName
                    label: modelData.label
                    value: modelData.value
                    unit: modelData.unit || ""
                    delta: modelData.delta
                    trend: modelData.trend
                    invert: !!modelData.invert
                    tone: modelData.tone || "default"
                    spark: page.spark ? modelData.spark : []
                    hint: modelData.hint
                }
            }
        }
    }

    Demo {
        name: "Timeline"
        note: "群里一个回合的进展: 时间, 谁, 语气只染节点, 最后一项进行中"
        SettingRow {
            title: "时间位置"
            SegmentedControl { size: "sm"; model: ["行尾", "左列"]; currentIndex: page.timePosition === "start" ? 1 : 0
                               onActivated: i => page.timePosition = i === 1 ? "start" : "end" }
        }
        SettingRow {
            title: "密度"
            divider: true
            SegmentedControl { size: "sm"; model: ["default", "compact"]; currentIndex: page.density === "compact" ? 1 : 0
                               onActivated: i => page.density = i === 1 ? "compact" : "default" }
        }
        SettingRow {
            title: "图标节点"
            divider: true
            ToggleSwitch { checked: page.icons; onToggled: page.icons = checked }
        }
        Timeline {
            objectName: "galleryTimeline"
            Layout.topMargin: Theme.space3
            Layout.maximumWidth: 512
            density: page.density
            timePosition: page.timePosition
            items: page.steps.map(s => Object.assign({}, s, { iconName: page.icons ? s.icon : "" }))
            Accessible.name: "回合进展"
        }
    }
}
