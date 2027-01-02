// Font fallback for HX apps: the chosen sans / mono family followed by every installed CJK, script, colour emoji
// and symbol family, so a node name like "🇯🇵 東京 → 大阪 ‖ 서울" never falls through to tofu. Also a glyph
// coverage check (what Qt would actually draw) for tests and an app's --font-report.
#pragma once

#include <QFont>
#include <QString>
#include <QStringList>

namespace hxui::fonts {

// Registers the installed CJK / script / emoji / symbol families as Qt's application fallback families per script
// (QFontDatabase::setApplicationFallbackFontFamilies), so every font, including a Text with its own font.family,
// falls back to them before Qt's platform guess. hxui::init() calls it.
void registerFallbacks();

// Loads fonts shipped next to the binary (<app dir>/../share/fonts/hxui, where the AppImage bundles Noto Sans CJK
// SC) when no UI-stack family is installed, so the UI stack resolves on machines without CJK fonts. Returns how
// many families were added. hxui::init() calls it before registerFallbacks(). PingFang is never bundled.
int loadBundled();

// Installed families from a stack, in stack order (case-insensitive match against QFontDatabase).
QStringList installed(const char *const *stack, size_t n);
// sans family (first installed of the HX-UI stack, else the application font) + fallbacks
QStringList sansFamilies();
// mono family + mono CJK + the sans fallbacks
QStringList monoFamilies();

struct Coverage {
    int glyphs = 0;          // glyphs Qt shaped for the text
    int missing = 0;         // of them, drawn as "not found" (glyph 0, the tofu box)
    QStringList usedFamilies; // the real fonts the shaped runs came from, in order of first use
};
// Lays `text` out with `font` exactly like a Text item would (QTextLayout, with Qt's fallback) and counts tofu.
Coverage coverage(const QString &text, const QFont &font);

// Sample strings that exercise the fallback: flags, CJK, kana, Hangul, Thai, arrows and box symbols.
QStringList sampleTexts();
// Multi-line report: the font lists, then every sample with its tofu count and the families that drew it.
QString report(const QStringList &samples = {});

} // namespace hxui::fonts
