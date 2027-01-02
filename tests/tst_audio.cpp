// HxAudioAnalyzer reacts to the music: on the synthesised 120 BPM track, kick onsets land within +-30 ms of the
// known kick times (precision and recall >= 0.9), the bass band peaks on the kicks, the drop's spectrum differs from
// the quiet intro; WAV decoding through dr_wav and the push path agree with the file path; CircularSpectrum and
// SpectrumBars render and change between a kick and the gap after it. HXUI_AUDIO_FRAMES_DIR=D writes 24 frames
// across two beats to D (the evidence strip).
#include <HxUi/HxUi.h>
#include <audio/audio_decode.h>
#include <audio/audioanalyzer.h>
#include <audio/spectrum_core.h>
#include <audio/spectrumitem.h>

#include <QDir>
#include <QImage>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTemporaryDir>
#include <QSignalSpy>
#include <QTest>

#include <cmath>
#include <functional>

using namespace hxui;
using namespace hxui::audio;

namespace {
struct Run {
    std::vector<Onset> onsets;
    std::vector<double> times;
    std::vector<float> bassRaw;
    std::vector<std::vector<float>> bands;
};
Run analyse(const DemoTrack &t) {
    SpectrumCore c;
    c.configure(t.sampleRate, 64);
    const int n = c.fftSize(), hop = c.hop();
    std::vector<float> w(n);
    Run r;
    for (long k = 0; k * hop <= long(t.samples.size()); ++k) {
        const long centre = k * hop;
        for (int i = 0; i < n; ++i) {
            const long j = centre - n / 2 + i;
            w[i] = j >= 0 && j < long(t.samples.size()) ? t.samples[size_t(j)] : 0.f;
        }
        c.processWindow(w.data(), double(centre) / t.sampleRate);
        for (const Onset &o : c.takeOnsets())
            r.onsets.push_back(o);
        r.times.push_back(double(centre) / t.sampleRate);
        r.bassRaw.push_back(c.bassRaw());
        r.bands.push_back(c.bands());
    }
    return r;
}
struct Score {
    int tp = 0, detected = 0, reference = 0;
    double meanErrMs = 0;
    double precision() const { return detected ? double(tp) / detected : 0; }
    double recall() const { return reference ? double(tp) / reference : 0; }
};
Score score(const std::vector<double> &det, const std::vector<double> &ref, double tol) {
    Score s;
    s.detected = int(det.size());
    s.reference = int(ref.size());
    std::vector<bool> used(ref.size());
    double err = 0;
    for (double d : det)
        for (size_t i = 0; i < ref.size(); ++i)
            if (!used[i] && std::fabs(d - ref[i]) <= tol) {
                used[i] = true;
                ++s.tp;
                err += std::fabs(d - ref[i]);
                break;
            }
    s.meanErrMs = s.tp ? 1000 * err / s.tp : 0;
    return s;
}
std::vector<double> kinds(const std::vector<Onset> &o, OnsetKind k) {
    std::vector<double> out;
    for (const Onset &x : o)
        if (x.kind == k)
            out.push_back(x.time);
    return out;
}
} // namespace

class TestAudio : public QObject {
    Q_OBJECT
    DemoTrack track_ = synthDemoTrack(44100);
    Run run_ = analyse(track_);

private slots:
    void fftFindsASine() {
        Fft f(1024);
        std::vector<std::complex<float>> d(1024);
        for (int i = 0; i < 1024; ++i)
            d[i] = {float(std::sin(2 * M_PI * 50 * i / 1024.0)), 0.f};
        f.transform(d);
        int best = 0;
        for (int i = 1; i < 512; ++i)
            if (std::abs(d[i]) > std::abs(d[best]))
                best = i;
        QCOMPARE(best, 50);
    }

    void kickOnsetsMatchTheBeat() {
        const Score k = score(kinds(run_.onsets, OnsetKind::Kick), track_.kicks, 0.030);
        const Score s = score(kinds(run_.onsets, OnsetKind::Snare), track_.snares, 0.030);
        qInfo("kick: %d/%d detected, %d true, precision %.3f recall %.3f, mean |error| %.1f ms", k.detected, k.reference,
              k.tp, k.precision(), k.recall(), k.meanErrMs);
        qInfo("snare (info): %d/%d detected, precision %.3f recall %.3f", s.detected, s.reference, s.precision(), s.recall());
        QVERIFY(k.precision() >= 0.9);
        QVERIFY(k.recall() >= 0.9);
        QVERIFY(s.recall() >= 0.8);
    }

    void bassPeaksOnKicks() {
        double onKick = 0, between = 0;
        int a = 0, b = 0;
        for (size_t i = 0; i < run_.times.size(); ++i) {
            const double t = run_.times[i];
            for (double k : track_.kicks) {
                const double d = t - k;
                if (d >= 0 && d < 0.06) { onKick += run_.bassRaw[i]; ++a; }
                else if (d >= 0.3 && d < 0.45) { between += run_.bassRaw[i]; ++b; }
            }
        }
        onKick /= std::max(1, a);
        between /= std::max(1, b);
        qInfo("bass energy: %.4f in the 60 ms after a kick, %.4f late in the beat (x%.1f)", onKick, between, onKick / between);
        QVERIFY(onKick > 1.5 * between);
    }

    void dropDiffersFromIntro() {
        auto at = [&](double s) { return run_.bands[size_t(std::lround(s * 44100 / 512))]; };
        const auto intro = at(2.2), drop = at(16.02);
        double diff = 0, introLow = 0, dropLow = 0;
        for (size_t i = 0; i < intro.size(); ++i)
            diff += std::fabs(intro[i] - drop[i]);
        for (size_t i = 0; i < 12; ++i) { introLow += intro[i]; dropLow += drop[i]; }
        qInfo("mean |band difference| intro vs drop: %.3f; low bands %.2f -> %.2f", diff / intro.size(), introLow / 12, dropLow / 12);
        QVERIFY(diff / intro.size() > 0.15);
        QVERIFY(dropLow > introLow + 2.0);
        QVERIFY(std::abs(SpectrumCore().bpm()) < 1e-6);
    }

    void bpmEstimate() {
        AudioAnalyzer an;
        QSignalSpy loaded(&an, &AudioAnalyzer::loadedChanged);
        an.loadDemo();
        QVERIFY(QTest::qWaitFor([&] { return an.loaded(); }, 5000));
        QCOMPARE(an.duration(), 20000.0);
        QSignalSpy beats(&an, &AudioAnalyzer::beat);
        for (int ms = 4000; ms <= 12000; ms += 16)
            an.setPosition(ms);
        QVERIFY(beats.count() >= 14);
        QCOMPARE(qRound(an.bpm()), 120);
        QCOMPARE(an.bands().size(), 64);
        an.setBandCount(24);
        QCOMPARE(an.bands().size(), 24);
        QCOMPARE(an.bandsFor(5).size(), 5);
    }

    void wavDecodeAndPushPath() {
        QTemporaryDir dir;
        const QString path = dir.filePath(QStringLiteral("demo.wav"));
        QVERIFY(writeWav16(path.toStdString(), track_.samples, track_.sampleRate));
        const Decoded d = decodeFile(path.toStdString());
        QVERIFY2(d.error.empty(), d.error.c_str());
        QCOMPARE(d.sampleRate, 44100);
        QCOMPARE(d.samples.size(), track_.samples.size());
        AudioAnalyzer an;
        an.setSource(QUrl::fromLocalFile(path));
        QVERIFY(QTest::qWaitFor([&] { return an.loaded(); }, 5000));
        QVERIFY(an.error().isEmpty());
        // push: the drop in 10 ms chunks, as a player's decoder would
        AudioAnalyzer live;
        QSignalSpy beats(&live, &AudioAnalyzer::beat);
        const int from = 14 * 44100, to = 20 * 44100, chunk = 441;
        for (int i = from; i + chunk <= to; i += chunk) {
            live.feedPcm(track_.samples.data() + i, chunk, 1, 44100);
            live.flush();
        }
        qInfo("push path: %d beats over the 6 s drop (12 kicks)", int(beats.count()));
        QVERIFY(beats.count() >= 11 && beats.count() <= 13);
        QVERIFY(live.rms() > 0);
    }

    void visualisersRenderAndReact() {
        QQmlEngine engine;
        QQmlComponent c(&engine);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 640; height: 300; visible: true; color: Theme.background
                property alias an: an
                HxAudioAnalyzer { id: an }
                CircularSpectrum { x: 10; y: 10; width: 280; height: 280; analyzer: an; spin: false }
                Column {
                    x: 310; y: 20; spacing: 12
                    SpectrumBars { width: 310; height: 150; analyzer: an }
                    Oscilloscope { width: 310; height: 60; analyzer: an }
                    LevelBars { analyzer: an; bars: 14; barWidth: 3; maxHeight: 24 }
                }
            })",
                  QUrl());
        if (!c.isReady())
            qWarning() << c.errors();
        QScopedPointer<QObject> obj(c.create());
        QVERIFY2(obj, qPrintable(c.errorString()));
        auto *win = qobject_cast<QQuickWindow *>(obj.data());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        auto *an = qobject_cast<AudioAnalyzer *>(obj->property("an").value<QObject *>());
        QVERIFY(an);
        an->loadDemo();
        QVERIFY(QTest::qWaitFor([&] { return an->loaded(); }, 5000));
        const QString out = qEnvironmentVariable("HXUI_AUDIO_FRAMES_DIR");
        if (!out.isEmpty())
            QDir().mkpath(out);
        QImage onKick, gap;
        for (int f = 0; f < 24; ++f) { // two beats of the drop, 16 s .. 17 s, ~42 ms apart
            an->setPosition(16000 + f * 1000.0 / 24);
            QTest::qWait(30);
            const QImage img = win->grabWindow();
            if (f == 1) onKick = img;
            if (f == 9) gap = img;
            if (!out.isEmpty())
                img.save(QDir(out).filePath(QStringLiteral("frame-%1.png").arg(f, 2, 10, QLatin1Char('0'))));
        }
        QVERIFY(!onKick.isNull() && !gap.isNull());
        int changed = 0;
        for (int y = 0; y < onKick.height(); y += 2)
            for (int x = 0; x < onKick.width(); x += 2)
                if (onKick.pixel(x, y) != gap.pixel(x, y))
                    ++changed;
        qInfo("pixels changed between a kick and the gap after it: %d", changed);
        QVERIFY(changed > 500);
        std::function<SpectrumItem *(QQuickItem *)> find = [&](QQuickItem *it) -> SpectrumItem * {
            if (auto *s = qobject_cast<SpectrumItem *>(it))
                return s;
            for (QQuickItem *c : it->childItems())
                if (SpectrumItem *s = find(c))
                    return s;
            return nullptr;
        };
        auto *item = find(win->contentItem());
        QVERIFY(item);
        QVERIFY(!item->triangles().isEmpty());
    }
};

QTEST_MAIN(TestAudio)
#include "tst_audio.moc"
