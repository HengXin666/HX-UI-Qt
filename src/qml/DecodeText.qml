// DecodeText: monospace text that decodes into place (X @Leviwoyun, "等宽字符解码"): when `value` changes, each
// character flickers through random glyphs and settles left to right: settled ones in the text colour, the one
// settling next in the accent, the rest faint. Monospace, so nothing jumps while it runs.
//   DecodeText { value: "¥ 12,480.00"; font.pixelSize: Theme.fontStat }
//   DecodeText { value: status; charset: "01" }                                  // binary flicker
// Runs once per change (Theme.durReveal + durSlow); reduced motion shows the new value at once. Idle: nothing runs.
// `text` is what is drawn (the decoding string); set `value`, not `text`.
import QtQuick

Text {
    id: root
    property string value: ""
    property string charset: "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789#$%&*+-/<>=?"
    property real progress: 1
    readonly property bool decoding: run.running
    text: decoding ? scramble(progress) : value
    color: Theme.textPrimary
    font.family: Theme.fontMono
    font.features: { "tnum": 1 }
    textFormat: decoding ? Text.StyledText : Text.PlainText

    property bool ready: false
    Component.onCompleted: ready = true
    onValueChanged: if (ready && !Theme.reducedMotion && visible) run.restart()
    // one random glyph per (position, step): the glyphs change about 25 times a second, not every frame
    function scramble(p) {
        const t = value, n = t.length, steps = Math.floor(p * run.duration / 40);
        const esc = ch => ch === "&" ? "&amp;" : ch === "<" ? "&lt;" : ch === ">" ? "&gt;" : ch === " " ? "&nbsp;" : ch;
        let done = "", next = "", rest = "";
        for (let i = 0; i < n; ++i) {
            const settle = 0.25 + 0.75 * (n > 1 ? i / (n - 1) : 1), c = t[i];
            if (p >= settle && next === "" && rest === "") { done += esc(c); continue; }
            const h = Math.abs(Math.sin((i + 1) * 12.9898 + steps * 78.233) * 43758.5453) % 1;
            const g = c === " " ? "&nbsp;" : esc(charset[Math.floor(h * charset.length)]);
            if (next === "") next = g; else rest += g;
        }
        return done + "<font color='" + Theme.brand + "'>" + next + "</font><font color='" + Theme.textFaint + "'>" + rest + "</font>";
    }
    NumberAnimation {
        id: run
        target: root; property: "progress"; from: 0; to: 1
        duration: Theme.durReveal + Theme.durSlow
    }
}
