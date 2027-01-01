#include "release_notes.h"

#include "version.h"

#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSet>
#include <algorithm>

namespace hxui::update {

QStringList noteKinds() {
    return {QStringLiteral("新功能"), QStringLiteral("修复"), QStringLiteral("性能"), QStringLiteral("其他")};
}

QString kindOfType(const QString &type) {
    static const QHash<QString, QString> kinds{
        {QStringLiteral("feat"), QStringLiteral("新功能")},      {QStringLiteral("feature"), QStringLiteral("新功能")},
        {QStringLiteral("features"), QStringLiteral("新功能")},  {QStringLiteral("新功能"), QStringLiteral("新功能")},
        {QStringLiteral("fix"), QStringLiteral("修复")},         {QStringLiteral("bug fixes"), QStringLiteral("修复")},
        {QStringLiteral("fixes"), QStringLiteral("修复")},       {QStringLiteral("修复"), QStringLiteral("修复")},
        {QStringLiteral("perf"), QStringLiteral("性能")},        {QStringLiteral("performance"), QStringLiteral("性能")},
        {QStringLiteral("性能"), QStringLiteral("性能")},
    };
    return kinds.value(type.trimmed().toLower(), QStringLiteral("其他"));
}

namespace {

int compareText(const QString &a, const QString &b) {
    const auto x = parseVersion(a), y = parseVersion(b);
    if (!x || !y)
        return 0;
    return compareVersions(*x, *y);
}

Release releaseFrom(const QJsonObject &o, const QString &tagPrefix, const QString &revisionTag) {
    Release r;
    r.tag = o.value(QStringLiteral("tag_name")).toString();
    const auto v = parseVersion(versionFromTag(r.tag, tagPrefix));
    if (!v)
        return {};
    r.version = formatVersion(*v);
    r.name = o.value(QStringLiteral("name")).toString();
    r.body = o.value(QStringLiteral("body")).toString();
    r.url = o.value(QStringLiteral("html_url")).toString();
    r.published = QDateTime::fromString(o.value(QStringLiteral("published_at")).toString(), Qt::ISODate);
    r.prerelease = o.value(QStringLiteral("prerelease")).toBool() || isPrerelease(*v, revisionTag);
    return r;
}

} // namespace

QList<Release> parseReleases(const QByteArray &json, const QString &tagPrefix, const QString &revisionTag) {
    const QJsonDocument doc = QJsonDocument::fromJson(json);
    const QJsonArray list = doc.isObject() ? QJsonArray{doc.object()} : doc.array();
    QList<Release> out;
    QSet<QString> seen;
    for (const QJsonValue &value : list) {
        const QJsonObject o = value.toObject();
        if (o.value(QStringLiteral("draft")).toBool())
            continue;
        Release r = releaseFrom(o, tagPrefix, revisionTag);
        if (r.version.isEmpty() || seen.contains(r.version))
            continue;
        seen.insert(r.version);
        out.append(r);
    }
    std::stable_sort(out.begin(), out.end(),
                     [](const Release &a, const Release &b) { return compareText(a.version, b.version) > 0; });
    return out;
}

QList<Release> releasesBetween(const QList<Release> &releases, const QString &from, const QString &to) {
    QString lo = from, hi = to;
    if (compareText(lo, hi) > 0)
        std::swap(lo, hi);
    QList<Release> out;
    for (const Release &r : releases)
        if (compareText(r.version, lo) > 0 && compareText(r.version, hi) <= 0)
            out.append(r);
    return out;
}

QList<NoteItem> noteItems(const QString &markdown) {
    static const QRegularExpression heading(QStringLiteral(R"(^#{1,6}\s+(.+?)\s*$)"));
    static const QRegularExpression bullet(QStringLiteral(R"(^\s{0,3}[-*+]\s+(.+?)\s*$)"));
    static const QRegularExpression generated(QStringLiteral(R"(^(.*?)\s+by\s+@\S+\s+in\s+(https?://\S+/pull/(\d+))\s*$)"));
    static const QRegularExpression linked(QStringLiteral(R"(^(.*?)\s*\(\[#(\d+)\]\((https?://[^)\s]+)\)\)\s*$)"));
    static const QRegularExpression bare(QStringLiteral(R"(^(.*?)\s*\(#(\d+)\)\s*$)"));
    static const QRegularExpression conventional(QStringLiteral(R"(^([A-Za-z]+)(?:\(([^)]*)\))?!?:\s*(.+)$)"));
    static const QRegularExpression bold(QStringLiteral(R"(^\*\*([^*]+)\*\*\s+(.+)$)"));

    QList<NoteItem> out;
    QString section = QStringLiteral("其他");
    bool skip = false; // GitHub's "New Contributors" list is people, not changes
    for (const QString &line : markdown.split(QLatin1Char('\n'))) {
        if (const auto h = heading.match(line); h.hasMatch()) {
            const QString title = h.captured(1).remove(QRegularExpression(QStringLiteral(R"([^\w\s\x{4e00}-\x{9fff}])")));
            skip = title.contains(QLatin1String("Contributors"), Qt::CaseInsensitive);
            section = kindOfType(title);
            continue;
        }
        const auto b = bullet.match(line);
        if (skip || !b.hasMatch())
            continue;
        NoteItem item;
        QString text = b.captured(1);
        if (const auto m = generated.match(text); m.hasMatch()) {
            text = m.captured(1);
            item.pr = m.captured(3).toInt();
            item.prUrl = m.captured(2);
        } else if (const auto m2 = linked.match(text); m2.hasMatch()) {
            text = m2.captured(1);
            item.pr = m2.captured(2).toInt();
            item.prUrl = m2.captured(3);
        } else if (const auto m3 = bare.match(text); m3.hasMatch()) {
            text = m3.captured(1);
            item.pr = m3.captured(2).toInt();
        }
        item.kind = section;
        if (const auto c = conventional.match(text); c.hasMatch()) {
            item.kind = kindOfType(c.captured(1));
            item.scope = c.captured(2);
            text = c.captured(3);
        } else if (const auto s = bold.match(text); s.hasMatch()) {
            item.scope = s.captured(1);
            text = s.captured(2);
        }
        item.text = text.trimmed();
        if (!item.text.isEmpty())
            out.append(item);
    }
    return out;
}

QString formatItem(const NoteItem &item) {
    QString line = QStringLiteral("- ");
    if (!item.scope.isEmpty())
        line += QStringLiteral("**%1** ").arg(item.scope);
    line += item.text;
    if (item.pr > 0)
        line += item.prUrl.isEmpty() ? QStringLiteral(" (#%1)").arg(item.pr)
                                     : QStringLiteral(" ([#%1](%2))").arg(item.pr).arg(item.prUrl);
    return line;
}

QString summarize(const QList<Release> &releases) {
    QHash<QString, QStringList> byKind;
    QSet<QString> seen;
    for (const Release &r : releases) {
        for (const NoteItem &item : noteItems(r.body)) {
            const QString key = item.pr > 0 ? QStringLiteral("#%1").arg(item.pr) : item.kind + item.scope + item.text;
            if (seen.contains(key))
                continue;
            seen.insert(key);
            byKind[item.kind].append(formatItem(item));
        }
    }
    QStringList parts;
    for (const QString &kind : noteKinds())
        if (byKind.contains(kind))
            parts << QStringLiteral("### %1\n\n%2").arg(kind, byKind.value(kind).join(QLatin1Char('\n')));
    return parts.join(QStringLiteral("\n\n"));
}

} // namespace hxui::update
