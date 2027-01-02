#include "util.h"

#include "fonts.h"
#include "theme_fonts.h"

#include <QClipboard>
#include <QFontDatabase>
#include <QFontMetricsF>
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlIncubationController>
#include <QSettings>
#include <QStandardPaths>
#include <QTextBoundaryFinder>
#include <algorithm>
#include <cmath>

namespace hxui {

namespace {

bool isNameChar(char32_t c) {
    switch (QChar::category(c)) {
    case QChar::Letter_Uppercase:
    case QChar::Letter_Lowercase:
    case QChar::Letter_Titlecase:
    case QChar::Letter_Other:
    case QChar::Number_DecimalDigit:
        return true;
    default:
        return false;
    }
}

QString firstInstalled(const char *const *stack, size_t n) {
    const QStringList have = QFontDatabase::families();
    for (size_t i = 0; i < n; ++i)
        if (have.contains(QString::fromUtf8(stack[i]), Qt::CaseInsensitive))
            return QString::fromUtf8(stack[i]);
    return {};
}

} // namespace

QString HxUtil::initialOf(const QString &name) {
    QTextBoundaryFinder f(QTextBoundaryFinder::Grapheme, name);
    qsizetype start = 0;
    while (start < name.size()) {
        qsizetype end = f.toNextBoundary();
        if (end < 0)
            end = name.size();
        const QString g = name.mid(start, end - start);
        const char32_t c = g.toUcs4().value(0);
        // a letter followed by an emoji presentation selector (e.g. "Ⓜ️") is a symbol, not a letter
        if (isNameChar(c) && !g.contains(QChar(0xFE0F)))
            return g.toUpper();
        start = end;
    }
    return {};
}

int HxUtil::bucketOf(const QString &name, int count) {
    if (count <= 0)
        return 0;
    quint32 h = 2166136261u; // FNV-1a over UTF-16 units: stable across runs and platforms
    for (const QChar c : name) {
        h ^= c.unicode();
        h *= 16777619u;
    }
    return int(h % quint32(count));
}

QString HxUtil::formatBytes(double bytes) {
    static const char *units[] = {"B", "KB", "MB", "GB", "TB"};
    int u = 0;
    while (bytes >= 1024 && u < 4) {
        bytes /= 1024;
        ++u;
    }
    if (u == 0)
        return QStringLiteral("%1 B").arg(qint64(bytes));
    return QStringLiteral("%1 %2").arg(QString::number(bytes, 'f', bytes < 100 ? 1 : 0), QLatin1String(units[u]));
}

QString HxUtil::formatDuration(double seconds, double reference) {
    const qint64 t = std::isfinite(seconds) && seconds > 0 ? qint64(std::floor(seconds)) : 0;
    const bool hours = t >= 3600 || (std::isfinite(reference) && reference >= 3600);
    const QString mmss = QStringLiteral("%1:%2").arg(hours ? (t / 60) % 60 : t / 60, hours ? 2 : 1, 10, QLatin1Char('0'))
                             .arg(t % 60, 2, 10, QLatin1Char('0'));
    return hours ? QStringLiteral("%1:%2").arg(t / 3600).arg(mmss) : mmss;
}

namespace {

QList<qreal> ticksIn(qreal m, int maxTicks, qreal unit) {
    const int e0 = int(std::floor(std::log10(m / qreal(maxTicks - 1)))) - 1;
    for (int e = e0;; ++e) {
        for (const int k : {1, 2, 5}) {
            // step = k * 10^e, kept as k * 10^e or k / 10^-e so the products stay exact decimals
            const qreal p = std::pow(10.0, std::abs(e));
            const qreal step = e >= 0 ? k * p : k / p;
            const qint64 n = qint64(std::ceil(m / step - 1e-9));
            if (n + 1 > maxTicks)
                continue;
            QList<qreal> out;
            for (qint64 i = 0; i <= n; ++i)
                out.append((e >= 0 ? qreal(i * k) * p : qreal(i * k) / p) * unit);
            return out;
        }
    }
}

} // namespace

QList<qreal> HxUtil::niceTicks(qreal max, int maxTicks, qreal base) {
    maxTicks = std::max(maxTicks, 3);
    if (!(max > 0) || !std::isfinite(max))
        return {0, 1};
    qreal unit = 1;
    if (base > 1)
        while (max / unit >= base)
            unit *= base;
    QList<qreal> out = ticksIn(max / unit, maxTicks, unit);
    // 1010 KB would end at 1500 KB; one unit up it ends at 1 MB
    if (base > 1 && out.last() / unit >= base)
        out = ticksIn(max / (unit * base), maxTicks, unit * base);
    return out;
}

void HxUtil::copyText(const QString &text) {
    if (auto *cb = QGuiApplication::clipboard())
        cb->setText(text);
}

QString HxUtil::version() { return QStringLiteral(HXUI_VERSION); }
QString HxUtil::tokensVersion() { return QString::fromLatin1(tokens::kTokensVersion); }

bool HxUtil::systemReducedMotion() {
    const QByteArray env = qgetenv("HXUI_REDUCED_MOTION");
    if (!env.isEmpty())
        return env != "0";
    const QString kde = QStandardPaths::locate(QStandardPaths::GenericConfigLocation, QStringLiteral("kdeglobals"));
    if (!kde.isEmpty()) {
        QSettings s(kde, QSettings::IniFormat);
        bool ok = false;
        const double factor = s.value(QStringLiteral("KDE/AnimationDurationFactor")).toDouble(&ok);
        if (ok && factor == 0)
            return true;
    }
    return false;
}

QString HxUtil::monoFamily() {
    static const QString fam = [] {
        const QString f = firstInstalled(tokens::kMonoStack, std::size(tokens::kMonoStack));
        return f.isEmpty() ? QFontDatabase::systemFont(QFontDatabase::FixedFont).family() : f;
    }();
    return fam;
}

QString HxUtil::sansFamily() { return firstInstalled(tokens::kSansStack, std::size(tokens::kSansStack)); }
QStringList HxUtil::sansFamilies() { return fonts::sansFamilies(); }
QStringList HxUtil::fontSamples() { return fonts::sampleTexts(); }
qreal HxUtil::capHeight(const QFont &font) { return QFontMetricsF(font).capHeight(); }
int HxUtil::missingGlyphs(const QString &text) { return fonts::coverage(text, QGuiApplication::font()).missing; }
QString HxUtil::fontReport() { return fonts::report(); }
QStringList HxUtil::monoFamilies() { return fonts::monoFamilies(); }

int HxUtil::textRenderType() {
    const QByteArray env = qgetenv("HXUI_TEXT_RENDER").trimmed().toLower();
    if (env == "qt")
        return 0;
    if (env == "native")
        return 1;
    if (env == "curve")
        return 2;
#if defined(Q_OS_LINUX) || defined(Q_OS_WIN)
    return 1;
#else
    return 0;
#endif
}

void HxUtil::incubateFor(int msecs) {
    auto *engine = qmlEngine(this);
    if (auto *c = engine ? engine->incubationController() : nullptr; c && c->incubatingObjectCount() > 0)
        c->incubateFor(msecs);
}

} // namespace hxui
