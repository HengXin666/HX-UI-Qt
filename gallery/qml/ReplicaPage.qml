// ReplicaPage (Vetta 复刻): a 1:1 replica of Open Vetta's chat window content, composed from library parts only:
// ChatMessage + DisclosureRow + InlineRuns + TreeGuideList for the answer, Composer, TerminalPanel, and on the
// right ReplicaPorts (WorkbenchTabs + ServiceCard list). Positions are Open Vetta's, measured from the reference
// (tools/compare_ref.py checks them on the replica-vetta shot); the sidebar and title bar come from the gallery window.
//   Component { id: replica; ReplicaPage {} }
import QtQuick
import HxUi

Item {
    id: page
    // the conversation column (Open Vetta: 21 px in, ~630 px wide; composer 17 px in, 644 px wide)
    readonly property int colX: 21
    readonly property int colW: 630

    ChatMessage {
        id: msg
        x: page.colX; y: 3
        width: page.colW
        spacing: 1
        name: "Vetta"; time: "16:18:41"; avatarIcon: "face"
        DisclosureRow { text: "收起1个步骤"; leadingChevron: "down"; textColor: Theme.textFaint; textSize: Theme.fontCaption + 1 }
        Item {
            width: parent.width; height: 17
            Rectangle { y: 6; width: parent.width - 6; height: 1; color: Theme.divider }
        }
        DisclosureRow {
            x: 6
            iconName: "circle-check"; iconColor: Theme.success; chevron: "right"
            text: "清理 5173-5177 端口占用的进程"
            textColor: Theme.textSecondary; textOpacity: 0.85
        }
        InlineRuns {
            width: parent.width; lineHeight: 22
            runs: [ { text: "已将 " }, { text: "5173", bold: true }, { text: " 到 " }, { text: "5177", bold: true },
                    { text: " 端口上运行的进程全部清理完毕:" } ]
        }
        Item {
            width: parent.width; height: 40
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Rectangle { width: 15; height: 15; radius: 7.5; color: Theme.danger; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "已终止的进程列表"; color: Theme.textPrimary; font.pixelSize: Theme.fontLarge; font.weight: Font.DemiBold }
            }
        }
        TreeGuideList {
            width: parent.width
            guideX: 10; indent: 27
            items: [5173, 5174, 5175, 5176].map((p, i) => [
                { text: "端口 " + p, bold: true }, { text: ":  PID " }, { code: ["1468043", "1475569", "1476854", "1478384"][i] },
                { text: " (node) → 已强行终止 ( " }, { code: "SIGKILL" }, { text: " )" } ])
                .concat([[ { text: "端口 5177", bold: true }, { text: ":  未被占用" } ]])
        }
        InlineRuns {
            width: parent.width; lineHeight: 32
            runs: [ { text: "经复查, 5173–5177 端口均已完全释放, 当前无任何监听进程。" } ]
        }
        Row {
            height: 30
            spacing: 8
            x: 4
            Icon { name: "copy"; size: 14; color: Theme.textFaint; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter }
            Text { text: "1小时1分钟前"; color: Theme.textFaint; opacity: 0.6; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
            Icon { name: "chart-column"; size: 14; color: Theme.textFaint; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    Composer {
        x: 17; y: 446
        width: 644
        placeholderText: "粘贴截图或 @ 引用文件, 直接开始"
        permissionText: "完全访问"; permissionIcon: "shield-x"
        modelText: "Gemini 3.8 Flash"
        busy: true
    }
    // Codex's Local / Worktree / Cloud switch under the composer: plain (no track) under Codex's chrome; Open Vetta has
    // none, so the Vetta preset keeps its layout
    SegmentedControl {
        id: modes
        visible: Theme.chrome === "codex"
        x: 25; y: 541
        size: "sm"
        style: Theme.segmentStyle
        model: ["本地", "工作树", "云端"]
    }

    TerminalPanel {
        x: 8; y: modes.visible ? 577 : 553
        width: 671; height: page.height - y - 7
        title: "codespace"; icon: "command"
        actions: [ { icon: "circle-plus", tip: "新终端" }, { icon: "columns-2", tip: "分屏" },
                   { icon: "layers", tip: "会话" }, { icon: "chevron-down", tip: "收起" } ]
        Text {
            readonly property string g: Theme.success
            readonly property string b: Theme.link
            readonly property string prompt: "(base) <b><font color='" + g + "'>admin123@admin123</font></b>:<b><font color='" + b
                                             + "'>~/Documents/codespace</font></b>$ "
            // one ls row: names padded to the columns; a leading "*" marks a directory (bold, link colour)
            function row(names) {
                return names.map((n, i) => {
                    const dir = n.startsWith("*"), t = dir ? n.slice(1) : n;
                    const pad = "&nbsp;".repeat(Math.max(1, [13, 18, 24, 0][i] - t.length));
                    return (dir ? "<b><font color='" + b + "'>" + t + "</font></b>" : t) + (i < 3 ? pad : "");
                }).join("");
            }
            textFormat: Text.StyledText
            color: Theme.textPrimary
            font.family: Theme.fontMono
            font.pixelSize: 12
            lineHeight: 16; lineHeightMode: Text.FixedHeight
            text: prompt + "ls<br>" + row(["*dist", "package-lock.json", "tailwind.config.js", "tsconfig.node.json"]) + "<br>"
                  + row(["index.html", "postcss.config.js", "tsconfig.app.json", "tsconfig.node.tsbuildinfo"]) + "<br>"
                  + row(["*node_modules", "README.md", "tsconfig.app.tsbuildinfo", "vite.config.ts"]) + "<br>"
                  + row(["package.json", "*src", "tsconfig.json"]) + "<br>" + prompt + "<font color='" + b + "'>▯</font>"
        }
    }

    ReplicaPorts {
        x: 687; y: -9
        width: 355; height: page.height + 2
    }
}
