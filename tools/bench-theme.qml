// Theme switch bench: hxui-gallery --qml tools/bench-theme.qml (QT_QPA_PLATFORM=offscreen works). Opens the gallery on
// 外观, then flips mode / material / preset every 1.2 s and prints, per switch, how long the change blocked the GUI
// thread (sync) and the frames of the next 1.2 s (worst frame gaps, frames over 25 ms), then quits.
import QtQuick
import HxUi
import Gallery

Main {
    id: w
    page: 28
    property var steps: [
        ["mode", () => Theme.mode = Theme.dark ? "light" : "dark"],
        ["mode", () => Theme.mode = Theme.dark ? "light" : "dark"],
        ["material", () => Theme.engine.setPrimitive(Theme.dark ? "dark" : "light", "material", Theme.material === "liquid" ? "frosted" : "liquid")],
        ["material", () => Theme.engine.setPrimitive(Theme.dark ? "dark" : "light", "material", Theme.material === "liquid" ? "frosted" : "liquid")],
        ["preset", () => Theme.engine.applyPreset(Theme.engine.presetName === "Vetta" ? "HX" : "Vetta")],
        ["preset", () => Theme.engine.applyPreset(Theme.engine.presetName === "Vetta" ? "HX" : "Vetta")]
    ]
    property int i: -1
    property var frames: []
    property real last: 0
    property real syncMs: 0
    property var res: []
    FrameAnimation {
        running: true
        onTriggered: { const n = Date.now(); if (w.i >= 0 && w.last > 0) w.frames.push(n - w.last); w.last = n; }
    }
    function report() {
        if (i < 0) return;
        const f = frames.slice().sort((a, b) => b - a);
        const over = frames.filter(x => x > 25).length;
        console.log("BENCH", steps[i % steps.length][0], "sync", syncMs.toFixed(1), "ms frames", frames.length, "worst", (f[0] || 0).toFixed(1),
                    (f[1] || 0).toFixed(1), (f[2] || 0).toFixed(1), ">25ms", over, "sum>25", frames.filter(x => x > 25).reduce((a, b) => a + b, 0).toFixed(0));
    }
    Timer {
        interval: 1200; repeat: true; running: true
        onTriggered: {
            w.report();
            w.i++;
            if (w.i >= w.steps.length * 2) { Qt.quit(); return; }
            w.frames = [];
            const t0 = Date.now();
            w.steps[w.i % w.steps.length][1]();
            w.syncMs = Date.now() - t0;
            w.last = 0;
        }
    }
}
