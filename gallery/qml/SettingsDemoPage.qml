// 设置页: SettingsPage as an app's settings screen: a section list with search on the left, grouped rows on the
// right. Type in the search to see matching rows from every section.
import QtQuick
import QtQuick.Layouts
import HxUi

Item {
    id: page
    property alias settings: settings
    function search(q) { settings.query = q; }
    function closeAll() { settings.query = ""; settings.currentIndex = 0; settings.columnLayout = false; }

    SettingsPage {
        id: settings
        anchors.fill: parent
        SettingsSection {
            title: "通用"; iconName: "settings"
            SettingsGroup {
                title: "启动"
                SettingRow { title: "登录时启动"; text: "启动后只留在托盘"; ToggleSwitch { checked: true } }
                SettingRow { title: "关闭窗口时"; SegmentedControl { size: "sm"; model: ["最小化到托盘", "退出"] } }
                SettingRow { title: "语言"; property string keywords: "language"; SegmentedControl { size: "sm"; model: ["跟随系统", "中文", "English"] } }
            }
            SettingsGroup {
                title: "更新"
                SettingRow { title: "自动检查更新"; text: "每天一次, 有新版本时在标题栏提示"; property string keywords: "update"; ToggleSwitch { checked: true } }
                SettingRow { title: "更新通道"; SegmentedControl { size: "sm"; model: ["稳定", "预览"] } }
            }
        }
        SettingsSection {
            title: "外观"; iconName: "palette"
            SettingsGroup {
                SettingRow {
                    title: "主题"; property string keywords: "theme dark light"
                    SegmentedControl {
                        size: "sm"; model: ["跟随系统", "暗色", "亮色"]
                        currentIndex: Theme.mode === "dark" ? 1 : Theme.mode === "light" ? 2 : 0
                        onActivated: i => Theme.mode = ["system", "dark", "light"][i]
                    }
                }
                SettingRow {
                    title: "密度"
                    SegmentedControl {
                        size: "sm"; model: ["紧凑", "标准", "宽松"]
                        currentIndex: ["compact", "standard", "comfortable"].indexOf(Theme.density)
                        onActivated: i => Theme.engine.setPrimitive(Theme.dark ? "dark" : "light", "density", ["compact", "standard", "comfortable"][i])
                    }
                }
                SettingRow {
                    title: "半透明侧栏"
                    ToggleSwitch { checked: Theme.translucentSidebar; onToggled: Theme.engine.setPrimitive(Theme.dark ? "dark" : "light", "translucentSidebar", checked) }
                }
            }
        }
        SettingsSection {
            title: "快捷键"; iconName: "keyboard"
            SettingsGroup {
                SettingRow { title: "命令面板"; property string keywords: "command palette"; Tag { text: "Ctrl K" } }
                SettingRow { title: "切换侧栏"; Tag { text: "Ctrl B" } }
                SettingRow { title: "切换检查器"; Tag { text: "Ctrl I" } }
                SettingRow { title: "搜索设置"; Tag { text: "Ctrl F" } }
            }
        }
        SettingsSection {
            title: "通知"; iconName: "bell"
            SettingsGroup {
                SettingRow { title: "桌面通知"; text: "任务完成或出错时"; ToggleSwitch { checked: true } }
                SettingRow { title: "声音"; ToggleSwitch {} }
                SettingRow { title: "勿扰时段"; text: "23:00 – 08:00"; ToggleSwitch {} }
            }
        }
        SettingsSection {
            title: "隐私"; iconName: "shield-check"
            SettingsGroup {
                SettingRow { title: "发送匿名使用统计"; ToggleSwitch {} }
                SettingRow { title: "崩溃报告"; text: "只含堆栈, 不含文件内容"; ToggleSwitch { checked: true } }
                SettingRow { title: "清除本地缓存"; Button { size: "sm"; variant: "ghost"; text: "清除" } }
            }
        }
        SettingsSection {
            title: "关于"; iconName: "info"
            SettingsGroup {
                SettingRow { title: "版本"; Text { text: HxUtil.version; color: Theme.textSecondary; font.family: Theme.fontMono; font.pixelSize: Theme.fontSmall } }
                SettingRow { title: "HX-UI 令牌"; Text { text: HxUtil.tokensVersion; color: Theme.textSecondary; font.family: Theme.fontMono; font.pixelSize: Theme.fontSmall } }
                SettingRow { title: "许可"; text: "图标: Lucide (ISC), Simple Icons (CC0), lobe-icons (MIT)" }
            }
        }
    }
}
