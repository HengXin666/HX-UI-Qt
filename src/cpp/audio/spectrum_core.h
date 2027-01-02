// SpectrumCore: the analysis behind HxAudioAnalyzer, plain C++ (no Qt) so tests drive it frame by frame.
// One frame = a Hann-windowed 2048-point FFT every `hop` samples (512 at 44.1 kHz: ~86 frames/s). From each frame:
//  - bands: N log-spaced bands (fMin..fMax), power averaged per band, dB with a +3 dB/octave tilt (music falls off
//    about that fast, so the treble does not sit flat), mapped through a slow AGC (fast rise, ~2 dB/s fall) onto a
//    32 dB window (1.5 power curve), then fast attack / `release` smoothing; peaks hold 0.35 s and fall with gravity.
//  - onsets: spectral flux (half-wave rectified rise of log-compressed magnitude) per group: kick 40-120 Hz,
//    snare 150-400 Hz + 2-5 kHz, hi-hat 6-12 kHz. A frame is an onset when its flux is a local maximum above an
//    adaptive threshold: median + k * MAD of the last ~0.5 s, and at least a share of the group's slow peak flux.
//    Each onset sets the group's envelope (kick / snare / hihat, 0..1, decays in ~0.15 s); kicks drive `beat`.
//  - rms, bass / mid / treble (means of the smoothed bands), a zero-crossing-triggered waveform, a bpm estimate
//    from the median kick interval.
#pragma once

#include <complex>
#include <vector>

namespace hxui::audio {

// In-place radix-2 FFT of a power-of-two size, twiddles and bit reversal precomputed.
class Fft {
public:
    explicit Fft(int n = 2048);
    int size() const { return n_; }
    void transform(std::vector<std::complex<float>> &data) const;

private:
    int n_;
    std::vector<int> rev_;
    std::vector<std::complex<float>> tw_;
};

enum class OnsetKind { Kick = 0, Snare = 1, HiHat = 2 };

struct Onset {
    OnsetKind kind;
    double time; // seconds, on the analysed clock (the frame's window centre)
    float strength; // flux over threshold, 0..1
};

class SpectrumCore {
public:
    SpectrumCore();
    void configure(int sampleRate, int bands, float fMin = 35.f, float fMax = 16000.f);
    void setRelease(float seconds) { releaseSec_ = seconds; }
    void setWaveformPoints(int n) { waveN_ = n < 16 ? 16 : n > 1024 ? 1024 : n; }
    void reset(); // forget history (after a seek): envelopes, AGC and onset history start again

    int fftSize() const { return fft_.size(); }
    int hop() const { return hop_; }
    int sampleRate() const { return sampleRate_; }

    // Analyse one frame: `window` holds fftSize() mono samples, `time` is its centre in seconds.
    void processWindow(const float *window, double time);

    const std::vector<float> &bands() const { return bands_; }
    const std::vector<float> &peaks() const { return peaks_; }
    const std::vector<float> &waveform() const { return wave_; }
    std::vector<float> bandsFor(int n) const; // the bands regrouped into n (max of each group)
    float rms() const { return rms_; }
    float bass() const { return bass_; }
    float mid() const { return mid_; }
    float treble() const { return treble_; }
    float kick() const { return env_[0]; }
    float snare() const { return env_[1]; }
    float hihat() const { return env_[2]; }
    float beatPulse() const { return beatPulse_; }
    float bpm() const { return bpm_; }
    float bassRaw() const { return bassRaw_; } // unsmoothed mean band energy 35-150 Hz, for tests
    std::vector<Onset> takeOnsets();

private:
    struct Group {
        int lo[2] = {0, 0}, hi[2] = {0, 0}; // bin ranges (up to two)
        float k = 2.f; // MAD multiplier
        float minShare = 0.2f; // of the slow peak flux
        double refractory = 0.1;
        float floor = 0.02f; // flux below this is never an onset (silence)
        std::vector<float> hist; // flux history, newest last
        float slowMax = 0.f;
        double lastOnset = -1e9;
    };
    void setupGroups();
    void detect(int g, float flux, double time, float dt);

    Fft fft_;
    int sampleRate_ = 44100, hop_ = 512, nBands_ = 64;
    float fMin_ = 35.f, fMax_ = 16000.f, releaseSec_ = 0.12f;
    int waveN_ = 128;
    std::vector<float> hann_, edges_, tilt_;
    std::vector<std::complex<float>> buf_;
    std::vector<float> mag_, logMag_, prevLog_, prevMag_;
    std::vector<float> bands_, peaks_, peakHold_, peakVel_, wave_;
    float agcRef_ = -200.f, waveAgc_ = 0.05f, rmsAgc_ = 0.02f;
    float rms_ = 0, bass_ = 0, mid_ = 0, treble_ = 0, beatPulse_ = 0, bpm_ = 0, bassRaw_ = 0;
    float env_[3] = {0, 0, 0};
    Group groups_[3];
    std::vector<double> kickTimes_;
    std::vector<Onset> pending_;
    bool havePrev_ = false;
};

// The gallery's test track, synthesised (no file in the repo, no licence): 120 BPM, 20 s. Bars 1-2 intro (pad, hats
// from bar 2), 3-5 groove (four-on-the-floor kick, snare on 2 and 4, 8th hats, side-chained bass, pad), 6-7 build
// (snare roll 8ths then 16ths, noise riser, kick stops for the last half bar), 8-10 drop (16th hats, louder bass).
struct DemoTrack {
    int sampleRate = 44100;
    std::vector<float> samples; // mono, -1..1
    std::vector<double> kicks, snares; // the hit times in seconds
};
DemoTrack synthDemoTrack(int sampleRate = 44100);

} // namespace hxui::audio
