// 编辑与详情: TabBar, CodeEditor, KeyValueRow, Collapsible.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    title: "编辑与详情"
    subtitle: "等宽编辑器带行号与错误行高亮; 键值行可复制; 折叠区块保留内容状态."

    Section {
        name: "TabBar · CodeEditor"
        note: "标签切换文件, 圆点标出未保存; config.yaml 第 10 行缩进错误被标出"
        TabBar {
            Layout.fillWidth: true
            model: [{ text: "config.yaml", icon: "file-text", dot: true }, "Merge", "Rules", { text: "Script", icon: "code" }, { text: "日志", count: 12 }]
        }
        CodeEditor {
            Layout.fillWidth: true
            implicitHeight: 300
            text: Demo.yaml
            errorLine: 10
            errorText: "缩进必须是 2 个空格的倍数"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space4
        Section {
            name: "KeyValueRow"
            note: "详情面板; 复制后图标变勾 1.5 秒"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            spacing: 0
            KeyValueRow { key: "混合端口"; value: "127.0.0.1:7890"; mono: true; copyable: true }
            KeyValueRow { key: "控制接口"; value: "http://127.0.0.1:9090/ui"; mono: true; copyable: true }
            KeyValueRow { key: "内核"; value: "mihomo v1.19.2 (alpha)" }
            KeyValueRow { key: "TUN"; value: "已开启 · gvisor"; valueColor: Theme.success }
            KeyValueRow { key: "配置目录"; value: "~/.config/hx-pxy/profiles/HX Cloud.yaml"; mono: true; copyable: true }
        }
        Section {
            name: "Collapsible"
            note: "标题行切换展开, 高度过渡"
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            spacing: 2
            Collapsible {
                title: "DNS"
                subtitle: "fake-ip · 2 个上游"
                iconName: "globe"
                expanded: true
                KeyValueRow { key: "上游 1"; value: "https://doh.pub/dns-query"; mono: true }
                KeyValueRow { key: "上游 2"; value: "https://dns.alidns.com/dns-query"; mono: true }
            }
            Collapsible {
                title: "TUN"
                subtitle: "接管全部流量"
                iconName: "network"
                trailing: [ Badge { text: "已开启"; tone: "success"; dot: true } ]
                Text { text: "stack: gvisor"; color: Theme.mutedForeground }
            }
            Collapsible {
                title: "香港 IPLC"
                subtitle: "手动选择 · 12 个节点 (leading 放头像)"
                leading: [ Avatar { name: "香港 IPLC"; size: 28; round: false } ]
                trailing: [ Badge { text: "48 ms"; tone: "success" } ]
                Text { text: "节点网格放在这里"; color: Theme.mutedForeground }
            }
            Collapsible {
                title: "高级"
                subtitle: "日志级别, 外部控制"
                iconName: "sliders-horizontal"
                Text { text: "log-level: info"; color: Theme.mutedForeground }
            }
        }
    }
}
