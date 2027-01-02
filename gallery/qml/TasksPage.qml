// 任务: TaskPanel over a ListModel the page drives like a file manager's job queue (copy / move / delete).
import QtQuick
import QtQuick.Layouts
import HxUi

Page {
    id: page
    property bool simulate: false
    property string summary: ""
    property real overall: -1

    title: "任务"
    subtitle: "复制、移动与删除任务。"

    ListModel {
        id: jobs
        ListElement { title: "复制 12 项到 /mnt/备份/2026"; progress: 0.62; detail: "86.4 MB/s · 剩余 14 秒"; state: "running"; canUndo: false; iconName: "copy" }
        ListElement { title: "移动 片段.mkv 到 ~/视频"; progress: 0.31; detail: "已暂停 · 128 MB / 412 MB"; state: "paused"; canUndo: false; iconName: "" }
        ListElement { title: "统计 ~/照片 的大小"; progress: -1; detail: "已扫描 8 214 项"; state: "running"; canUndo: false; iconName: "search" }
        ListElement { title: "删除 3 项 (移到回收站)"; progress: 1; detail: "完成 · 3 项"; state: "done"; canUndo: true; iconName: "trash" }
        ListElement { title: "复制 夜景 合成.png 到 /media/U盘"; progress: 0.4; detail: "目标盘空间不足"; state: "failed"; canUndo: false; iconName: "" }
    }

    function recount() {
        let live = 0, sum = 0, known = 0;
        for (let i = 0; i < jobs.count; ++i) {
            const j = jobs.get(i);
            if (j.state === "running" || j.state === "paused") {
                ++live;
                if (j.progress >= 0) { sum += j.progress; ++known; }
            }
        }
        summary = live ? live + " 个任务进行中" : "没有进行中的任务";
        overall = known ? sum / known : -1;
    }
    function setState(i, s, detail) { jobs.setProperty(i, "state", s); jobs.setProperty(i, "detail", detail); recount(); }
    function reset() {
        simulate = false;
        jobs.set(0, { progress: 0.62, state: "running", detail: "86.4 MB/s · 剩余 14 秒" });
        jobs.set(1, { progress: 0.31, state: "paused", detail: "已暂停 · 128 MB / 412 MB" });
        recount();
    }
    Component.onCompleted: recount()

    // demo ticks: only while 模拟 is on, never during screenshots
    Timer {
        interval: 500
        repeat: true
        running: page.simulate && page.visible
        onTriggered: {
            for (let i = 0; i < jobs.count; ++i) {
                const j = jobs.get(i);
                if (j.state !== "running" || j.progress < 0) continue;
                const p = Math.min(1, j.progress + 0.03);
                jobs.setProperty(i, "progress", p);
                if (p >= 1) { jobs.setProperty(i, "state", "done"); jobs.setProperty(i, "canUndo", true); jobs.setProperty(i, "detail", "完成"); }
                else jobs.setProperty(i, "detail", (80 + Math.round(Math.random() * 12)) + " MB/s · 剩余 " + Math.round((1 - p) * 40) + " 秒");
            }
            page.recount();
        }
    }

    Demo {
        name: "TaskPanel"
        note: "角色 title / progress (0..1, -1 未知 = 不定进度) / detail / state (running, paused, done, failed) / canUndo, 可选 iconName; 头部 Space / Enter 折叠成一行汇总"
        actions: [
            ToggleSwitch { checked: page.simulate; onToggled: page.simulate = checked },
            Text { text: "模拟"; color: Theme.mutedForeground; font.pixelSize: Theme.fontCaption },
            Button { size: "sm"; variant: "ghost"; iconName: "refresh-cw"; text: "重置"; onClicked: page.reset() }
        ]
        Inset { tone: "grouped"; padding: Theme.space2; Layout.fillWidth: true
        TaskPanel {
            Layout.fillWidth: true
            model: jobs
            summary: page.summary
            overallProgress: page.overall
            onPauseRequested: i => page.setState(i, "paused", "已暂停")
            onResumeRequested: i => page.setState(i, "running", "继续中…")
            onCancelRequested: i => { jobs.remove(i); page.recount(); }
            onUndoRequested: i => { win.toast("已撤销: " + jobs.get(i).title, "info"); jobs.remove(i); page.recount(); }
        }
        }
    }

    Demo {
        name: "TaskPanel · 折叠"
        note: "collapsed: true 只留一行: 汇总文字和总进度 (overallProgress, 宿主给; -1 不显示进度条). 同一个模型, 两个面板一起更新"
        Inset { tone: "grouped"; padding: Theme.space2; Layout.fillWidth: false; Layout.preferredWidth: 480
        TaskPanel {
            Layout.fillWidth: true
            model: jobs
            collapsed: true
            summary: page.summary
            overallProgress: page.overall
        }
        }
    }
}
