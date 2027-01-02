// ThemeShare: share a theme: copy the variant as one hxui-theme-v1 line, paste one to import (checked as you type,
// the engine's own error shown inline), and export / import both variants as a JSON file. Part of ThemeEditor.
//   ThemeShare { variant: "dark" }
//   ThemeShare { variant: "light"; filePath: appDir + "/theme.json" }
import QtQuick
import QtQuick.Layouts
import QtCore

SettingsGroup {
    id: root
    property string variant: Theme.dark ? "dark" : "light"
    property string filePath: StandardPaths.writableLocation(StandardPaths.DocumentsLocation).toString().replace("file://", "") + "/hxui-theme.json"
    property string status: ""      // the last import result (or copy)
    property bool statusError: false
    property string fileStatus: ""
    property bool fileError: false
    readonly property string prefix: "hxui-theme-v1:"
    readonly property string exported: { Theme.engine.darkPrimitives; Theme.engine.lightPrimitives; Theme.engine.name; return Theme.engine.exportString(variant); }
    // a quick check while typing; the engine validates every field on import
    readonly property string pasteError: {
        const t = importField.text.trim();
        if (t.length === 0)
            return "";
        if (t.indexOf(prefix) !== 0)
            return qsTr("应以 %1 开头").arg(prefix);
        try {
            const o = JSON.parse(t.slice(prefix.length));
            if (typeof o !== "object" || o === null || typeof o.theme !== "object")
                return qsTr("缺少 theme 对象");
        } catch (e) {
            return qsTr("JSON 无法解析");
        }
        return "";
    }
    function report(ok, okText) { statusError = !ok; status = ok ? okText : Theme.engine.lastError; }
    function reportFile(ok, okText) { fileError = !ok; fileStatus = ok ? okText : Theme.engine.lastError; }
    property bool copied: false
    function copyTheme() { HxUtil.copyText(exported); copied = true; copiedTimer.restart(); }
    Timer { id: copiedTimer; interval: 1500; onTriggered: root.copied = false }

    title: qsTr("分享")
    description: qsTr("一行字符串只带当前编辑的变体; 文件带暗亮两份. 导入时缺的字段取当前预设, 多余字段忽略.")

    SettingRow {
        title: qsTr("复制主题")
        text: root.exported.length > 64 ? root.exported.slice(0, 64) + "…" : root.exported
        Button { size: "sm"; iconName: root.copied ? "check" : "copy"; text: root.copied ? qsTr("已复制") : qsTr("复制"); onClicked: root.copyTheme() }
    }
    ColumnLayout {
        property string title: qsTr("导入")
        property string text: ""
        property string keywords: "hxui-theme-v1 import paste"
        property bool divider: false
        Layout.fillWidth: true
        spacing: Theme.space2
        Rectangle { visible: parent.divider; Layout.fillWidth: true; implicitHeight: Theme.hairline; color: Theme.border; Layout.bottomMargin: Theme.space1 }
        Text { text: parent.title; color: Theme.foreground; font.pixelSize: Theme.fontBody }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2
            TextField {
                id: importField
                Layout.fillWidth: true
                size: "sm"
                font.family: Theme.fontMono
                placeholderText: qsTr("粘贴 hxui-theme-v1:{…}")
                error: root.pasteError.length > 0
                onTextChanged: root.status = ""
                onAccepted: importButton.clicked()
            }
            Button {
                id: importButton
                size: "sm"; text: qsTr("导入")
                enabled: importField.text.trim().length > 0 && root.pasteError.length === 0
                onClicked: {
                    root.report(Theme.engine.importString(importField.text.trim()), qsTr("已导入 %1").arg(Theme.engine.name));
                    if (!root.statusError)
                        importField.clear();
                }
            }
        }
        Text {
            readonly property string msg: root.pasteError.length ? root.pasteError : root.status
            visible: msg.length > 0
            Layout.fillWidth: true
            text: msg
            color: root.pasteError.length || root.statusError ? Theme.destructive : Theme.textSecondary
            font.pixelSize: Theme.fontSmall
            wrapMode: Text.Wrap
        }
    }
    ColumnLayout {
        property string title: qsTr("文件")
        property string text: ""
        property string keywords: "json file export import"
        property bool divider: false
        Layout.fillWidth: true
        spacing: Theme.space2
        Rectangle { visible: parent.divider; Layout.fillWidth: true; implicitHeight: Theme.hairline; color: Theme.border; Layout.bottomMargin: Theme.space1 }
        Text { text: parent.title; color: Theme.foreground; font.pixelSize: Theme.fontBody }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2
            TextField {
                id: pathField
                Layout.fillWidth: true
                size: "sm"
                font.family: Theme.fontMono
                text: root.filePath
                Accessible.name: qsTr("主题文件路径")
            }
            Button { size: "sm"; iconName: "upload"; text: qsTr("导出"); onClicked: root.reportFile(Theme.engine.exportFile(pathField.text), qsTr("已写入 %1").arg(pathField.text)) }
            Button { size: "sm"; variant: "ghost"; text: qsTr("从文件导入"); onClicked: root.reportFile(Theme.engine.importFile(pathField.text), qsTr("已从文件导入 %1").arg(Theme.engine.name)) }
        }
        Text {
            visible: root.fileStatus.length > 0
            Layout.fillWidth: true
            text: root.fileStatus
            color: root.fileError ? Theme.destructive : Theme.textSecondary
            font.pixelSize: Theme.fontSmall
            wrapMode: Text.Wrap
        }
    }
}
