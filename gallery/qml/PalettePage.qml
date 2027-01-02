// 命令面板: CommandPalette in use: the window's own (Ctrl+K: pages and actions), a second one with a different
// model (jump to a file), one opened with a query already typed, and what was run last.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    required property var window
    property var log: []
    title: "命令面板"
    subtitle: "Ctrl+K 在任何页面打开. 输入即模糊过滤, 上下选择, 回车执行, Esc 关闭."

    function note(text) { log = [{ text: text, at: new Date().toLocaleTimeString(Qt.locale(), "HH:mm:ss") }].concat(log).slice(0, 6); }
    // the file palette is made on first open: a page switch here builds only the rows below
    property CommandPalette files: null
    function openFiles() {
        if (!files)
            files = filesPalette.createObject(page);
        files.open();
    }
    function closeAll() { if (files) files.close(); }

    Section {
        title: "打开"
        SettingRow {
            title: "全局命令"
            text: "跳到任意页面, 切换明暗, 换预设, 收起侧栏或检查器"
            Button { size: "sm"; variant: "default"; iconName: "command"; text: "Ctrl K"; onClicked: page.window.openCommandPalette() }
        }
        SettingRow {
            divider: true
            title: "预填查询"
            text: "open(\"主题\") 打开时已经输入"
            Button { size: "sm"; text: "搜索 “主题”"; onClicked: page.window.commandPalette.open("主题") }
        }
        SettingRow {
            divider: true
            title: "另一个模型"
            text: "同一个组件, 换成文件列表: 分组, 副标题, 快捷键提示"
            Button { size: "sm"; iconName: "folder-tree"; text: "跳转到文件"; onClicked: page.openFiles() }
        }
    }

    Section {
        title: "最近执行"
        Text {
            visible: page.log.length === 0
            text: "还没有. 打开面板选一项试试."
            color: Theme.textFaint
            font.pixelSize: Theme.fontBody
        }
        Repeater {
            model: page.log
            delegate: KeyValueRow { required property var modelData; key: modelData.at; value: modelData.text }
        }
    }

    Connections {
        target: page.window.commandPalette
        function onTriggered(item) { page.note(item.title); }
    }

    Component {
        id: filesPalette
        CommandPalette {
            placeholderText: "跳转到文件…"
            onTriggered: item => page.note("打开 " + item.title)
            model: [
                { group: "最近", title: "Main.qml", subtitle: "gallery/qml", icon: "code", shortcut: "Ctrl+1" },
                { group: "最近", title: "CommandPalette.qml", subtitle: "src/qml", icon: "code", shortcut: "Ctrl+2" },
                { group: "最近", title: "themeengine.cpp", subtitle: "src/cpp/theme", icon: "code" },
                { group: "文档", title: "README.md", subtitle: "仓库根目录", icon: "file-text" },
                { group: "文档", title: "AGENTS.md", subtitle: "组件规则", icon: "file-text" },
                { group: "文档", title: "DESIGN.md", subtitle: "改版设计规格", icon: "file-text", keywords: "设计 spec" },
                { group: "资源", title: "photo-1.jpg", subtitle: "gallery/assets", icon: "image" },
                { group: "资源", title: "hx-ui-tokens.json", subtitle: "tokens", icon: "hash", enabled: false }
            ]
        }
    }
}
