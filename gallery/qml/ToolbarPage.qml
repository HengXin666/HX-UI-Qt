// 工具条与页头: Toolbar (default / outline / muted, vertical; one Tab stop, arrows between items), PageHeader (leading +
// actions, narrow with the subtitle hidden, sticky over a scrolling list), OptionSelect (groups, "" and number values,
// disabled options, sizes). Ports of HX-UI 2.33.0 toolbar.tsx, page-header.tsx and option-select.tsx.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "工具条与页头"
    subtitle: "Toolbar 整条一个 Tab 位, 方向键在按钮与分段间移动; PageHeader 页头; OptionSelect 选项数组下拉."

    property int view: 0
    property var folder: ""
    property var pageSize: 20
    property var sortKey: null
    readonly property var folders: [
        { value: "", label: "全部邮件" },
        { value: 1, label: "收件箱", group: "系统" },
        { value: 2, label: "已发送", group: "系统" },
        { value: 7, label: "工作", group: "标签" },
        { value: 3, label: "草稿", group: "系统", disabled: true },
        { value: 8, label: "旅行", group: "标签" },
        { value: "1", label: "字符串 \"1\" (不同于数字 1)", group: "标签" }
    ]
    function show(v) { return v === null ? "null" : typeof v + " " + JSON.stringify(v); }
    function openOptionSelect() { folderSelect.openPopup(); }
    function closeAll() { folderSelect.closePopup(); sizeSelect.closePopup(); }

    component DemoBar: Toolbar {
        Layout.fillWidth: true
        SegmentedControl {
            size: "sm"
            model: [{ text: "列表", icon: "list" }, { text: "看板", icon: "layout-grid" }, { text: "日历", icon: "calendar" }]
            currentIndex: page.view
            onActivated: i => page.view = i
        }
        ToolbarSeparator {}
        ToolbarButton { iconName: "filter"; text: "筛选" }
        ToolbarButton { iconName: "arrow-down-wide-narrow"; tip: "排序" }
        SearchField { size: "sm"; implicitWidth: 180; placeholderText: "搜索待办" }
        ToolbarSpacer {}
        ToolbarButton { variant: "default"; iconName: "plus"; text: "新建" }
    }

    Demo {
        name: "Toolbar"
        note: "variant default / outline / muted; Tab 进入后 ← → Home End 移动, 搜索框自己一个 Tab 位"
        DemoBar { objectName: "toolbarDefault" }
        DemoBar { objectName: "toolbarOutline"; variant: "outline" }
        DemoBar { objectName: "toolbarMuted"; variant: "muted" }
        RowLayout {
            spacing: Theme.space4
            Toolbar {
                objectName: "toolbarVertical"
                variant: "outline"
                orientation: Qt.Vertical
                ToolbarButton { iconName: "pencil"; tip: "编辑" }
                ToolbarButton { iconName: "copy"; tip: "复制" }
                ToolbarSeparator {}
                ToolbarButton { iconName: "trash"; tip: "删除" }
            }
            Text {
                Layout.fillWidth: true
                text: "竖排: ↑ ↓ 移动焦点。当前视图: " + ["列表", "看板", "日历"][page.view]
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSmall
                wrapMode: Text.Wrap
            }
        }
    }

    Demo {
        name: "PageHeader"
        note: "leading / actions / 窄屏隐藏副标题 / 吸顶毛玻璃"
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: plain.implicitHeight
            color: "transparent"
            border.width: Theme.hairline
            border.color: Theme.border
            radius: Theme.radiusMd
            clip: true
            PageHeader {
                id: plain
                width: parent.width
                title: "收件箱"
                subtitle: "12 封未读 · 最后同步 2 分钟前"
                leading: IconButton { iconName: "panel-left"; tip: "侧栏" }
                Button { size: "sm"; iconName: "refresh-cw"; text: "刷新" }
                Button { size: "sm"; variant: "default"; iconName: "pencil"; text: "写邮件" }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space4
            Rectangle { // narrow: padding drops to space3, the subtitle is hidden
                Layout.preferredWidth: 340
                implicitHeight: narrowHeader.implicitHeight
                color: "transparent"
                border.width: Theme.hairline
                border.color: Theme.border
                radius: Theme.radiusMd
                clip: true
                PageHeader {
                    id: narrowHeader
                    objectName: "pageHeaderNarrow"
                    width: parent.width
                    title: "一个很长很长的标题在窄屏上截断成一行"
                    subtitle: "窄屏隐藏的副标题"
                    subtitleNarrow: "hide"
                    leading: IconButton { iconName: "chevron-left"; tip: "返回" }
                    IconButton { iconName: "ellipsis"; tip: "更多" }
                }
            }
            Rectangle { // sticky over a list that scrolls under it
                Layout.fillWidth: true
                implicitHeight: 200
                color: Theme.background
                border.width: Theme.hairline
                border.color: Theme.border
                radius: Theme.radiusMd
                clip: true
                ListView {
                    id: mails
                    anchors.fill: parent
                    anchors.margins: Theme.hairline
                    topMargin: stickyHeader.height
                    contentY: -stickyHeader.height + 18
                    model: 24
                    delegate: Rectangle {
                        required property int index
                        width: ListView.view.width
                        height: 36
                        color: index % 3 === 0 ? Theme.accentSoft : "transparent"
                        Text {
                            x: Theme.space6
                            anchors.verticalCenter: parent.verticalCenter
                            text: "邮件 " + (index + 1) + " · 滚到页头下面会被模糊"
                            color: Theme.textPrimary
                            font.pixelSize: Theme.fontBody
                        }
                    }
                }
                PageHeader {
                    id: stickyHeader
                    objectName: "pageHeaderSticky"
                    x: Theme.hairline; y: Theme.hairline
                    width: parent.width - 2 * Theme.hairline
                    sticky: true
                    backdrop: mails
                    level: 2
                    title: "吸顶页头"
                    subtitle: "72 % 底色 + Theme.blurGlass 模糊"
                    Button { size: "sm"; variant: "ghost"; iconName: "filter"; text: "筛选" }
                }
            }
        }
    }

    Demo {
        name: "OptionSelect"
        note: "\"\" 与 number 值, 分组, 禁用项, 尺寸, 图标, 占位"
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Theme.space4
            rowSpacing: Theme.space3
            OptionSelect {
                id: folderSelect
                objectName: "folderSelect"
                Layout.preferredWidth: 240
                iconName: "folder"
                options: page.folders
                value: page.folder
                onActivated: v => page.folder = v
            }
            Text { text: "值: " + page.show(page.folder); color: Theme.textSecondary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
            OptionSelect {
                id: sizeSelect
                Layout.preferredWidth: 240
                size: "sm"
                options: [10, 20, 50, 100].map(n => ({ value: n, label: "每页 " + n + " 条" }))
                value: page.pageSize
                onActivated: v => page.pageSize = v
            }
            Text { text: "值: " + page.show(page.pageSize); color: Theme.textSecondary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
            OptionSelect {
                Layout.preferredWidth: 240
                size: "lg"
                placeholderText: "选择排序方式"
                options: [{ value: "date", label: "按日期" }, { value: "from", label: "按发件人" }, { value: "size", label: "按大小" }]
                value: page.sortKey
                onActivated: v => page.sortKey = v
            }
            Text { text: "值: " + page.show(page.sortKey); color: Theme.textSecondary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono }
            OptionSelect {
                Layout.preferredWidth: 240
                enabled: false
                options: [{ value: "a", label: "已禁用" }]
                value: "a"
            }
        }
    }
}
