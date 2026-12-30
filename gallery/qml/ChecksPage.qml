// 检查与链路: ChainFlow (a path of hops with statuses) and CheckCard (one check's verdict), as a leak check uses them.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property int picked: 2
    property bool running: false

    title: "检查与链路"
    subtitle: "一条请求经过的每一跳与每项检查的结论; 红色是出问题的那一跳."

    Section {
        name: "ChainFlow"
        note: "从左到右的跳, 每跳一个状态; danger 跳带红框与顶部标记, 进它的连线变红虚线; flowing 时连线上有流动的点"
        actions: [ Button { size: "sm"; kind: "ghost"; iconName: page.running ? "pause" : "play"; text: page.running ? "停止" : "流动"; onClicked: page.running = !page.running } ]
        ChainFlow {
            Layout.fillWidth: true
            flowing: page.running
            interactive: true
            currentIndex: page.picked
            onClicked: i => page.picked = i
            model: [
                { name: "程序", label: "chrome", tone: "success", iconName: "monitor" },
                { name: "入口", label: "hx-pxy TUN", tone: "success", iconName: "plug" },
                { name: "规则", label: "MATCH", tone: "danger", iconName: "list", note: "节点不支持 UDP, 落到直连" },
                { name: "代理组", label: "节点选择", tone: "success", iconName: "layers" },
                { name: "节点", label: "日本 01 · vless", tone: "warning", iconName: "server", note: "未开 UDP" },
                { name: "出口", label: "198.51.100.1 · CN", tone: "danger", iconName: "globe", note: "对方看到真实地址" }
            ]
        }
        ChainFlow {
            Layout.fillWidth: true
            model: [
                { name: "程序", label: "curl", tone: "success" },
                { name: "入口", label: "mixed 7890", tone: "success" },
                { name: "规则", label: "DOMAIN-SUFFIX claude.ai", tone: "success" },
                { name: "节点", label: "美国 03", tone: "success" },
                { name: "出口", label: "203.0.113.9 · US", tone: "success" }
            ]
        }
    }

    Section {
        name: "CheckCard"
        note: "一项检查: 图标, 标题, 状态, 几条事实 (可单独着色) 与一句说明; busy 时转圈"
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: Theme.space3
            rowSpacing: Theme.space3
            CheckCard {
                Layout.fillWidth: true; Layout.fillHeight: true
                iconName: "globe"; title: "出口 IP"; tone: "success"; statusText: "一致"
                facts: [{ label: "代理", value: "203.0.113.9 · JP" }, { label: "直连", value: "198.51.100.1 · CN" }]
                detail: "网站看到的是节点地址"
            }
            CheckCard {
                Layout.fillWidth: true; Layout.fillHeight: true
                iconName: "radar"; title: "WebRTC / STUN"; tone: "danger"; statusText: "泄露"; interactive: true
                facts: [{ label: "经代理", value: "198.51.100.1 · CN", tone: "danger" }]
                detail: "节点不支持 UDP, STUN 落到直连, 网页能拿到真实地址"
            }
            CheckCard {
                Layout.fillWidth: true; Layout.fillHeight: true
                iconName: "clock"; title: "时区 / 语言"; tone: "warning"; statusText: "不符"
                facts: [{ label: "系统", value: "Asia/Shanghai · zh_CN" }, { label: "出口", value: "JP", tone: "warning" }]
                detail: "时区与出口地区不同, 风控可能留意"
            }
            CheckCard {
                Layout.fillWidth: true; Layout.fillHeight: true
                iconName: "server"; title: "DNS 解析器"; busy: true; statusText: "检测中"
                facts: [{ label: "解析器", value: "…" }]
            }
        }
    }
}
