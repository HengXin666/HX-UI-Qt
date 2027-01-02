#include "github.h"

#include "version.h"

#include <algorithm>

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QXmlStreamReader>

namespace hxui::update {

namespace {

const QString kLatest = QStringLiteral("/releases/latest");

} // namespace

bool isRateLimited(int httpStatus) {
    return httpStatus == 403 || httpStatus == 429;
}

QUrl webReleaseUrl(const QUrl &apiUrl) {
    const QString path = apiUrl.path();
    const qsizetype at = path.indexOf(QStringLiteral("/repos/"));
    if (at < 0 || !path.endsWith(kLatest))
        return {};
    // <base>/api/repos/o/r/... (HXUI_GITHUB_BASE) -> <base>/o/r/...
    QString prefix = path.left(at);
    if (prefix.endsWith(QLatin1String("/api")))
        prefix.chop(4);
    QUrl web(apiUrl);
    web.setPath(prefix + path.mid(at + 6));
    if (apiUrl.host() == QStringLiteral("api.github.com"))
        web.setHost(QStringLiteral("github.com"));
    return web;
}

QString tagFromReleaseUrl(const QUrl &url) {
    const QString path = url.path();
    const QString marker = QStringLiteral("/releases/tag/");
    const qsizetype at = path.lastIndexOf(marker);
    if (at < 0)
        return {};
    return path.mid(at + marker.size()).section(QLatin1Char('/'), 0, 0);
}

QUrl assetDownloadUrl(const QUrl &webUrl, const QString &tag, const QString &name) {
    QUrl url(webUrl);
    const QString path = webUrl.path();
    url.setPath(path.left(path.size() - kLatest.size()) + QStringLiteral("/releases/download/") + tag +
                QLatin1Char('/') + name);
    return url;
}

QByteArray githubToken() {
    const QByteArray token = qgetenv("GITHUB_TOKEN");
    return token.isEmpty() ? qgetenv("GH_TOKEN") : token;
}

QString githubWebBase() {
    const QString base = qEnvironmentVariable("HXUI_GITHUB_BASE");
    return base.isEmpty() ? QStringLiteral("https://github.com") : base;
}

QString githubApiBase() {
    const QString base = qEnvironmentVariable("HXUI_GITHUB_BASE");
    return base.isEmpty() ? QStringLiteral("https://api.github.com") : base + QStringLiteral("/api");
}

QUrl releasesFeedUrl(const QString &owner, const QString &repo) {
    return QUrl(QStringLiteral("%1/%2/%3/releases.atom").arg(githubWebBase(), owner, repo));
}

QStringList tagsFromReleasesFeed(const QByteArray &atom) {
    QStringList tags;
    QXmlStreamReader xml(atom);
    bool inEntry = false;
    while (!xml.atEnd()) {
        xml.readNext();
        if (xml.isStartElement() && xml.name() == QLatin1String("entry")) {
            inEntry = true;
        } else if (xml.isEndElement() && xml.name() == QLatin1String("entry")) {
            inEntry = false;
        } else if (inEntry && xml.isStartElement() && xml.name() == QLatin1String("link")) {
            const QString tag = tagFromReleaseUrl(QUrl(xml.attributes().value(QLatin1String("href")).toString()));
            if (!tag.isEmpty() && !tags.contains(tag))
                tags << tag;
        }
    }
    return tags;
}

QUrl webAssetUrl(const QString &owner, const QString &repo, const QString &tag, const QString &name) {
    return QUrl(QStringLiteral("%1/%2/%3/releases/download/%4/%5").arg(githubWebBase(), owner, repo, tag, name));
}

qint64 rateLimitedUntil(int httpStatus, const QByteArray &retryAfter, const QByteArray &remaining,
                        const QByteArray &reset, qint64 now) {
    if (httpStatus != 429 && httpStatus != 403)
        return 0;
    // a 403 with quota left and no Retry-After is a refusal (private repo, abuse block), not the quota
    if (httpStatus == 403 && retryAfter.isEmpty() && !remaining.isEmpty() && remaining.trimmed() != "0")
        return 0;
    bool ok = false;
    const qint64 after = retryAfter.trimmed().toLongLong(&ok);
    if (ok && after >= 0)
        return now + qMax<qint64>(after, 1);
    const qint64 at = reset.trimmed().toLongLong(&ok);
    if (ok && at > now)
        return at;
    return now + 60;
}

qint64 rateLimitedUntil(const QNetworkReply *reply, qint64 now) {
    return rateLimitedUntil(reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt(),
                            reply->rawHeader("Retry-After"), reply->rawHeader("X-RateLimit-Remaining"),
                            reply->rawHeader("X-RateLimit-Reset"), now);
}

QString apiGateFile() {
    return QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + QStringLiteral("/hxui/github-api.json");
}

qint64 apiBlockedUntil(qint64 now) {
    QFile f(apiGateFile());
    if (!f.open(QIODevice::ReadOnly))
        return 0;
    const qint64 until = QJsonDocument::fromJson(f.readAll()).object().value(QStringLiteral("blockedUntil")).toInteger();
    // a clock jump or a stale file never blocks for more than an hour
    return until > now && until - now <= 3600 ? until : 0;
}

void setApiBlockedUntil(qint64 until) {
    QDir().mkpath(QFileInfo(apiGateFile()).absolutePath());
    QSaveFile out(apiGateFile());
    if (!out.open(QIODevice::WriteOnly))
        return;
    out.write(QJsonDocument(QJsonObject{{QStringLiteral("blockedUntil"), until}}).toJson(QJsonDocument::Compact));
    out.commit();
}

QString apiBlockedText(qint64 until) {
    return QStringLiteral("GitHub API 额度用完 (不带 token 每个出口 IP 每小时 60 次, 代理出口常与别人共用), %1 后恢复")
        .arg(QDateTime::fromSecsSinceEpoch(until).toString(QStringLiteral("HH:mm")));
}

bool isNetworkDown(const QNetworkReply *reply) {
    return reply->error() != QNetworkReply::NoError && reply->url().scheme().startsWith(QLatin1String("http")) &&
           !reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).isValid();
}

QString replyErrorText(const QNetworkReply *reply) {
    if (!reply->url().scheme().startsWith(QLatin1String("http")))
        return reply->errorString(); // a file URL (tests, a local mirror)
    if (isNetworkDown(reply))
        return QStringLiteral("网络不通 (%1)").arg(reply->errorString());
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    if (const qint64 until = rateLimitedUntil(reply, now))
        return apiBlockedText(until);
    return QStringLiteral("GitHub 返回 HTTP %1").arg(reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt());
}

QString htmlToMarkdown(const QString &html) {
    QString s = html;
    // links and inline code first, while their tags are intact
    static const QRegularExpression link(QStringLiteral("<a\\b[^>]*href=\"([^\"]*)\"[^>]*>(.*?)</a>"),
                                         QRegularExpression::DotMatchesEverythingOption);
    s.replace(link, QStringLiteral("[\\2](\\1)"));
    static const QRegularExpression code(QStringLiteral("</?code>"));
    s.replace(code, QStringLiteral("`"));
    static const QRegularExpression strong(QStringLiteral("</?(strong|b)>"));
    s.replace(strong, QStringLiteral("**"));
    static const QRegularExpression heading(QStringLiteral("<h[1-6][^>]*>"));
    s.replace(heading, QStringLiteral("\n\n### "));
    static const QRegularExpression item(QStringLiteral("<li[^>]*>"));
    s.replace(item, QStringLiteral("\n- "));
    static const QRegularExpression block(QStringLiteral("</?(p|ul|ol|div|pre|blockquote)[^>]*>|</h[1-6]>"));
    s.replace(block, QStringLiteral("\n\n"));
    static const QRegularExpression br(QStringLiteral("<br\\s*/?>"));
    s.replace(br, QStringLiteral("\n"));
    static const QRegularExpression tag(QStringLiteral("<[^>]+>"));
    s.remove(tag);
    s.replace(QLatin1String("&lt;"), QLatin1String("<")).replace(QLatin1String("&gt;"), QLatin1String(">"))
        .replace(QLatin1String("&quot;"), QLatin1String("\"")).replace(QLatin1String("&#39;"), QLatin1String("'"))
        .replace(QLatin1String("&amp;"), QLatin1String("&"));
    QStringList lines;
    for (const QString &line : s.split(QLatin1Char('\n'))) {
        const QString t = line.trimmed();
        if (t.isEmpty() && (lines.isEmpty() || lines.constLast().isEmpty()))
            continue;
        lines << (t.startsWith(QLatin1String("- ")) || t.startsWith(QLatin1String("### ")) ? t : line.trimmed());
    }
    while (!lines.isEmpty() && lines.constLast().isEmpty())
        lines.removeLast();
    // a bullet list reads as one block: drop the blank lines between its items
    QStringList out;
    for (qsizetype i = 0; i < lines.size(); ++i) {
        if (lines[i].isEmpty() && i > 0 && i + 1 < lines.size() && lines[i - 1].startsWith(QLatin1String("- ")) &&
            lines[i + 1].startsWith(QLatin1String("- ")))
            continue;
        out << lines[i];
    }
    return out.join(QLatin1Char('\n'));
}

QList<Release> parseReleasesFeed(const QByteArray &atom, const QString &tagPrefix, const QString &revisionTag) {
    QList<Release> out;
    QXmlStreamReader xml(atom);
    Release cur;
    bool inEntry = false;
    while (!xml.atEnd()) {
        xml.readNext();
        if (xml.isStartElement() && xml.name() == QLatin1String("entry")) {
            inEntry = true;
            cur = {};
        } else if (xml.isEndElement() && xml.name() == QLatin1String("entry")) {
            inEntry = false;
            const QString v = versionFromTag(cur.tag, tagPrefix);
            const auto parsed = parseVersion(v);
            if (cur.tag.isEmpty() || !parsed)
                continue;
            cur.version = formatVersion(*parsed);
            cur.prerelease = isPrerelease(*parsed, revisionTag);
            out << cur;
        } else if (inEntry && xml.isStartElement()) {
            const auto name = xml.name();
            if (name == QLatin1String("link")) {
                cur.url = xml.attributes().value(QLatin1String("href")).toString();
                cur.tag = tagFromReleaseUrl(QUrl(cur.url));
            } else if (name == QLatin1String("title")) {
                cur.name = xml.readElementText();
            } else if (name == QLatin1String("updated")) {
                cur.published = QDateTime::fromString(xml.readElementText(), Qt::ISODate);
            } else if (name == QLatin1String("content")) {
                cur.body = htmlToMarkdown(xml.readElementText());
            }
        }
    }
    std::stable_sort(out.begin(), out.end(), [](const Release &a, const Release &b) {
        return compareVersions(*parseVersion(a.version), *parseVersion(b.version)) > 0;
    });
    return out;
}

} // namespace hxui::update
