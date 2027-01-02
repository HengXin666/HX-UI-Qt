// 搜索选择: SearchPicker over 10 000 rows searched by a fake server (filter, 200 a page, a short delay), opened at
// a rule's target chip (below, right edges lined up) and at a chip near the window's bottom (opens upward with a
// shorter list). Rows carry a kind icon (leading) and a latency pill (trailing); the current target has the check.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "搜索选择"
    subtitle: "SearchPicker: 锚在触发处的浮层, 输入后去抖再查询 (服务端搜索), 分组, 万行虚拟列表, 上下回车 Esc, 滚到底加载更多."
    scrollable: false

    property string target: "自动选择"
    property string picked: ""
    readonly property int pageSize: 200
    // the "server": 2 built-ins, 24 groups and 10 000 nodes, all made once
    readonly property var all: {
        const out = [{ name: "DIRECT", section: "内置", kind: "direct", delay: 0 },
                     { name: "REJECT", section: "内置", kind: "reject", delay: 0 }];
        const groups = ["自动选择", "故障转移", "负载均衡", "流媒体", "OpenAI", "Telegram", "GitHub", "Steam", "Apple",
                        "Google", "Microsoft", "Netflix", "YouTube", "Spotify", "Discord", "游戏加速", "学术", "国外网站",
                        "国内网站", "广告拦截", "漏网之鱼", "香港优选", "日本优选", "美国优选"];
        for (const g of groups)
            out.push({ name: g, section: "节点组", kind: "group", delay: 0 });
        const regions = [["HK", "香港"], ["JP", "日本"], ["SG", "新加坡"], ["US", "美国"], ["TW", "台湾"], ["KR", "韩国"],
                         ["UK", "英国"], ["DE", "德国"]];
        for (let i = 0; i < 10000; ++i) {
            const r = regions[i % regions.length];
            const n = String(Math.floor(i / regions.length) + 1).padStart(4, "0");
            out.push({ name: r[0] + " " + r[1] + " " + n, section: "节点", kind: "node", delay: i % 17 === 0 ? -1 : 20 + (i * 7919) % 480 });
        }
        return out;
    }
    property var hits: all
    property int served: 0
    property bool loading: false
    property string error: ""

    function query(text) {
        const q = text.trim().toLowerCase();
        hits = q === "" ? all : all.filter(e => e.name.toLowerCase().indexOf(q) >= 0);
        results.clear();
        served = 0;
        more();
    }
    function more() {
        loading = true;
        server.restart();
    }
    Timer {
        id: server
        interval: 180
        onTriggered: {
            results.append(page.hits.slice(page.served, page.served + page.pageSize));
            page.served = results.count;
            page.loading = false;
        }
    }
    ListModel { id: results }
    Component.onCompleted: query("")

    // screenshot states (Main.qml prepareShot): "open" below the chip, "up" from the bottom chip with a query, "empty"
    function openSearchPicker(how) {
        if (how === "up") {
            picker.edge = Qt.AlignRight;
            picker.openAt(bottomChip);
            picker.setQuery("日本 00");
        } else {
            picker.edge = Qt.AlignRight;
            picker.openAt(chip);
            if (how === "empty")
                picker.setQuery("没有这个节点");
        }
    }
    function closeAll() { picker.close(); }

    Section {
        title: "规则去向"
        SettingRow {
            title: "DOMAIN-SUFFIX,openai.com"
            text: "点去向打开选择器: 它开在去向下方, 右边对齐; 放不下时开在更宽的一侧, 列表变短"
            Button {
                id: chip
                size: "sm"
                iconName: "layers"
                text: page.target
                onClicked: { picker.edge = Qt.AlignRight; picker.openAt(chip); }
            }
        }
        SettingRow {
            divider: true
            title: "候选"
            text: "内置 2 个, 节点组 24 个, 节点 10 000 个; 每次查询回 200 个, 滚到底再要下一页"
            Text { text: page.served + " / " + page.hits.length; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
        }
        SettingRow {
            divider: true
            title: "最后选中"
            text: "Enter 选高亮行 (没有高亮时选第一行), 点击也可以"
            Text { text: page.picked || "—"; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
        }
    }
    Item { Layout.fillHeight: true }
    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: "贴着窗口底部的触发处: 下方放不下, 向上打开"
            color: Theme.textFaint
            font.pixelSize: Theme.fontCaption
        }
        Button {
            id: bottomChip
            size: "sm"
            variant: "ghost"
            iconName: "search"
            text: "从底部打开"
            onClicked: { picker.edge = Qt.AlignRight; picker.openAt(bottomChip); }
        }
    }

    SearchPicker {
        id: picker
        model: results
        textRole: "name"
        sectionRole: "section"
        keyRole: "name"
        currentKey: page.target
        loading: page.loading
        hasMore: page.served < page.hits.length
        errorText: page.error
        placeholderText: "搜索组 / 节点 / DIRECT / REJECT"
        emptyText: "没有匹配的去向"
        onSearchChanged: text => page.query(text)
        onLoadMore: page.more()
        onPicked: (index, row) => { page.target = row.name; page.picked = row.name + " (" + row.section + ")"; }
        leading: Component {
            Icon {
                property var row
                size: 14
                name: !row ? "server" : row.kind === "direct" ? "arrow-right" : row.kind === "reject" ? "circle-x"
                    : row.kind === "group" ? "layers" : "server"
                color: !row ? Theme.mutedForeground : row.kind === "direct" ? Theme.success : row.kind === "reject" ? Theme.destructive
                    : row.kind === "group" ? Theme.brand : Theme.mutedForeground
            }
        }
        trailing: Component {
            LatencyPill {
                property var row
                visible: !!row && row.kind === "node"
                size: "sm"
                quiet: true
                enabled: false
                delay: row ? row.delay : 0
            }
        }
        footer: Component {
            Text {
                text: "共 " + page.hits.length + " 个" + (picker.hasMore ? ", 滚动加载更多" : "")
                color: Theme.textFaint
                font.pixelSize: Theme.fontCaption
            }
        }
    }
}
