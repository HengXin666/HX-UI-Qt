// 文件图标: FileIcon 读 VS Code 文件图标主题 (FileIcons.theme), 默认带 Material Icon Theme 5.41.0 (MIT).
// 对应 HX-UI 2.28 #/biz/file-icon (commit 2e2006b): 常见文件 / 目录网格, 语义种类, 一棵作用域文件树.
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    title: "文件图标"
    subtitle: "FileIcon 按 VS Code 图标主题的规则解析名字; 默认主题 Material Icon Theme (MIT), 亮色页面用它的 light 变体。"

    component Cell: RowLayout {
        property alias name: icon.name
        property alias folder: icon.folder
        property alias open: icon.open
        property alias kind: icon.kind
        property string label: icon.name
        spacing: Theme.space2
        Layout.preferredWidth: 180
        FileIcon { id: icon; size: 18 }
        Text { text: parent.label; color: Theme.foreground; font.pixelSize: Theme.fontSmall; elide: Text.ElideRight; Layout.fillWidth: true }
    }

    Demo {
        name: "常见文件"
        note: "fileNames -> fileExtensions (多段扩展名长的优先) -> languageIds -> file"
        GridLayout {
            columns: 4
            columnSpacing: Theme.space4
            rowSpacing: Theme.space3
            Repeater {
                model: ["package.json", "tsconfig.json", "main.ts", "types.d.ts", "App.tsx", "index.js", "style.css",
                        "README.md", "LICENSE", "Dockerfile", ".gitignore", ".env", "main.py", "lib.rs", "main.go",
                        "CMakeLists.txt", "Main.qml", "widget.cpp", "widget.h", "Cargo.toml", "config.yaml", "logo.svg",
                        "photo.png", "notes.txt", "data.sql", "build.sh", "yarn.lock", "unknown.xyz"]
                delegate: Cell { required property string modelData; name: modelData }
            }
        }
    }

    Demo {
        name: "目录与语义种类"
        note: "folderNames(Expanded) -> folder(Expanded); kind (skill, rules, readme, src, tests ...) 落到主题自己的图标"
        GridLayout {
            columns: 4
            columnSpacing: Theme.space4
            rowSpacing: Theme.space3
            Repeater {
                model: [["src", false], ["src", true], ["docs", false], ["tests", false], [".github", false],
                        ["node_modules", false], ["assets", true], ["my-folder", false]]
                delegate: Cell { required property var modelData; name: modelData[0]; folder: true; open: modelData[1]
                                 label: modelData[0] + (modelData[1] ? " (展开)" : "") }
            }
            Repeater {
                model: [["AGENTS.md", "rules"], ["SKILL.md", "skill"], ["memory", "memory"], ["anything", "package"]]
                delegate: Cell { required property var modelData; name: modelData[0]; kind: modelData[1]
                                 label: modelData[0] + " · " + modelData[1] }
            }
        }
    }

    Demo {
        name: "作用域文件树"
        note: "TreeList 的行前放 FileIcon"
        Column {
            spacing: 2
            Repeater {
                model: [[0, "hx-ui-qt", true, true], [1, "src", true, true], [2, "qml", true, false], [2, "fileicons.cpp", false, false],
                        [2, "fileicons.h", false, false], [1, "tests", true, false], [1, "CMakeLists.txt", false, false],
                        [1, "README.md", false, false]]
                delegate: Row {
                    required property var modelData
                    spacing: Theme.space2
                    Item { width: modelData[0] * 18; height: 1 }
                    FileIcon { name: modelData[1]; folder: modelData[2]; open: modelData[3]; size: 16; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: modelData[1]; color: Theme.foreground; font.pixelSize: Theme.fontSmall; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }
}
