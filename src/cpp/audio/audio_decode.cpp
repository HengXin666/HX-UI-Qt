#include "audio_decode.h"

#if defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wsign-compare"
#endif
#define DR_WAV_IMPLEMENTATION
#include "dr_wav.h"
#define DR_MP3_IMPLEMENTATION
#include "dr_mp3.h"
#define DR_FLAC_IMPLEMENTATION
#include "dr_flac.h"
#if defined(__GNUC__)
#pragma GCC diagnostic pop
#endif

#include <algorithm>
#include <cctype>

namespace hxui::audio {

namespace {
void toMono(const float *in, drflac_uint64 frames, unsigned channels, std::vector<float> &out) {
    out.resize(size_t(frames));
    for (drflac_uint64 f = 0; f < frames; ++f) {
        float acc = 0;
        for (unsigned c = 0; c < channels; ++c)
            acc += in[f * channels + c];
        out[size_t(f)] = acc / float(std::max(1u, channels));
    }
}
std::string lowerExt(const std::string &path) {
    const auto dot = path.find_last_of('.');
    std::string ext = dot == std::string::npos ? std::string() : path.substr(dot + 1);
    std::transform(ext.begin(), ext.end(), ext.begin(), [](unsigned char c) { return char(std::tolower(c)); });
    return ext;
}
} // namespace

Decoded decodeFile(const std::string &path) {
    Decoded d;
    unsigned channels = 0, rate = 0;
    drwav_uint64 frames = 0;
    float *pcm = nullptr;
    const std::string ext = lowerExt(path);
    if (ext == "mp3") {
        drmp3_config cfg{};
        pcm = drmp3_open_file_and_read_pcm_frames_f32(path.c_str(), &cfg, &frames, nullptr);
        channels = cfg.channels;
        rate = cfg.sampleRate;
        if (pcm) { toMono(pcm, frames, channels, d.samples); drmp3_free(pcm, nullptr); }
    } else if (ext == "flac") {
        pcm = drflac_open_file_and_read_pcm_frames_f32(path.c_str(), &channels, &rate, &frames, nullptr);
        if (pcm) { toMono(pcm, frames, channels, d.samples); drflac_free(pcm, nullptr); }
    } else {
        pcm = drwav_open_file_and_read_pcm_frames_f32(path.c_str(), &channels, &rate, &frames, nullptr);
        if (pcm) { toMono(pcm, frames, channels, d.samples); drwav_free(pcm, nullptr); }
    }
    if (!pcm || rate == 0)
        d.error = "cannot decode " + path + " (WAV, MP3 or FLAC)";
    d.sampleRate = int(rate);
    return d;
}

bool writeWav16(const std::string &path, const std::vector<float> &mono, int sampleRate) {
    drwav_data_format fmt{};
    fmt.container = drwav_container_riff;
    fmt.format = DR_WAVE_FORMAT_PCM;
    fmt.channels = 1;
    fmt.sampleRate = drwav_uint32(sampleRate);
    fmt.bitsPerSample = 16;
    drwav wav;
    if (!drwav_init_file_write(&wav, path.c_str(), &fmt, nullptr))
        return false;
    std::vector<drwav_int16> s(mono.size());
    for (size_t i = 0; i < mono.size(); ++i)
        s[i] = drwav_int16(std::clamp(mono[i], -1.f, 1.f) * 32767.f);
    const bool ok = drwav_write_pcm_frames(&wav, s.size(), s.data()) == s.size();
    drwav_uninit(&wav);
    return ok;
}

} // namespace hxui::audio
