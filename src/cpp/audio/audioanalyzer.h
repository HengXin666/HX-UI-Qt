// HxAudioAnalyzer: turns audio into what a visualiser draws (spectrum bands, peaks, waveform, rms, bass / mid /
// treble, kick / snare / hihat onset envelopes, beat + beatPulse, bpm). Three ways in:
//   push:  an app's decoder thread calls feedPcm(data, frames, channels, rate) (lock-free ring buffer; any thread);
//          QML / scripts can push a QByteArray with feedBytes(). Frames are analysed as they arrive.
//   file:  source: "file:///music/a.flac" (WAV / MP3 / FLAC via dr_libs, decoded off the GUI thread) or loadDemo()
//          (the synthesised 120 BPM test track). The analysis follows `position` (ms): bind it to any player's clock,
//          or set playing: true for the built-in SILENT clock (it never outputs sound). Seeking re-warms in ~0.2 s.
//   Qt Multimedia (optional, only when HxUi was built with it): attachPlayer(mediaPlayer) taps its decoded audio.
// Output properties all notify frameChanged, at most once per tick (~60 Hz); nothing runs while idle, paused with
// no new data, or active: false (bind it to the visualiser's visibility).
//   HxAudioAnalyzer { id: an; source: "file:///song.mp3"; position: player.position; active: viz.visible }
//   CircularSpectrum { analyzer: an }
#pragma once

#include "spectrum_core.h"

#include <QByteArray>
#include <QElapsedTimer>
#include <QList>
#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

#include <atomic>
#include <memory>
#include <vector>

namespace hxui {

class AudioAnalyzer : public QObject {
    Q_OBJECT
    QML_NAMED_ELEMENT(HxAudioAnalyzer)
    Q_PROPERTY(int bandCount READ bandCount WRITE setBandCount NOTIFY configChanged)
    Q_PROPERTY(qreal smoothing READ smoothing WRITE setSmoothing NOTIFY configChanged) // 0 snappy .. 1 smooth
    Q_PROPERTY(int waveformPoints READ waveformPoints WRITE setWaveformPoints NOTIFY configChanged)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(QUrl source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(qreal position READ position WRITE setPosition NOTIFY positionChanged) // ms
    Q_PROPERTY(qreal duration READ duration NOTIFY loadedChanged) // ms
    Q_PROPERTY(bool loaded READ loaded NOTIFY loadedChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadedChanged)
    Q_PROPERTY(QString error READ error NOTIFY loadedChanged)
    Q_PROPERTY(bool playing READ playing WRITE setPlaying NOTIFY playingChanged) // the silent clock
    Q_PROPERTY(bool loop READ loop WRITE setLoop NOTIFY playingChanged)
    Q_PROPERTY(bool multimediaAvailable READ multimediaAvailable CONSTANT)
    Q_PROPERTY(QList<float> bands READ bands NOTIFY frameChanged)
    Q_PROPERTY(QList<float> peaks READ peaks NOTIFY frameChanged)
    Q_PROPERTY(QList<float> waveform READ waveform NOTIFY frameChanged)
    Q_PROPERTY(qreal rms READ rms NOTIFY frameChanged)
    Q_PROPERTY(qreal bass READ bass NOTIFY frameChanged)
    Q_PROPERTY(qreal mid READ mid NOTIFY frameChanged)
    Q_PROPERTY(qreal treble READ treble NOTIFY frameChanged)
    Q_PROPERTY(qreal kick READ kick NOTIFY frameChanged)
    Q_PROPERTY(qreal snare READ snare NOTIFY frameChanged)
    Q_PROPERTY(qreal hihat READ hihat NOTIFY frameChanged)
    Q_PROPERTY(qreal beatPulse READ beatPulse NOTIFY frameChanged)
    Q_PROPERTY(qreal bpm READ bpm NOTIFY frameChanged)
public:
    explicit AudioAnalyzer(QObject *parent = nullptr);
    ~AudioAnalyzer() override;

    int bandCount() const { return bandCount_; }
    void setBandCount(int n);
    qreal smoothing() const { return smoothing_; }
    void setSmoothing(qreal s);
    int waveformPoints() const { return wavePoints_; }
    void setWaveformPoints(int n);
    bool active() const { return active_; }
    void setActive(bool a);
    QUrl source() const { return source_; }
    void setSource(const QUrl &u);
    qreal position() const { return positionMs_; }
    void setPosition(qreal ms);
    qreal duration() const;
    bool loaded() const { return !track_.empty(); }
    bool loading() const { return loading_; }
    QString error() const { return error_; }
    bool playing() const { return playing_; }
    void setPlaying(bool p);
    bool loop() const { return loop_; }
    void setLoop(bool l);
    static bool multimediaAvailable();

    QList<float> bands() const { return bands_; }
    QList<float> peaks() const { return peaks_; }
    QList<float> waveform() const { return wave_; }
    qreal rms() const { return core_.rms(); }
    qreal bass() const { return core_.bass(); }
    qreal mid() const { return core_.mid(); }
    qreal treble() const { return core_.treble(); }
    qreal kick() const { return core_.kick(); }
    qreal snare() const { return core_.snare(); }
    qreal hihat() const { return core_.hihat(); }
    qreal beatPulse() const { return core_.beatPulse(); }
    qreal bpm() const { return core_.bpm(); }

    Q_INVOKABLE QList<float> bandsFor(int n) const;
    // the loaded track's loudness in n buckets (RMS, 0..1, the loudest bucket = 1): WaveformSeekBar's bars;
    // empty until a track is loaded
    Q_INVOKABLE QList<float> trackPeaks(int n) const;
    Q_INVOKABLE void loadDemo();
    Q_INVOKABLE void clear();
    // push API, thread-safe (single producer): interleaved float frames
    void feedPcm(const float *data, int frames, int channels, int sampleRate);
    // format "f32" (interleaved float) or "s16" (interleaved int16)
    Q_INVOKABLE void feedBytes(const QByteArray &pcm, int channels, int sampleRate, const QString &format = QStringLiteral("f32"));
    // Qt Multimedia: taps a QMediaPlayer's decoded audio (QAudioBufferOutput); false when built without it
    Q_INVOKABLE bool attachPlayer(QObject *mediaPlayer);

    // tests: analyse everything pending now instead of on the next tick
    void flush() { tick(); }
    const audio::SpectrumCore &core() const { return core_; }

signals:
    void configChanged();
    void activeChanged();
    void sourceChanged();
    void positionChanged();
    void loadedChanged();
    void playingChanged();
    void frameChanged();
    void beat(qreal strength);
    void onset(const QString &kind, qreal strength);

private:
    void tick();
    void reconfigure();
    void analyseTo(qint64 frameIndex);
    void publish();
    void setTrack(std::vector<float> samples, int rate, const QString &err);
    void updateTimer();
    bool drainRing();

    audio::SpectrumCore core_;
    int bandCount_ = 64, wavePoints_ = 128;
    qreal smoothing_ = 0.5;
    bool active_ = true, playing_ = false, loop_ = true, loading_ = false;
    QUrl source_;
    QString error_;
    qreal positionMs_ = 0;
    std::vector<float> track_;
    int trackRate_ = 44100;
    qint64 lastFrame_ = -1;
    QTimer timer_;
    QElapsedTimer clock_;
    qint64 clockBase_ = 0;
    qreal clockStartMs_ = 0;
    QList<float> bands_, peaks_, wave_;
    int loadSerial_ = 0;

    // push path: SPSC ring of mono samples
    static constexpr size_t kRing = 1 << 17;
    std::unique_ptr<float[]> ring_;
    std::atomic<size_t> head_{0}, tail_{0};
    std::atomic<int> pushRate_{0};
    std::vector<float> window_, pushHist_;
    double pushClock_ = 0;
    int idleTicks_ = 0;
    QObject *tap_ = nullptr;
};

} // namespace hxui
