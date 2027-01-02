// Reactive: makes an item breathe with a level (0-1): an audio level from HxAudioAnalyzer (rms, bass, beatPulse),
// a microphone meter, a download's speed. The level is smoothed on a spring (Theme.springSnappy) and drives the
// target's scale (`swell`), a soft glow behind it (`glow`, rings of `glowColor`, drawn on every renderer) and a
// bulge of its content (`bulge`, Distortion: GPU only). Put it inside the item it animates. Reduced motion keeps
// only the glow (no scale, no bulge). Nothing runs while the level is steady: the spring rests.
//   Button { text: "录音"; Reactive { level: analyzer.rms * 1.6; swell: 0.12; glow: 1 } }
//   IconButton { iconName: "audio-lines"; level: meter.value }     // Button / IconButton / GlyphButton take `level` directly
import QtQuick

Item {
    id: root
    property Item target: parent
    property real level: 0
    property real swell: 0.1          // extra scale at level 1
    property real glow: 1             // 0-1 glow opacity at level 1
    property real bulge: 0.25         // 0-1 content bulge at level 1
    property real radius: target ? Math.min(target.width, target.height) / 2 : 0
    property color glowColor: Theme.brand
    readonly property real value: spring.value
    readonly property real scaleFactor: 1 + (Theme.reducedMotion ? 0 : spring.value * swell)
    // false: leave the target's scale alone and bind scaleFactor yourself (a control whose scale has a Behavior,
    // which would otherwise re-animate every level change, as Button / IconButton do)
    property bool applyScale: true
    anchors.fill: parent
    z: -1

    SpringValue { id: spring; target: Math.max(0, Math.min(1, root.level)); preset: Theme.springSnappy }
    Binding {
        target: root.target
        property: "scale"
        value: root.scaleFactor
        when: root.target !== null && root.swell > 0 && root.applyScale
        restoreMode: Binding.RestoreBindingOrValue
    }
    Distortion {
        target: root.bulge > 0 ? root.target : null
        bulge: spring.value * root.bulge
    }
    Repeater { // the glow: three widening rings, fading out
        model: root.glow > 0 ? 3 : 0
        Rectangle {
            required property int index
            readonly property real spread: (index + 1) * 4 * Math.max(0.35, spring.value)
            x: -spread; y: -spread
            width: root.width + 2 * spread
            height: root.height + 2 * spread
            radius: root.radius + spread
            color: Qt.rgba(root.glowColor.r, root.glowColor.g, root.glowColor.b, spring.value * root.glow * (0.32 - index * 0.09))
            visible: spring.value > 0.01
        }
    }
}
