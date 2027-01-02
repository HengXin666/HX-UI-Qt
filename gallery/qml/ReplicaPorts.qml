// ReplicaPorts: the right half of the Vetta 复刻 page: a WorkbenchTabs strip ("文件", "端口映射 1") over a rounded
// card panel listing remote services as ServiceCards under GroupLabels, with StatusDots and DisclosureRows.
// Offsets are Open Vetta's (panel 355 px wide, header 26 px down, cards 10 px in, one-line pitch 43.5 px).
//   ReplicaPorts { width: 355; height: parent.height }
import QtQuick
import HxUi

Item {
    id: root
    property int current: 1

    WorkbenchTabs {
        x: 18; y: 12
        width: 260
        attached: true
        z: 1
        tabs: [ { title: "文件", icon: "file-text", closable: false }, { title: "端口映射", icon: "link", count: 1 } ]
        currentIndex: root.current
        onActivated: i => root.current = i
    }
    Row {
        x: 320; y: 20
        spacing: 3
        Text { text: "4"; color: Theme.textSecondary; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
        Icon { name: "circle-plus"; size: 15; color: Theme.textSecondary; anchors.verticalCenter: parent.verticalCenter }
    }

    Rectangle {
        id: panel
        y: 44
        width: parent.width; height: parent.height - y
        radius: Theme.radiusXl
        color: Theme.card
        border.width: 1
        border.color: Theme.border
        clip: true

        Text { x: 21; y: 17; text: "远端服务"; color: Theme.textPrimary; font.pixelSize: Theme.fontBody; font.weight: Font.DemiBold }
        IconButton { x: 222; y: 15; size: 22; iconSize: 14; iconName: "refresh-cw"; tip: "刷新" }
        Button {
            x: 252; y: 13
            variant: "ghost"; size: "sm"; iconName: "circle-plus"; text: "手动映射"
        }
        StatusDots {
            x: 22; y: 41
            items: [ { color: Theme.success, text: "53 运行中" }, { color: Theme.brand, text: "1 已映射" } ]
        }
        GroupLabel { x: 23; y: 64; text: "已映射"; count: 1 }
        ServiceCard {
            x: 10; y: 91; width: 323
            badge: "5173"; title: "node"; titleIcon: "globe"; meta: "1分钟前"; mapped: true; selected: true
            chipText: "localhost:5173"; subtitle: "node /home/admin123/Documents/codespace/node_modules/.bin/vite"
        }
        GroupLabel { x: 23; y: 166; text: "运行中"; count: 2 }
        ServiceCard { x: 10; y: 192; width: 323; badge: "28028"; title: "sglang::scheduler_TP1"; meta: "3天前" }
        ServiceCard {
            x: 10; y: 235; width: 323
            badge: "8124"; title: "sglang"; titleIcon: "globe"; meta: "3天前"; forceHover: true
            actionText: "映射"; trailingIcon: "circle-dot"
            subtitle: "/home/admin123/qwen35-sglang-run/.venv/bin/python -m sglang.launch_server"
        }
        DisclosureRow { x: 22; y: 317; width: 312; fill: true; iconName: "circle-question-mark"; chevron: "right"; text: "25 个未识别进程的端口" }
        DisclosureRow { x: 22; y: 357; width: 312; fill: true; iconName: "hourglass"; chevron: "down"; text: "另有 22 个临时端口 (32768 以上)" }
        ServiceCard {
            x: 10; y: 394; width: 323; badge: "43727"; title: "node"; meta: "5小时前"
            subtitle: "node node_modules/vite/bin/vite.js --port 43727 --host"
        }
        ServiceCard {
            x: 10; y: 458; width: 323; badge: "40713"; title: "node"; meta: "昨天"
            subtitle: "/usr/bin/node relay.js --detached --grace-time 30"
        }
        Repeater {
            model: [ ["35085", "sglang::scheduler_TP1"], ["35195", "sglang::scheduler_TP1"], ["35325", "sglang::scheduler_TP1"],
                     ["36053", "sglang::scheduler_TP0"] ]
            ServiceCard {
                required property var modelData
                required property int index
                x: 10; y: 521 + index * 43.5; width: 323
                badge: modelData[0]; title: modelData[1]; meta: "3天前"
            }
        }
        Rectangle { x: 346; y: 71; width: 4; height: 235; radius: 2; color: Theme.borderStrong }
    }
}
