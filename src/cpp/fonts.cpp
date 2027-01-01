#include "fonts.h"

#include "theme_fonts.h"

#include <QCoreApplication>
#include <QDir>
#include <QDirIterator>
#include <QFontDatabase>
#include <QGlyphRun>
#include <QGuiApplication>
#include <QRawFont>
#include <QTextLayout>

namespace hxui::fonts {

QStringList installed(const char *const *stack, size_t n) {
    const QStringList have = QFontDatabase::families();
    QStringList out;
    for (size_t i = 0; i < n; ++i) {
        const QString want = QString::fromUtf8(stack[i]);
        for (const QString &h : have) {
            if (h.compare(want, Qt::CaseInsensitive) == 0 && !out.contains(h, Qt::CaseInsensitive)) {
                out << h;
                break;
            }
        }
    }
    return out;
}

namespace {

template <size_t N> QStringList installedOf(const char *const (&stack)[N]) { return installed(stack, N); }

QStringList withFallbacks(const QString &first, const QStringList &extra) {
    QStringList out;
    auto add = [&out](const QString &f) {
        if (!f.isEmpty() && !out.contains(f, Qt::CaseInsensitive))
            out << f;
    };
    add(first);
    for (const QString &f : extra)
        add(f);
    for (const QStringList &list : {installedOf(tokens::kCjkFallback), installedOf(tokens::kScriptFallback),
                                    installedOf(tokens::kEmojiFallback), installedOf(tokens::kSymbolFallback)})
        for (const QString &f : list)
            add(f);
    return out;
}

} // namespace

int loadBundled() {
    if (!qApp || !installedOf(tokens::kCjkFallback).isEmpty()) // a system CJK family (PingFang, Noto, YaHei, ...) wins
        return 0;
    const QString dir = QDir(QCoreApplication::applicationDirPath()).absoluteFilePath(QStringLiteral("../share/fonts/hxui"));
    int added = 0;
    QDirIterator it(dir, {QStringLiteral("*.ttc"), QStringLiteral("*.otf"), QStringLiteral("*.ttf")}, QDir::Files,
                    QDirIterator::Subdirectories);
    while (it.hasNext())
        added += QFontDatabase::applicationFontFamilies(QFontDatabase::addApplicationFont(it.next())).size();
    return added;
}

void registerFallbacks() {
    const QStringList cjk = installedOf(tokens::kCjkFallback);
    const QStringList scripts = installedOf(tokens::kScriptFallback);
    const QStringList emoji = installedOf(tokens::kEmojiFallback);
    const QStringList symbols = installedOf(tokens::kSymbolFallback);
    // Qt looks up Common (punctuation, arrows, box drawing, emoji, regional indicators) under Latin. CJK fonts draw
    // the symbols in the UI's own style, the symbol fonts what they lack, the colour emoji font flags and emoji.
    const QStringList common = cjk + symbols + emoji;
    for (QChar::Script s : {QChar::Script_Latin, QChar::Script_Common})
        QFontDatabase::setApplicationFallbackFontFamilies(s, common);
    for (QChar::Script s : {QChar::Script_Han, QChar::Script_Hiragana, QChar::Script_Katakana, QChar::Script_Hangul,
                            QChar::Script_Bopomofo})
        QFontDatabase::setApplicationFallbackFontFamilies(s, cjk);
    for (QChar::Script s : {QChar::Script_Thai, QChar::Script_Arabic, QChar::Script_Hebrew, QChar::Script_Devanagari})
        QFontDatabase::setApplicationFallbackFontFamilies(s, scripts + cjk);
}

QStringList sansFamilies() {
    static const QStringList list = [] {
        QString first = installedOf(tokens::kSansStack).value(0);
        if (first.isEmpty() && qGuiApp)
            first = QGuiApplication::font().family();
        return withFallbacks(first, {});
    }();
    return list;
}

QStringList monoFamilies() {
    static const QStringList list = [] {
        QString first = installedOf(tokens::kMonoStack).value(0);
        if (first.isEmpty())
            first = QFontDatabase::systemFont(QFontDatabase::FixedFont).family();
        return withFallbacks(first, installedOf(tokens::kMonoCjkFallback));
    }();
    return list;
}

Coverage coverage(const QString &text, const QFont &font) {
    Coverage c;
    QTextLayout layout(text, font);
    layout.beginLayout();
    while (layout.createLine().isValid()) {
    }
    layout.endLayout();
    for (const QGlyphRun &run : layout.glyphRuns()) {
        const QString fam = run.rawFont().familyName();
        if (!fam.isEmpty() && !c.usedFamilies.contains(fam))
            c.usedFamilies << fam;
        for (quint32 g : run.glyphIndexes()) {
            ++c.glyphs;
            if (g == 0)
                ++c.missing;
        }
    }
    return c;
}

QStringList sampleTexts() {
    return {QStringLiteral("🇺🇸美国洛杉矶01 🇭🇰香港02 🇯🇵日本东京03 🇸🇬 🇰🇷 🇩🇪 🇹🇼"), QStringLiteral("日本語 かな カナ 漢字"),
            QStringLiteral("한국어 서울 01 │ IPLC"), QStringLiteral("ภาษาไทย กรุงเทพ 01"),
            QStringLiteral("‖ │ → ← ↑ ↓ ⇄ ⚡ ✓ ✗ ★ ● ·"), QStringLiteral("Latin 0123 ABC xyz | 0.5x")};
}

QString report(const QStringList &samples) {
    QString out;
    out += QStringLiteral("platform: %1, Qt %2\n").arg(QGuiApplication::platformName(), QString::fromLatin1(qVersion()));
    out += QStringLiteral("application font: %1\n").arg(QGuiApplication::font().families().join(QStringLiteral(", ")));
    out += QStringLiteral("sans families: %1\n").arg(sansFamilies().join(QStringLiteral(", ")));
    out += QStringLiteral("mono families: %1\n").arg(monoFamilies().join(QStringLiteral(", ")));
    QFont mono;
    mono.setFamilies(monoFamilies());
    int total = 0;
    for (const QString &s : samples.isEmpty() ? sampleTexts() : samples) {
        for (const auto &[label, font] : {std::pair{QStringLiteral("sans"), QGuiApplication::font()}, std::pair{QStringLiteral("mono"), mono}}) {
            const Coverage c = coverage(s, font);
            total += c.missing;
            out += QStringLiteral("%1 %2 missing %3/%4 via %5: %6\n")
                       .arg(c.missing ? QStringLiteral("FAIL") : QStringLiteral("ok  "), label)
                       .arg(c.missing)
                       .arg(c.glyphs)
                       .arg(c.usedFamilies.join(QStringLiteral(" + ")), s);
        }
    }
    out += QStringLiteral("total missing glyphs: %1\n").arg(total);
    return out;
}

} // namespace hxui::fonts
