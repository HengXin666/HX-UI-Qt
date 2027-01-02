// 音频可视化: HxAudioAnalyzer on the synthesised 120 BPM demo track (or a local file), played on a SILENT clock:
// nothing is ever sent to an audio device. CircularSpectrum (the Bilibili ring), SpectrumBars (bars / mirror /
// center), Oscilloscope, BeatPulse, LevelBars with real bands, and the kick / snare / hi-hat envelopes and BPM;
// the X list's audio pieces: HarmonicWaves, ConcentricRings, WaveformSeekBar, DecodeText.
import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import HxUi

Page {
    id: page
    maxContentWidth: 1120
    title: "音频可视化"
    subtitle: "真实频谱: 对数频段、节拍检测与波形, 静音播放。"
    readonly property var styles: ["bars", "mirror", "center"]
    property int styleIndex: 0

    HxAudioAnalyzer {
        id: an
        bandCount: 64
        active: page.visible
        playing: loaded && !win.shooting
        loop: true
        Component.onCompleted: loadDemo()
        // shots: a fixed moment in the drop, on a kick
        onLoadedChanged: if (loaded && win.shooting) position = 16020
    }
    FileDialog {
        id: fileDialog
        title: "选择音频文件 (静音分析)"
        nameFilters: ["音频 (*.wav *.mp3 *.flac)"]
        onAccepted: { an.source = selectedFile; an.position = 0; an.playing = true; }
    }

    Demo {
        name: "CircularSpectrum · SpectrumBars"
        note: "封面随底鼓放大并发光, 环慢转, 内圈是波形; 条形带峰值帽"
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 360
            radius: Theme.radiusXl
            color: Theme.card
            border.width: Theme.hairline
            border.color: Theme.border
            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.space4
                spacing: Theme.space5
                CircularSpectrum {
                    Layout.preferredWidth: 320
                    Layout.preferredHeight: 320
                    analyzer: an
                    cover: "qrc:/qt/qml/Gallery/assets/photo-3.jpg"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.space3
                    SpectrumBars {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        analyzer: an
                        style: page.styles[page.styleIndex]
                    }
                    Oscilloscope { Layout.fillWidth: true; implicitHeight: 56; analyzer: an }
                }
            }
        }
    }

    Demo {
        name: "HarmonicWaves · ConcentricRings · WaveformSeekBar"
        note: "X 动效: 多频谐波声波 (低 / 中 / 高三层), 同心活动圆环 (实时频段, 或静态进度), 音频波形进度条, 等宽字符解码"
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 236
            radius: Theme.radiusXl
            color: Theme.card
            border.width: Theme.hairline
            border.color: Theme.border
            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.space4
                spacing: Theme.space5
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.space3
                    HarmonicWaves { Layout.fillWidth: true; Layout.fillHeight: true; analyzer: an }
                    WaveformSeekBar {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        analyzer: an
                        position: an.position / 1000
                        duration: an.duration / 1000
                        onSeekRequested: s => an.position = s * 1000
                    }
                    RowLayout {
                        DecodeText { value: HxUtil.formatDuration(an.position / 1000, an.duration / 1000); color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
                        Item { Layout.fillWidth: true }
                        DecodeText { value: an.bpm > 0 ? Math.round(an.bpm) + " BPM" : "— BPM"; color: Theme.textSecondary; font.pixelSize: Theme.fontSmall }
                    }
                }
                ConcentricRings { Layout.preferredWidth: 150; Layout.preferredHeight: 150; analyzer: an }
                ColumnLayout {
                    spacing: Theme.space2
                    ConcentricRings { Layout.preferredWidth: 120; Layout.preferredHeight: 120; values: [0.82, 0.56, 0.34]; labels: ["活动", "锻炼", "站立"]; text: "82%"; caption: "活动" }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "活动 / 锻炼 / 站立"; color: Theme.textFaint; font.pixelSize: Theme.fontCaption }
                }
            }
        }
    }

    Demo {
        name: "节拍 · LevelBars"
        note: "底鼓 / 军鼓 / 踩镲的起音包络 (频谱通量 + 自适应阈值), 由底鼓间隔估计 BPM; LevelBars 接真实频段"
        InsetGroup {
            SettingRow {
                title: "底鼓 Kick"
                ProgressBar { Layout.preferredWidth: 220; value: an.kick; thickness: 6 }
            }
            SettingRow {
                title: "军鼓 Snare"
                ProgressBar { Layout.preferredWidth: 220; value: an.snare; tone: "warning"; thickness: 6 }
            }
            SettingRow {
                title: "踩镲 Hi-hat"
                ProgressBar { Layout.preferredWidth: 220; value: an.hihat; tone: "success"; thickness: 6 }
            }
            SettingRow {
                title: "低 / 中 / 高"
                Text {
                    text: [an.bass, an.mid, an.treble].map(v => Math.round(v * 100)).join(" / ")
                    color: Theme.textSecondary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono
                }
            }
            SettingRow {
                title: "BPM"
                Row {
                    spacing: Theme.space3
                    BeatPulse { width: 22; height: 22; analyzer: an; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: an.bpm > 0 ? Math.round(an.bpm) : "—"
                        color: Theme.textPrimary; font.pixelSize: Theme.fontSmall; font.family: Theme.fontMono
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
            SettingRow {
                title: "LevelBars"
                Row {
                    spacing: Theme.space4
                    LevelBars { analyzer: an; bars: 5; maxHeight: 16 }
                    LevelBars { analyzer: an; bars: 14; barWidth: 2; maxHeight: 20; color: Theme.brand; color2: Theme.chart2 }
                }
            }
        }
    }

    Demo {
        name: "控制"
        note: "静音时钟 (不输出声音); 打开本地 WAV / MP3 / FLAC 只做分析"
        InsetGroup {
            SettingRow {
                title: "播放 (静音)"
                Row {
                    spacing: Theme.space2
                    Button { iconName: an.playing ? "pause" : "play"; text: an.playing ? "暂停" : "播放"; onClicked: an.playing = !an.playing }
                    Button { iconName: "music"; text: "演示曲目"; onClicked: { an.source = ""; an.loadDemo(); } }
                    Button { iconName: "folder-open"; text: "打开文件…"; onClicked: fileDialog.open() }
                }
            }
            SettingRow {
                title: "位置"
                SeekBar {
                    Layout.preferredWidth: 320
                    position: an.position / 1000
                    duration: an.duration / 1000
                    onSeekRequested: s => an.position = s * 1000
                }
            }
            SettingRow {
                title: "样式"
                SegmentedControl {
                    size: "sm"
                    model: ["条形", "镜像", "居中"]
                    currentIndex: page.styleIndex
                    onActivated: i => page.styleIndex = i
                }
            }
            SettingRow {
                title: "频段数"
                Slider { Layout.preferredWidth: 220; from: 16; to: 128; stepSize: 8; value: an.bandCount; showValue: true; onMoved: an.bandCount = value }
            }
            SettingRow {
                title: "平滑"
                Slider { Layout.preferredWidth: 220; from: 0; to: 100; stepSize: 5; value: an.smoothing * 100; showValue: true; suffix: "%"; onMoved: an.smoothing = value / 100 }
            }
            SettingRow {
                visible: an.error !== ""
                title: "错误"
                Text { text: an.error; color: Theme.destructive; font.pixelSize: Theme.fontSmall }
            }
        }
    }
}
