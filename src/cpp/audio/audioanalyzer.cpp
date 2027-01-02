#include "audioanalyzer.h"

#include "audio_decode.h"

#include <QCoreApplication>
#include <QPointer>
#include <QThread>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <thread>

#ifdef HXUI_HAS_MULTIMEDIA
#include <QAudioBuffer>
#include <QAudioBufferOutput>
#include <QAudioFormat>
#include <QMediaPlayer>
#endif

namespace hxui {

AudioAnalyzer::AudioAnalyzer(QObject *parent) : QObject(parent), ring_(new float[kRing]) {
    timer_.setTimerType(Qt::PreciseTimer);
    timer_.setInterval(16);
    connect(&timer_, &QTimer::timeout, this, &AudioAnalyzer::tick);
    reconfigure();
}

AudioAnalyzer::~AudioAnalyzer() { ++loadSerial_; }

bool AudioAnalyzer::multimediaAvailable() {
#ifdef HXUI_HAS_MULTIMEDIA
    return true;
#else
    return false;
#endif
}

void AudioAnalyzer::reconfigure() {
    const int rate = track_.empty() ? (pushRate_.load() ? pushRate_.load() : 44100) : trackRate_;
    core_.configure(rate, bandCount_);
    core_.setRelease(float(0.03 + 0.22 * smoothing_)); // 30 ms .. 250 ms
    core_.setWaveformPoints(wavePoints_);
    core_.reset();
    lastFrame_ = -1;
    pushHist_.clear();
    pushClock_ = 0;
    if (!track_.empty())
        analyseTo(qint64(std::llround(positionMs_ / 1000.0 * trackRate_ / core_.hop())));
    publish();
}

void AudioAnalyzer::setBandCount(int n) {
    n = std::clamp(n, 8, 256);
    if (n == bandCount_)
        return;
    bandCount_ = n;
    reconfigure();
    emit configChanged();
}

void AudioAnalyzer::setSmoothing(qreal s) {
    s = std::clamp(s, 0.0, 1.0);
    if (qFuzzyCompare(s + 1, smoothing_ + 1))
        return;
    smoothing_ = s;
    core_.setRelease(float(0.03 + 0.22 * smoothing_));
    emit configChanged();
}

void AudioAnalyzer::setWaveformPoints(int n) {
    n = std::clamp(n, 16, 1024);
    if (n == wavePoints_)
        return;
    wavePoints_ = n;
    core_.setWaveformPoints(n);
    emit configChanged();
}

void AudioAnalyzer::setActive(bool a) {
    if (a == active_)
        return;
    active_ = a;
    if (active_ && !track_.empty()) {
        lastFrame_ = -1; // catch up where the clock is now
        analyseTo(qint64(std::llround(positionMs_ / 1000.0 * trackRate_ / core_.hop())));
        publish();
    }
    updateTimer();
    emit activeChanged();
}

void AudioAnalyzer::setSource(const QUrl &u) {
    if (u == source_)
        return;
    source_ = u;
    emit sourceChanged();
    if (u.isEmpty()) {
        clear();
        return;
    }
    const std::string path = (u.isLocalFile() ? u.toLocalFile() : u.toString()).toStdString();
    loading_ = true;
    emit loadedChanged();
    const int serial = ++loadSerial_;
    QPointer<AudioAnalyzer> self(this);
    std::thread([self, serial, path] {
        audio::Decoded d = audio::decodeFile(path);
        QMetaObject::invokeMethod(qApp, [self, serial, d = std::move(d)]() mutable {
            if (self && self->loadSerial_ == serial)
                self->setTrack(std::move(d.samples), d.sampleRate, QString::fromStdString(d.error));
        }, Qt::QueuedConnection);
    }).detach();
}

void AudioAnalyzer::loadDemo() {
    const int serial = ++loadSerial_;
    loading_ = true;
    emit loadedChanged();
    QPointer<AudioAnalyzer> self(this);
    std::thread([self, serial] {
        audio::DemoTrack t = audio::synthDemoTrack(44100);
        QMetaObject::invokeMethod(qApp, [self, serial, t = std::move(t)]() mutable {
            if (self && self->loadSerial_ == serial)
                self->setTrack(std::move(t.samples), t.sampleRate, QString());
        }, Qt::QueuedConnection);
    }).detach();
}

void AudioAnalyzer::clear() {
    ++loadSerial_;
    track_.clear();
    loading_ = false;
    error_.clear();
    setPlaying(false);
    reconfigure();
    emit loadedChanged();
}

void AudioAnalyzer::setTrack(std::vector<float> samples, int rate, const QString &err) {
    track_ = std::move(samples);
    trackRate_ = rate > 0 ? rate : 44100;
    loading_ = false;
    error_ = err;
    if (positionMs_ > duration())
        positionMs_ = 0;
    reconfigure();
    clockStartMs_ = positionMs_;
    clock_.restart();
    updateTimer();
    emit loadedChanged();
}

qreal AudioAnalyzer::duration() const { return track_.empty() ? 0 : 1000.0 * double(track_.size()) / trackRate_; }

void AudioAnalyzer::setPosition(qreal ms) {
    ms = std::max<qreal>(0, ms);
    if (qFuzzyCompare(ms + 1, positionMs_ + 1))
        return;
    positionMs_ = ms;
    if (playing_) {
        clockStartMs_ = ms;
        clock_.restart();
    }
    if (active_ && !track_.empty()) {
        analyseTo(qint64(std::llround(ms / 1000.0 * trackRate_ / core_.hop())));
        publish();
    }
    emit positionChanged();
}

void AudioAnalyzer::setPlaying(bool p) {
    if (p == playing_)
        return;
    playing_ = p;
    clockStartMs_ = positionMs_;
    clock_.restart();
    updateTimer();
    emit playingChanged();
}

void AudioAnalyzer::setLoop(bool l) {
    if (l == loop_)
        return;
    loop_ = l;
    emit playingChanged();
}

void AudioAnalyzer::updateTimer() {
    const bool push = head_.load() != tail_.load() || idleTicks_ < 30;
    const bool run = active_ && ((playing_ && !track_.empty()) || (track_.empty() && pushRate_.load() && push));
    if (run && !timer_.isActive())
        timer_.start();
    else if (!run)
        timer_.stop();
}

void AudioAnalyzer::analyseTo(qint64 k) {
    const int n = core_.fftSize(), hop = core_.hop();
    if (lastFrame_ < 0 || k < lastFrame_ || k - lastFrame_ > 120) {
        core_.reset(); // a seek: warm the history up over the last ~0.3 s
        lastFrame_ = std::max<qint64>(-1, k - 26);
    }
    if (window_.size() != size_t(n))
        window_.resize(n);
    const qint64 total = qint64(track_.size());
    for (qint64 f = lastFrame_ + 1; f <= k; ++f) {
        const qint64 start = f * hop - n / 2; // the frame's window is centred on its time: no visual lag
        for (int i = 0; i < n; ++i) {
            const qint64 j = start + i;
            window_[i] = j >= 0 && j < total ? track_[size_t(j)] : 0.f;
        }
        core_.processWindow(window_.data(), double(f) * hop / trackRate_);
    }
    lastFrame_ = std::max(lastFrame_, k);
}

bool AudioAnalyzer::drainRing() {
    const int rate = pushRate_.load();
    if (!rate)
        return false;
    if (rate != core_.sampleRate())
        reconfigure();
    size_t t = tail_.load(std::memory_order_relaxed);
    const size_t h = head_.load(std::memory_order_acquire);
    if (t == h)
        return false;
    while (t != h) {
        pushHist_.push_back(ring_[t]);
        t = (t + 1) & (kRing - 1);
    }
    tail_.store(t, std::memory_order_release);
    const int n = core_.fftSize(), hop = core_.hop();
    bool any = false;
    while (int(pushHist_.size()) >= n) {
        // live input: the window ends now (half a window of latency); the clock counts analysed samples
        core_.processWindow(pushHist_.data(), pushClock_ + 0.5 * n / rate);
        pushClock_ += double(hop) / rate;
        pushHist_.erase(pushHist_.begin(), pushHist_.begin() + hop);
        any = true;
    }
    return any;
}

void AudioAnalyzer::tick() {
    if (!active_)
        return;
    bool changed = false;
    if (!track_.empty()) {
        if (playing_) {
            qreal pos = clockStartMs_ + clock_.elapsed();
            const qreal dur = duration();
            if (pos >= dur) {
                if (loop_) {
                    pos = std::fmod(pos, dur);
                    clockStartMs_ = pos;
                    clock_.restart();
                } else {
                    pos = dur;
                    setPlaying(false);
                }
            }
            positionMs_ = pos;
            emit positionChanged();
            analyseTo(qint64(std::llround(pos / 1000.0 * trackRate_ / core_.hop())));
            changed = true;
        }
    } else {
        changed = drainRing();
        idleTicks_ = changed ? 0 : idleTicks_ + 1;
        updateTimer();
    }
    if (changed)
        publish();
}

void AudioAnalyzer::publish() {
    auto toList = [](const std::vector<float> &v) { return QList<float>(v.begin(), v.end()); };
    bands_ = toList(core_.bands());
    peaks_ = toList(core_.peaks());
    wave_ = toList(core_.waveform());
    for (const audio::Onset &o : core_.takeOnsets()) {
        static const char *names[] = {"kick", "snare", "hihat"};
        emit onset(QString::fromLatin1(names[int(o.kind)]), o.strength);
        if (o.kind == audio::OnsetKind::Kick)
            emit beat(o.strength);
    }
    emit frameChanged();
}

QList<float> AudioAnalyzer::bandsFor(int n) const {
    const std::vector<float> v = core_.bandsFor(n);
    return QList<float>(v.begin(), v.end());
}

void AudioAnalyzer::feedPcm(const float *data, int frames, int channels, int sampleRate) {
    if (!data || frames <= 0 || channels <= 0 || sampleRate <= 0)
        return;
    pushRate_.store(sampleRate);
    size_t h = head_.load(std::memory_order_relaxed);
    const size_t t = tail_.load(std::memory_order_acquire);
    for (int f = 0; f < frames; ++f) {
        const size_t next = (h + 1) & (kRing - 1);
        if (next == t)
            break; // full: the GUI thread is behind; drop the rest rather than block the decoder
        float acc = 0;
        for (int c = 0; c < channels; ++c)
            acc += data[f * channels + c];
        ring_[h] = acc / channels;
        h = next;
    }
    head_.store(h, std::memory_order_release);
    if (QThread::currentThread() == thread()) {
        idleTicks_ = 0;
        updateTimer();
    } else {
        QMetaObject::invokeMethod(this, [this] { idleTicks_ = 0; updateTimer(); }, Qt::QueuedConnection);
    }
}

void AudioAnalyzer::feedBytes(const QByteArray &pcm, int channels, int sampleRate, const QString &format) {
    if (channels <= 0)
        return;
    if (format == QLatin1String("s16")) {
        const int frames = int(pcm.size() / 2 / channels);
        std::vector<float> f(size_t(frames) * channels);
        const auto *s = reinterpret_cast<const qint16 *>(pcm.constData());
        for (size_t i = 0; i < f.size(); ++i)
            f[i] = s[i] / 32768.f;
        feedPcm(f.data(), frames, channels, sampleRate);
    } else {
        feedPcm(reinterpret_cast<const float *>(pcm.constData()), int(pcm.size() / 4 / channels), channels, sampleRate);
    }
}

bool AudioAnalyzer::attachPlayer(QObject *mediaPlayer) {
#ifdef HXUI_HAS_MULTIMEDIA
    auto *player = qobject_cast<QMediaPlayer *>(mediaPlayer);
    if (!player)
        return false;
    delete tap_;
    QAudioFormat fmt;
    fmt.setSampleFormat(QAudioFormat::Float);
    fmt.setChannelCount(2);
    fmt.setSampleRate(48000);
    auto *out = new QAudioBufferOutput(fmt, this);
    tap_ = out;
    connect(out, &QAudioBufferOutput::audioBufferReceived, this, [this](const QAudioBuffer &b) {
        const QAudioFormat f = b.format();
        if (f.sampleFormat() == QAudioFormat::Float)
            feedPcm(b.constData<float>(), int(b.frameCount()), f.channelCount(), f.sampleRate());
        else if (f.sampleFormat() == QAudioFormat::Int16)
            feedBytes(QByteArray(b.constData<char>(), int(b.byteCount())), f.channelCount(), f.sampleRate(), QStringLiteral("s16"));
    });
    player->setAudioBufferOutput(out);
    return true;
#else
    Q_UNUSED(mediaPlayer);
    return false;
#endif
}

} // namespace hxui

QList<float> hxui::AudioAnalyzer::trackPeaks(int n) const {
    QList<float> out;
    if (track_.empty() || n <= 0)
        return out;
    out.resize(n);
    const size_t len = track_.size();
    float top = 0;
    for (int i = 0; i < n; ++i) {
        const size_t a = len * size_t(i) / size_t(n), b = std::max(a + 1, len * size_t(i + 1) / size_t(n));
        double sum = 0;
        const size_t stride = std::max<size_t>(1, (b - a) / 2048); // a few thousand samples per bucket is plenty
        size_t k = 0;
        for (size_t j = a; j < b && j < len; j += stride, ++k)
            sum += double(track_[j]) * track_[j];
        out[i] = float(std::sqrt(sum / std::max<size_t>(1, k)));
        top = std::max(top, out[i]);
    }
    if (top > 0)
        for (float &v : out)
            v /= top;
    return out;
}
