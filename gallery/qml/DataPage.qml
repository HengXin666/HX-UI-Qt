// 数据展示: SelectableTile grid (Clash Verge style proxy nodes), DataTable (array rows, and a live list
// model with an action column), context Menu.
import QtQuick
import QtQuick.Layouts
import HxUi
import "demo.js" as Demo

Page {
    id: page
    maxContentWidth: 1120 // a canvas page: wider than the text column
    property string current: "香港 01"
    property var nodes: Demo.nodes()
    property string filter: ""

    function openMenu() { nodeMenu.popup(grid, Math.min(grid.width - 200, 260), 40); }
    function closeAll() { nodeMenu.close(); }

    title: "代理"
    subtitle: "SelectableTile 组成节点网格: 延迟按阈值着色 (≤ 200 绿, ≤ 500 黄, 其余红), 选中带品牌色. 右键节点打开菜单."
    actions: [
        SearchField { width: 200; size: "sm"; placeholderText: "搜索节点"; onTextChanged: page.filter = text },
        Button { size: "sm"; iconName: "zap"; text: "测速" }
    ]

    Card {
        title: "代理组 · 自动选择"
        subtitle: "url-test · 每 300 秒测一次 · 当前 " + page.current
        actions: [
            Badge { text: page.nodes.length + " 个节点" },
            IconButton { iconName: "chevrons-up-down"; size: 26; iconSize: 14; tip: "折叠" }
        ]
        GridLayout {
            id: grid
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor((width + columnSpacing) / (196 + columnSpacing)))
            columnSpacing: Theme.space2
            rowSpacing: Theme.space2
            Repeater {
                model: page.nodes.filter(n => page.filter === "" || n.title.indexOf(page.filter) >= 0)
                delegate: SelectableTile {
                    required property var modelData
                    Layout.fillWidth: true
                    title: modelData.title
                    subtitle: modelData.subtitle
                    value: modelData.delay
                    unit: "ms"
                    emptyText: "超时"
                    busy: modelData.title === "台湾 01"
                    selected: page.current === modelData.title
                    onClicked: page.current = modelData.title
                    TapHandler { acceptedButtons: Qt.RightButton; onTapped: nodeMenu.popup() }
                }
            }
        }
    }

    Demo {
        name: "DataTable"
        note: "TableView + 表头排序 (点表头), 委托复用, 文字省略, 徽章列 (出口); 双击行发出 rowActivated"
        DataTable {
            Layout.fillWidth: true
            implicitHeight: 300
            sortKey: "down"
            sortAscending: false
            rows: Demo.connections()
            columns: [
                { key: "host", title: "主机", flex: 2 },
                { key: "rule", title: "规则", flex: 1.4, mono: true },
                { key: "chain", title: "出口", width: 120, badge: v => v === "DIRECT" ? "success" : v === "REJECT" ? "danger" : "brand" },
                { key: "down", title: "下载", width: 100, align: "right", format: v => HxUtil.formatBytes(v) },
                { key: "up", title: "上传", width: 96, align: "right", format: v => HxUtil.formatBytes(v) },
                { key: "time", title: "时长", width: 80, align: "right", format: v => Math.floor(v / 60) + ":" + String(v % 60).padStart(2, "0") }
            ]
        }
    }

    Demo {
        name: "DataTable · sourceModel"
        note: "直接显示一个列表模型 (这里是 ListModel; 宿主的 C++ 模型同理): 增删改流式更新不重置, 行尾操作列, 右键行"
        DataTable {
            id: live
            Layout.fillWidth: true
            implicitHeight: 190
            sortLocally: false
            sourceModel: ListModel {
                id: liveRows
                ListElement { host: "github.com"; process: "firefox"; speed: 182300 }
                ListElement { host: "api.telegram.org"; process: "telegram-desktop"; speed: 5120 }
                ListElement { host: "i0.hdslb.com"; process: "firefox"; speed: 1203000 }
                ListElement { host: "update.code.visualstudio.com"; process: "code"; speed: 0 }
            }
            columns: [
                { key: "host", title: "主机", flex: 2 },
                { key: "process", title: "进程", flex: 1 },
                { key: "speed", title: "↓ 速率", width: 110, align: "right", format: v => v > 0 ? HxUtil.formatBytes(v) + "/s" : "—" },
                { key: "close", icon: "x", tip: "关闭", danger: true, width: 44 }
            ]
            onCellAction: row => liveRows.remove(row)
        }
    }

    Menu {
        id: nodeMenu
        MenuItem { text: "设为当前节点"; iconName: "check"; shortcut: "Enter" }
        MenuItem { text: "测试延迟"; iconName: "zap"; shortcut: "T" }
        MenuItem { text: "复制节点信息"; iconName: "copy"; shortcut: "Ctrl+C" }
        MenuItem { text: "收藏"; checkable: true; checked: true }
        MenuSeparator {}
        MenuItem { text: "从订阅中隐藏"; iconName: "eye-off"; danger: true }
    }
}
