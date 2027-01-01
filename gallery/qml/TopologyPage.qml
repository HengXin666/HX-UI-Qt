// 拓扑: TopologyGraph with a proxy client's live traffic (入口 → 规则 → 代理组 → 出口), a folded column and the
// empty state. Traffic moves once a second while the page is shown.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    maxContentWidth: 1120 // a canvas page: wider than the text column
    property bool live: false
    property int tick: 0
    property string picked: ""

    // one row per traffic path: entry, rule, group (may be empty), exit, bytes/s
    readonly property var paths: [
        ["sys", "r-google", "g-select", "hk01", 96e3], ["mixed", "r-google", "g-select", "hk01", 31e3],
        ["sys", "r-cn", "g-direct", "direct", 310e3], ["tun", "r-cn", "g-direct", "direct", 540e3],
        ["tun", "r-netflix", "g-netflix", "jp03", 2.4e6], ["tun", "r-openai", "g-openai", "us05", 62e3],
        ["mixed", "r-openai", "g-openai", "us05", 18e3], ["sys", "r-match", "g-select", "hk01", 44e3],
        ["mixed", "r-match", "g-select", "jp03", 12e3], ["tun", "r-ads", "", "reject", 3e3],
        ["sys", "r-telegram", "g-telegram", "hk01", 140e3]
    ]
    readonly property var baseNodes: [
        { id: "sys", column: 0, label: "系统代理", sublabel: "127.0.0.1:7890", icon: "monitor", tone: "brand" },
        { id: "tun", column: 0, label: "TUN", sublabel: "utun · 198.18.0.1", icon: "network", tone: "info" },
        { id: "mixed", column: 0, label: "混合端口", sublabel: ":7897", icon: "plug", tone: "warning" },
        { id: "r-google", column: 1, label: "DOMAIN-SUFFIX", sublabel: "google.com", icon: "link", brand: "google" },
        { id: "r-openai", column: 1, label: "RULE-SET", sublabel: "openai", icon: "sparkles", brand: "openai" },
        { id: "r-netflix", column: 1, label: "RULE-SET", sublabel: "netflix", icon: "play", brand: "netflix" },
        { id: "r-telegram", column: 1, label: "RULE-SET", sublabel: "telegram", icon: "send", brand: "telegram" },
        { id: "r-cn", column: 1, label: "GEOIP", sublabel: "CN", icon: "globe" },
        { id: "r-ads", column: 1, label: "RULE-SET", sublabel: "reject-ads", icon: "shield", tone: "danger" },
        { id: "r-match", column: 1, label: "MATCH", sublabel: "兜底", icon: "filter" },
        { id: "g-select", column: 2, label: "🚀 节点选择", sublabel: "select · 香港 01" },
        { id: "g-netflix", column: 2, label: "🎥 Netflix", sublabel: "select · 日本 03" },
        { id: "g-openai", column: 2, label: "🤖 OpenAI", sublabel: "url-test · 美国 05" },
        { id: "g-telegram", column: 2, label: "📲 Telegram", sublabel: "select · 香港 01" },
        { id: "g-direct", column: 2, label: "🎯 直连", sublabel: "select · DIRECT" },
        { id: "hk01", column: 3, label: "🇭🇰 香港 01", sublabel: "Trojan · 38 ms" },
        { id: "jp03", column: 3, label: "🇯🇵 日本 03", sublabel: "VMess · 72 ms" },
        { id: "us05", column: 3, label: "🇺🇸 美国 05", sublabel: "SS · 168 ms" },
        { id: "direct", column: 3, label: "DIRECT", sublabel: "直连", icon: "arrow-up-right", tone: "success" },
        { id: "reject", column: 3, label: "REJECT", sublabel: "拦截", icon: "circle-x", tone: "danger" }
    ]
    property var links: linksAt(0)

    function linksAt(t) {
        const sum = {};
        const add = (s, d, v) => { if (s && d) sum[s + "|" + d] = (sum[s + "|" + d] || 0) + v; };
        paths.forEach((p, i) => {
            const v = t === 0 ? p[4] : p[4] * (0.55 + 0.9 * Math.abs(Math.sin(t * 0.7 + i * 1.9)));
            add(p[0], p[1], v);
            if (p[2]) { add(p[1], p[2], v); add(p[2], p[3], v); } else add(p[1], p[3], v);
        });
        return Object.keys(sum).map(k => ({ source: k.split("|")[0], target: k.split("|")[1], value: sum[k] }));
    }
    // a column with 9 exits, folded at 5 per column
    readonly property var wideNodes: {
        const out = [{ id: "all", column: 0, label: "全部连接", icon: "activity", tone: "brand" }];
        const names = ["🇭🇰 香港 01", "🇭🇰 香港 02", "🇯🇵 日本 03", "🇸🇬 新加坡 01", "🇺🇸 美国 05", "🇹🇼 台湾 01", "🇰🇷 韩国 02", "🇩🇪 德国 01", "🇬🇧 英国 01"];
        names.forEach((n, i) => out.push({ id: "n" + i, column: 1, label: n, sublabel: (30 + i * 23) + " ms" }));
        return out;
    }
    readonly property var wideLinks: wideNodes.slice(1).map((n, i) => ({ source: "all", target: n.id, value: 900e3 / (i + 1) }))

    function pin() { graph.hoverNode = "g-netflix"; }
    function showFold() { scrollTo(more); }
    function closeAll() { graph.hoverNode = ""; contentY = 0; }

    title: "拓扑"
    subtitle: "TopologyGraph: 入口 → 规则 → 代理组 → 出口, 节点高度和连线宽度按流量. 悬停节点点亮经过它的路径, 悬停连线看流量; Tab 聚焦节点, 回车选中."
    actions: [
        Text { text: "流动"; color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall; anchors.verticalCenter: parent ? parent.verticalCenter : undefined },
        ToggleSwitch { id: flow; checked: true },
        Text { text: "渐变"; color: Theme.mutedForeground; font.pixelSize: Theme.fontSmall; anchors.verticalCenter: parent ? parent.verticalCenter : undefined },
        ToggleSwitch { id: grad; checked: true }
    ]

    Timer {
        running: page.live
        interval: 1000
        repeat: true
        onTriggered: { page.tick++; page.links = page.linksAt(page.tick); }
    }

    Card {
        title: "实时拓扑"
        subtitle: page.picked === "" ? "点一个节点或连线" : "选中 " + page.picked
        TopologyGraph {
            id: graph
            Layout.fillWidth: true
            Layout.preferredHeight: 440
            nodes: page.baseNodes
            links: page.links
            animated: flow.checked && page.live
            gradient: grad.checked
            onNodeClicked: id => page.picked = id
            onLinkClicked: (s, t) => page.picked = s + " → " + t
        }
    }

    RowLayout {
        id: more
        Layout.fillWidth: true
        spacing: Theme.space4
        Demo {
            name: "折叠"
            note: "maxPerColumn: 5, 其余合并成「其他 N 项」"
            Layout.preferredWidth: 2
            TopologyGraph {
                Layout.fillWidth: true
                Layout.preferredHeight: 260
                columns: ["来源", "出口"]
                maxPerColumn: 5
                nodes: page.wideNodes
                links: page.wideLinks
            }
        }
        Demo {
            name: "空状态"
            note: "没有连线时显示 emptyState"
            Layout.preferredWidth: 1
            TopologyGraph {
                Layout.fillWidth: true
                Layout.preferredHeight: 260
                columns: ["入口", "出口"]
            }
        }
    }
}
