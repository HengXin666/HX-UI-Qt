#include "brands.h"

#include "brands_data.h"
#include "util.h"

#include <QHash>
#include <QTextBoundaryFinder>

#include <algorithm>
#include <vector>

namespace hxui {

namespace {

struct Entry {
    QString title;
    QString path;
    QColor color;
    QString soft;
    double softOpacity;
    bool evenOdd;
};

struct Key {
    QString text; // normalised, without the padding spaces
    QString slug;
    bool ascii;
};

const QHash<QString, Entry> &table() {
    static const QHash<QString, Entry> t = [] {
        QHash<QString, Entry> h;
        for (const auto &b : brands::kBrands)
            h.insert(QString::fromLatin1(b.slug),
                     {QString::fromUtf8(b.title), QString::fromLatin1(b.path), QColor(QLatin1String(b.hex)),
                      QString::fromLatin1(b.soft), b.softOpacity, b.evenOdd});
        return h;
    }();
    return t;
}

// longest first, so the first hit is the most specific keyword
const std::vector<Key> &keys() {
    static const std::vector<Key> k = [] {
        std::vector<Key> v;
        for (const auto &w : brands::kKeywords) {
            const QString text = HxBrands::normalise(QString::fromUtf8(w.keyword)).trimmed();
            bool ascii = true;
            for (const QChar c : text)
                ascii = ascii && c.unicode() < 0x80;
            v.push_back({text, QString::fromLatin1(w.slug), ascii});
        }
        std::stable_sort(v.begin(), v.end(), [](const Key &a, const Key &b) { return a.text.size() > b.text.size(); });
        return v;
    }();
    return k;
}

bool isAsciiWordChar(QChar c, bool withDigits) {
    const ushort u = c.unicode();
    return (u >= 'a' && u <= 'z') || (withDigits && u >= '0' && u <= '9');
}

// whole-word hit: no ASCII letter (and for 1-2 letter keywords no digit) right before or after
bool wordHit(const QString &s, const QString &k) {
    const bool strict = k.size() <= 2;
    for (qsizetype i = s.indexOf(k); i >= 0; i = s.indexOf(k, i + 1)) {
        const qsizetype e = i + k.size();
        const bool before = i > 0 && isAsciiWordChar(s.at(i - 1), strict);
        const bool after = e < s.size() && isAsciiWordChar(s.at(e), strict);
        if (!before && !after)
            return true;
    }
    return false;
}

} // namespace

QStringList HxBrands::slugs() {
    QStringList out;
    for (const auto &b : brands::kBrands)
        out << QString::fromLatin1(b.slug);
    return out;
}

QString HxBrands::normalise(const QString &name) {
    const QString n = name.normalized(QString::NormalizationForm_KC).toLower();
    QString out = QStringLiteral(" ");
    for (const char32_t c : n.toUcs4()) {
        if (QChar::isLetterOrNumber(c)) {
            out += QString::fromUcs4(&c, 1);
        } else if (!out.endsWith(QLatin1Char(' '))) {
            out += QLatin1Char(' ');
        }
    }
    if (!out.endsWith(QLatin1Char(' ')))
        out += QLatin1Char(' ');
    return out;
}

QString HxBrands::brandFor(const QString &name) {
    const QString s = normalise(name);
    if (s.size() <= 1)
        return {};
    for (const Key &k : keys()) {
        if (k.text.isEmpty())
            continue;
        if (k.ascii ? wordHit(s, k.text) : s.contains(k.text))
            return k.slug;
    }
    return {};
}

bool HxBrands::has(const QString &slug) { return table().contains(slug); }

QString HxBrands::path(const QString &slug) { return table().value(slug).path.section(QLatin1Char('|'), 0, 0); }

QString HxBrands::title(const QString &slug) { return table().value(slug).title; }

QColor HxBrands::color(const QString &slug) { return table().value(slug).color; }

QVariantList HxBrands::layers(const QString &slug) {
    const auto it = table().constFind(slug);
    if (it == table().constEnd())
        return {};
    QVariantList out;
    const auto add = [&out](const QString &joined, double opacity) {
        for (const QString &p : joined.split(QLatin1Char('|'), Qt::SkipEmptyParts))
            out << QVariantMap{{QStringLiteral("path"), p}, {QStringLiteral("opacity"), opacity}};
    };
    add(it->path, 1.0);
    add(it->soft, it->softOpacity);
    return out;
}

bool HxBrands::evenOdd(const QString &slug) { return table().value(slug).evenOdd; }

QString HxBrands::fallbackGlyph(const QString &name) {
    const QString initial = HxUtil::initialOf(name);
    if (!initial.isEmpty())
        return initial;
    QTextBoundaryFinder f(QTextBoundaryFinder::Grapheme, name);
    qsizetype start = 0;
    while (start < name.size()) {
        qsizetype end = f.toNextBoundary();
        if (end < 0)
            end = name.size();
        const QString g = name.mid(start, end - start);
        if (!g.trimmed().isEmpty())
            return g;
        start = end;
    }
    return {};
}

} // namespace hxui
