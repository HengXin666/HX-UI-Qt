#include "version.h"

#include <QRegularExpression>
#include <QSysInfo>

namespace hxui::update {

std::optional<SemVer> parseVersion(QString text) {
    static const QRegularExpression re(
        QStringLiteral(R"(^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$)"));
    const auto m = re.match(text.trimmed());
    if (!m.hasMatch())
        return std::nullopt;
    SemVer v{m.captured(1).toInt(), m.captured(2).toInt(), m.captured(3).toInt(), {}};
    if (m.hasCaptured(4) && !m.captured(4).isEmpty())
        v.pre = m.captured(4).split(QLatin1Char('.'));
    return v;
}

namespace {

// "r9" vs "r10", "rc2" vs "rc10-x": same leading letters, then a number, compare by the number (ASCII puts r10 first)
int compareCounted(const QString &a, const QString &b) {
    static const QRegularExpression re(QStringLiteral(R"(^([A-Za-z]+)(\d+))"));
    const auto ma = re.match(a), mb = re.match(b);
    if (!ma.hasMatch() || !mb.hasMatch() || ma.captured(1) != mb.captured(1))
        return 0;
    const qlonglong x = ma.captured(2).toLongLong(), y = mb.captured(2).toLongLong();
    return x == y ? 0 : x < y ? -1 : 1;
}

} // namespace

bool isPrerelease(const SemVer &v, const QString &revisionTag) {
    if (v.pre.isEmpty())
        return false;
    if (revisionTag.isEmpty() || v.pre.size() != 1)
        return true;
    static const QRegularExpression digits(QStringLiteral(R"(^\d+$)"));
    const QString id = v.pre.constFirst();
    return !(id.startsWith(revisionTag) && digits.match(id.mid(revisionTag.size())).hasMatch());
}

int compareVersions(const SemVer &a, const SemVer &b) {
    for (auto [x, y] : {std::pair{a.major, b.major}, {a.minor, b.minor}, {a.patch, b.patch}})
        if (x != y)
            return x < y ? -1 : 1;
    if (a.pre.isEmpty() || b.pre.isEmpty())
        return a.pre.isEmpty() == b.pre.isEmpty() ? 0 : a.pre.isEmpty() ? 1 : -1;
    for (qsizetype i = 0; i < std::min(a.pre.size(), b.pre.size()); ++i) {
        bool na = false, nb = false;
        const qlonglong ia = a.pre[i].toLongLong(&na), ib = b.pre[i].toLongLong(&nb);
        if (na && nb) {
            if (ia != ib)
                return ia < ib ? -1 : 1;
        } else if (na != nb) {
            return na ? -1 : 1; // numeric identifiers sort below alphanumeric ones
        } else if (const int r = compareCounted(a.pre[i], b.pre[i]); r != 0) {
            return r;
        } else if (const int c = a.pre[i].compare(b.pre[i]); c != 0) {
            return c < 0 ? -1 : 1;
        }
    }
    return a.pre.size() == b.pre.size() ? 0 : a.pre.size() < b.pre.size() ? -1 : 1;
}

bool isNewer(const QString &latest, const QString &current) {
    const auto l = parseVersion(latest), c = parseVersion(current);
    return l && c && compareVersions(*l, *c) > 0;
}

QString formatVersion(const SemVer &v) {
    QString s = QStringLiteral("%1.%2.%3").arg(v.major).arg(v.minor).arg(v.patch);
    if (!v.pre.isEmpty())
        s += QLatin1Char('-') + v.pre.join(QLatin1Char('.'));
    return s;
}

QString versionFromTag(const QString &tag, const QString &prefix) {
    if (prefix.isEmpty() || prefix == QLatin1String("v"))
        return tag;
    return tag.startsWith(prefix) ? tag.mid(prefix.size()) : QString();
}

QHash<QString, QByteArray> parseSha256Sums(const QByteArray &text) {
    static const QRegularExpression re(QStringLiteral(R"(^([0-9A-Fa-f]{64}) [ *](.+)$)"));
    QHash<QString, QByteArray> out;
    for (const QByteArray &raw : text.split('\n')) {
        const auto m = re.match(QString::fromUtf8(raw).trimmed());
        if (m.hasMatch())
            out.insert(m.captured(2).trimmed(), m.captured(1).toLower().toLatin1());
    }
    return out;
}

QString releaseArch() {
    const QString a = QSysInfo::currentCpuArchitecture();
    if (a == QLatin1String("x86_64"))
        return a;
    if (a == QLatin1String("arm64"))
        return QStringLiteral("aarch64");
    if (a == QLatin1String("arm"))
        return QStringLiteral("armhf");
    if (a == QLatin1String("i386"))
        return QStringLiteral("i686");
    return a;
}

QString assetName(const QString &pattern, const QString &version, const QString &tag) {
    QString s = pattern;
    s.replace(QLatin1String("{version}"), version);
    s.replace(QLatin1String("{arch}"), releaseArch());
    s.replace(QLatin1String("{tag}"), tag);
    return s;
}

QString targetFileName(const QString &currentName, const QString &oldVersion, const QString &newVersion) {
    if (oldVersion.isEmpty())
        return currentName;
    for (const QString &sep : {QStringLiteral("-"), QStringLiteral("_"), QString()}) {
        const QString needle = sep + oldVersion + sep;
        const qsizetype at = currentName.lastIndexOf(needle);
        if (at >= 0)
            return QString(currentName).replace(at, needle.size(), sep + newVersion + sep);
    }
    return currentName;
}

} // namespace hxui::update
