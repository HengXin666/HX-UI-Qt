#include "spectrum_core.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <numeric>

namespace hxui::audio {

namespace {
constexpr float kPi = 3.14159265358979f;
constexpr float kRange = 32.f; // dB shown between silence and the AGC reference

float median(std::vector<float> v) {
    if (v.empty())
        return 0;
    auto mid = v.begin() + v.size() / 2;
    std::nth_element(v.begin(), mid, v.end());
    return *mid;
}
} // namespace

// ---- FFT ----
Fft::Fft(int n) : n_(n), rev_(n), tw_(n / 2) {
    int bits = 0;
    while ((1 << bits) < n)
        ++bits;
    for (int i = 0; i < n; ++i) {
        int r = 0;
        for (int b = 0; b < bits; ++b)
            r |= ((i >> b) & 1) << (bits - 1 - b);
        rev_[i] = r;
    }
    for (int i = 0; i < n / 2; ++i)
        tw_[i] = std::polar(1.f, -2.f * kPi * i / n);
}

void Fft::transform(std::vector<std::complex<float>> &a) const {
    for (int i = 0; i < n_; ++i)
        if (i < rev_[i])
            std::swap(a[i], a[rev_[i]]);
    for (int len = 2; len <= n_; len <<= 1) {
        const int half = len / 2, step = n_ / len;
        for (int i = 0; i < n_; i += len)
            for (int j = 0; j < half; ++j) {
                const std::complex<float> t = a[i + j + half] * tw_[j * step];
                a[i + j + half] = a[i + j] - t;
                a[i + j] += t;
            }
    }
}

// ---- SpectrumCore ----
SpectrumCore::SpectrumCore() : fft_(2048) { configure(44100, 64); }

void SpectrumCore::configure(int sampleRate, int bands, float fMin, float fMax) {
    sampleRate_ = std::max(8000, sampleRate);
    nBands_ = std::clamp(bands, 4, 256);
    fMin_ = fMin;
    fMax_ = std::min(fMax, sampleRate_ * 0.45f);
    const int n = fft_.size();
    hop_ = std::max(128, int(std::lround(512.0 * sampleRate_ / 44100.0)));
    hann_.resize(n);
    for (int i = 0; i < n; ++i)
        hann_[i] = 0.5f - 0.5f * std::cos(2.f * kPi * i / (n - 1));
    buf_.assign(n, {});
    mag_.assign(n / 2, 0);
    logMag_.assign(n / 2, 0);
    prevLog_.assign(n / 2, 0);
    prevMag_.assign(n / 2, 0);
    edges_.resize(nBands_ + 1);
    tilt_.resize(nBands_);
    for (int b = 0; b <= nBands_; ++b)
        edges_[b] = fMin_ * std::pow(fMax_ / fMin_, float(b) / nBands_);
    for (int b = 0; b < nBands_; ++b) {
        const float centre = std::sqrt(edges_[b] * edges_[b + 1]);
        tilt_[b] = 3.f * std::log2(centre / 1000.f);
    }
    setupGroups();
    reset();
}

void SpectrumCore::setupGroups() {
    const float binHz = float(sampleRate_) / fft_.size();
    auto bin = [&](float hz) { return std::clamp(int(std::lround(hz / binHz)), 1, fft_.size() / 2 - 1); };
    Group &k = groups_[0];
    k.lo[0] = bin(40); k.hi[0] = bin(120); k.lo[1] = k.hi[1] = 0;
    k.k = 3.f; k.minShare = 0.55f; k.refractory = 0.2; k.floor = 0.002f;
    Group &s = groups_[1];
    s.lo[0] = bin(180); s.hi[0] = bin(400); s.lo[1] = bin(2000); s.hi[1] = bin(5000);
    s.k = 2.5f; s.minShare = 0.3f; s.refractory = 0.06; s.floor = 0.0005f;
    Group &h = groups_[2];
    h.lo[0] = bin(6000); h.hi[0] = bin(std::min(12000.f, fMax_)); h.lo[1] = h.hi[1] = 0;
    h.k = 2.f; h.minShare = 0.25f; h.refractory = 0.05; h.floor = 0.02f;
}

void SpectrumCore::reset() {
    bands_.assign(nBands_, 0);
    peaks_.assign(nBands_, 0);
    peakHold_.assign(nBands_, 0);
    peakVel_.assign(nBands_, 0);
    wave_.assign(waveN_, 0);
    agcRef_ = -200.f;
    waveAgc_ = 0.05f;
    rmsAgc_ = 0.02f;
    rms_ = bass_ = mid_ = treble_ = beatPulse_ = bpm_ = bassRaw_ = 0;
    env_[0] = env_[1] = env_[2] = 0;
    for (Group &g : groups_) {
        g.hist.clear();
        g.slowMax = 0;
        g.lastOnset = -1e9;
    }
    kickTimes_.clear();
    pending_.clear();
    havePrev_ = false;
}

std::vector<Onset> SpectrumCore::takeOnsets() {
    std::vector<Onset> out;
    out.swap(pending_);
    return out;
}

std::vector<float> SpectrumCore::bandsFor(int n) const {
    n = std::max(1, n);
    std::vector<float> out(n, 0);
    for (int i = 0; i < n; ++i) {
        const int a = i * nBands_ / n, b = std::max(a + 1, (i + 1) * nBands_ / n);
        for (int j = a; j < b && j < nBands_; ++j)
            out[i] = std::max(out[i], bands_[j]);
    }
    return out;
}

void SpectrumCore::processWindow(const float *w, double time) {
    const int n = fft_.size(), half = n / 2;
    const float dt = float(hop_) / sampleRate_;

    // time domain: rms of the newest hop, the triggered waveform
    double sq = 0;
    float peakAbs = 0;
    for (int i = 0; i < n; ++i)
        peakAbs = std::max(peakAbs, std::fabs(w[i]));
    for (int i = half - hop_ / 2; i < half + hop_ / 2; ++i)
        sq += double(w[i]) * w[i];
    const float rmsNow = float(std::sqrt(sq / hop_));
    rmsAgc_ = std::max(rmsNow, std::max(0.02f, rmsAgc_ * std::exp(-dt / 4.f)));
    rms_ = std::clamp(rmsNow / rmsAgc_, 0.f, 1.f);
    waveAgc_ = std::max(peakAbs, std::max(0.05f, waveAgc_ * std::exp(-dt / 3.f)));
    {
        const int span = n / 2; // show 1024 samples (~23 ms): two or three cycles of a bass note
        int start = n / 4;
        for (int i = n / 8; i < n / 2 - 1; ++i)
            if (w[i] <= 0 && w[i + 1] > 0) { start = i; break; } // rising zero crossing: a steady picture
        if (int(wave_.size()) != waveN_)
            wave_.assign(waveN_, 0);
        for (int p = 0; p < waveN_; ++p) {
            const int a = start + p * span / waveN_, b = start + (p + 1) * span / waveN_;
            float acc = 0;
            for (int i = a; i < b; ++i)
                acc += w[i];
            wave_[p] = std::clamp(acc / std::max(1, b - a) / waveAgc_, -1.f, 1.f);
        }
    }

    // spectrum
    for (int i = 0; i < n; ++i)
        buf_[i] = {w[i] * hann_[i], 0.f};
    fft_.transform(buf_);
    const float norm = 2.f / (n * 0.5f); // a full-scale sine reads ~1
    for (int i = 0; i < half; ++i) {
        mag_[i] = std::abs(buf_[i]) * norm;
        logMag_[i] = std::log1p(100.f * mag_[i]);
    }

    // onsets: flux per group
    for (int g = 0; g < 3; ++g) {
        float part[2] = {0, 0};
        for (int r = 0; r < 2; ++r) {
            const Group &gr = groups_[g];
            if (gr.hi[r] <= 0 || !havePrev_)
                continue;
            for (int i = gr.lo[r]; i <= gr.hi[r]; ++i) // kick, snare: linear magnitude (a hit towers over a swell); hats: log
                part[r] += g < 2 ? std::max(0.f, mag_[i] - prevMag_[i]) : std::max(0.f, logMag_[i] - prevLog_[i]);
            part[r] /= float(gr.hi[r] - gr.lo[r] + 1);
        }
        // snare: the body (150-400 Hz) and the rattle (2-5 kHz) rise together; a hat or a bass note moves only one
        detect(g, groups_[g].hi[1] > 0 ? std::sqrt(part[0] * part[1]) : part[0], time, dt);
    }
    prevLog_ = logMag_;
    prevMag_ = mag_;
    havePrev_ = true;

    // bands
    const float binHz = float(sampleRate_) / n;
    float loudest = -200.f;
    std::vector<float> db(nBands_);
    float bassAcc = 0;
    int bassN = 0;
    for (int b = 0; b < nBands_; ++b) {
        const float lo = edges_[b] / binHz, hi = edges_[b + 1] / binHz;
        float p = 0;
        if (hi - lo < 2.f) { // narrower than two bins: interpolate the power at the band centre
            const float c = std::sqrt(lo * hi);
            const int i = std::clamp(int(c), 0, half - 2);
            const float t = c - i;
            p = (1 - t) * mag_[i] * mag_[i] + t * mag_[i + 1] * mag_[i + 1];
        } else {
            const int a = int(std::ceil(lo)), e = std::min(half - 1, int(std::floor(hi)));
            for (int i = a; i <= e; ++i)
                p += mag_[i] * mag_[i];
            p /= std::max(1, e - a + 1);
        }
        db[b] = 10.f * std::log10(p + 1e-12f) + tilt_[b];
        loudest = std::max(loudest, db[b]);
        const float centre = std::sqrt(edges_[b] * edges_[b + 1]);
        if (centre < 150.f) {
            bassAcc += std::sqrt(p);
            ++bassN;
        }
    }
    bassRaw_ = bassN ? bassAcc / bassN : 0;
    agcRef_ = loudest > agcRef_ ? loudest : std::max(loudest, agcRef_ - 2.f * dt);
    const float ref = std::max(agcRef_, -60.f); // silence stays dark instead of being amplified
    const float release = 1.f - std::exp(-dt / std::max(0.01f, releaseSec_));
    for (int b = 0; b < nBands_; ++b) {
        // a 1.5 power curve keeps the top of the window for the hits: a kick jumps, a held note sits lower
        const float v = std::pow(std::clamp((db[b] - (ref - kRange)) / kRange, 0.f, 1.f), 1.5f);
        float &cur = bands_[b];
        cur += (v - cur) * (v > cur ? 0.75f : release);
        if (cur >= peaks_[b]) {
            peaks_[b] = cur;
            peakHold_[b] = 0.35f;
            peakVel_[b] = 0;
        } else if (peakHold_[b] > 0) {
            peakHold_[b] -= dt;
        } else {
            peakVel_[b] += 2.5f * dt;
            peaks_[b] = std::max(cur, peaks_[b] - peakVel_[b] * dt);
        }
    }
    float acc[3] = {0, 0, 0};
    int cnt[3] = {0, 0, 0};
    for (int b = 0; b < nBands_; ++b) {
        const float centre = std::sqrt(edges_[b] * edges_[b + 1]);
        const int r = centre < 250.f ? 0 : centre < 4000.f ? 1 : 2;
        acc[r] += bands_[b];
        ++cnt[r];
    }
    bass_ = cnt[0] ? acc[0] / cnt[0] : 0;
    mid_ = cnt[1] ? acc[1] / cnt[1] : 0;
    treble_ = cnt[2] ? acc[2] / cnt[2] : 0;

    const float envDecay = std::exp(-dt / 0.15f);
    for (float &e : env_)
        e *= envDecay;
    beatPulse_ *= std::exp(-dt / 0.2f);
    for (const Onset &o : pending_) {
        if (o.time < time - 0.05)
            continue;
        float &e = env_[int(o.kind)];
        e = std::max(e, 0.55f + 0.45f * o.strength);
        if (o.kind == OnsetKind::Kick)
            beatPulse_ = 1.f;
    }
}

void SpectrumCore::detect(int gi, float flux, double time, float dt) {
    Group &g = groups_[gi];
    g.slowMax = std::max(flux, g.slowMax * std::exp(-dt / 3.f));
    g.hist.push_back(flux);
    const size_t window = size_t(std::lround(0.5f / dt)) + 2;
    if (g.hist.size() > window)
        g.hist.erase(g.hist.begin());
    const size_t m = g.hist.size();
    if (m < 4)
        return;
    const float cand = g.hist[m - 2];
    if (!(cand > g.hist[m - 3] && cand >= g.hist[m - 1]))
        return;
    std::vector<float> past(g.hist.begin(), g.hist.end() - 1);
    const float med = median(past);
    std::vector<float> dev(past.size());
    for (size_t i = 0; i < past.size(); ++i)
        dev[i] = std::fabs(past[i] - med);
    const float mad = median(dev);
    const float thr = std::max({med + g.k * mad, g.minShare * g.slowMax, g.floor});
    const double t = time - dt; // the candidate is the previous frame
    if (cand <= thr || t - g.lastOnset < g.refractory)
        return;

    g.lastOnset = t;
    const float strength = std::clamp((cand - thr) / std::max(1e-6f, g.slowMax - thr + 1e-6f), 0.f, 1.f);
    pending_.push_back({OnsetKind(gi), t, strength});
    if (gi == 0) {
        kickTimes_.push_back(t);
        if (kickTimes_.size() > 17)
            kickTimes_.erase(kickTimes_.begin());
        std::vector<float> ioi;
        for (size_t i = 1; i < kickTimes_.size(); ++i) {
            const double d = kickTimes_[i] - kickTimes_[i - 1];
            if (d > 0.25 && d < 1.5)
                ioi.push_back(float(d));
        }
        if (ioi.size() >= 4) {
            float b = 60.f / median(ioi);
            while (b < 80.f) b *= 2.f;
            while (b > 170.f) b /= 2.f;
            bpm_ = std::round(b);
        }
    }
}

// ---- demo track ----
DemoTrack synthDemoTrack(int sr) {
    DemoTrack t;
    t.sampleRate = sr;
    const double beat = 0.5, bar = 2.0, len = 20.0;
    const int total = int(len * sr);
    std::vector<float> out(total, 0.f);
    uint32_t rng = 0x1234567u;
    auto noise = [&] { rng = rng * 1664525u + 1013904223u; return float(int32_t(rng)) / 2147483648.f; };
    auto add = [&](int i, float v) { if (i >= 0 && i < total) out[i] += v; };

    // kicks: 4-on-the-floor in bars 3-10, none in the last half bar before the drop (13-14 s)
    for (double s = 4.0; s < len - 1e-9; s += beat)
        if (!(s >= 13.0 && s < 14.0))
            t.kicks.push_back(s);
    for (double k : t.kicks) {
        const float amp = k >= 14.0 ? 1.0f : 0.85f;
        double ph = 0;
        const int i0 = int(k * sr);
        for (int i = 0; i < int(0.35 * sr); ++i) {
            const double tt = double(i) / sr;
            ph += 2 * M_PI * (45.0 + 110.0 * std::exp(-tt / 0.03)) / sr;
            float v = float(std::sin(ph) * std::exp(-tt / 0.16));
            if (i < int(0.003 * sr))
                v += 0.3f * noise();
            add(i0 + i, amp * 0.8f * v);
        }
    }
    // snares: 2 and 4 from bar 3; the build rolls 8ths (10-12 s) then 16ths (12-14 s)
    auto snare = [&](double s, float amp) {
        t.snares.push_back(s);
        const int i0 = int(s * sr);
        float lp = 0;
        for (int i = 0; i < int(0.2 * sr); ++i) {
            const double tt = double(i) / sr;
            const float n = noise();
            lp += 0.5f * (n - lp);
            const float hp = n - lp;
            const float v = float(0.55 * hp * std::exp(-tt / 0.06) + 0.45 * std::sin(2 * M_PI * 185 * tt) * std::exp(-tt / 0.05));
            add(i0 + i, amp * 0.5f * v);
        }
    };
    for (double s = 4.0; s < 10.0; s += bar) { snare(s + 0.5, 1); snare(s + 1.5, 1); }
    for (double s = 10.0; s < 12.0; s += 0.25) snare(s, 0.35f + 0.3f * float((s - 10.0) / 2.0));
    for (double s = 12.0; s < 14.0; s += 0.125) snare(s, 0.55f + 0.35f * float((s - 12.0) / 2.0));
    for (double s = 14.0; s < len; s += bar) { snare(s + 0.5, 1); snare(s + 1.5, 1); }
    // hi-hats: 8ths from bar 2, 16ths in the drop
    auto hat = [&](double s, float amp, double decay) {
        const int i0 = int(s * sr);
        float lp = 0, lp2 = 0;
        for (int i = 0; i < int(decay * 5 * sr); ++i) {
            const float n = noise();
            lp += 0.6f * (n - lp);
            const float hp = n - lp;
            lp2 += 0.6f * (hp - lp2);
            add(i0 + i, amp * 0.3f * (hp - lp2) * float(std::exp(-double(i) / sr / decay)));
        }
    };
    for (double s = 2.0; s < 14.0; s += 0.25) hat(s, std::fmod(s, 0.5) > 0.1 ? 1.f : 0.6f, std::fmod(s, 0.5) > 0.1 ? 0.045 : 0.02);
    for (double s = 14.0; s < len; s += 0.125) hat(s, std::fmod(s, 0.25) > 0.1 ? 1.f : 0.55f, 0.025);

    // chord roots per bar: Am F C G
    const double roots[4] = {55.0, 43.65, 65.41, 49.0};
    const double chords[4][3] = {{220.0, 261.63, 329.63}, {174.61, 220.0, 261.63}, {261.63, 329.63, 392.0}, {196.0, 246.94, 293.66}};
    double bph = 0, pph[3][2] = {{0, 0}, {0, 0}, {0, 0}};
    float padLp = 0, bassLp = 0;
    for (int i = 0; i < total; ++i) {
        const double tt = double(i) / sr;
        const int chord = int(tt / bar) % 4;
        // pad: detuned saws through a one-pole low-pass that opens over the build and in the drop
        float pad = 0;
        for (int v = 0; v < 3; ++v)
            for (int d = 0; d < 2; ++d) {
                pph[v][d] += chords[chord][v] * (d ? 1.004 : 0.996) / sr;
                pph[v][d] -= std::floor(pph[v][d]);
                pad += float(2 * pph[v][d] - 1);
            }
        const double open = tt < 10 ? 0.02 : tt < 14 ? 0.02 + 0.1 * (tt - 10) / 4 : 0.12;
        padLp += float(open) * (pad - padLp);
        const float padGain = float(tt < 4 ? 0.05 * std::min(1.0, tt / 2) : tt < 14 ? 0.06 : 0.08);
        out[i] += padGain * padLp;
        // bass: a sustained saw on the chord root from bar 3, ducked by each kick (the side-chain pump)
        if (tt >= 4.0) {
            bph += roots[chord] / sr;
            bph -= std::floor(bph);
            const float saw = float(2 * bph - 1);
            bassLp += 0.04f * (saw - bassLp);
            const double sinceBeat = std::fmod(tt - 4.0, beat);
            const bool kickOn = !(tt >= 13.0 && tt < 14.0);
            const float duck = kickOn ? float(1 - std::exp(-sinceBeat / 0.09)) : 1.f;
            out[i] += (tt >= 14 ? 0.5f : 0.35f) * duck * bassLp;
        }
        // riser over the build
        if (tt >= 10.0 && tt < 14.0)
            out[i] += 0.06f * float((tt - 10) / 4) * noise();
    }
    float mx = 0;
    for (float v : out)
        mx = std::max(mx, std::fabs(v));
    const float g = mx > 0 ? 0.89f / mx : 1.f;
    for (float &v : out)
        v *= g;
    t.samples = std::move(out);
    return t;
}

} // namespace hxui::audio
