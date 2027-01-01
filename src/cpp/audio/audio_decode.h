// Decode a WAV / MP3 / FLAC file to mono float with the bundled dr_libs (third_party/dr_libs, public domain / MIT-0).
#pragma once

#include <string>
#include <vector>

namespace hxui::audio {

struct Decoded {
    int sampleRate = 0;
    std::vector<float> samples; // mono, -1..1
    std::string error;
};

Decoded decodeFile(const std::string &path);
// 16-bit mono WAV (tests and tools write the demo track with it)
bool writeWav16(const std::string &path, const std::vector<float> &mono, int sampleRate);

} // namespace hxui::audio
