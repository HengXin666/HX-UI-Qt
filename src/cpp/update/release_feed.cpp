#include "release_feed.h"

#include "github.h"
#include "version.h"

#include <algorithm>

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUrlQuery>

namespace hxui {

using namespace update;

namespace {
constexpr int kPerPage = 100;
}

HxReleaseNotes::HxReleaseNotes(QObject *parent) : QObject(parent), net_(new QNetworkAccessManager(this)) {}

HxReleaseNotes::~HxReleaseNotes() {
    if (reply_)
        reply_->abort();
}

QUrl HxReleaseNotes::effectiveUrl(int page) const {
    const QString env = urlEnv_.isEmpty() ? QString() : qEnvironmentVariable(urlEnv_.toUtf8().constData());
    if (!env.isEmpty())
        return QUrl(env);
    if (!releaseUrl_.isEmpty())
        return releaseUrl_;
    QUrl url(QStringLiteral("%1/repos/%2/%3/releases").arg(githubApiBase(), owner_, repo_));
    QUrlQuery q;
    q.addQueryItem(QStringLiteral("per_page"), QString::number(kPerPage));
    q.addQueryItem(QStringLiteral("page"), QString::number(page));
    url.setQuery(q);
    return url;
}

QString HxReleaseNotes::cacheFile() const {
    const QString name = owner_.isEmpty() && repo_.isEmpty() ? QStringLiteral("default") : owner_ + QLatin1Char('-') + repo_;
    return QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + QStringLiteral("/releases-") + name +
           QStringLiteral(".json");
}

bool HxReleaseNotes::loadCache() {
    QFile f(cacheFile());
    if (!f.open(QIODevice::ReadOnly))
        return false;
    all_ = parseReleases(f.readAll(), tagPrefix_, revisionTag_);
    if (all_.isEmpty())
        return false;
    message_ = tr("上次获取于 %1").arg(QFileInfo(f).lastModified().toString(QStringLiteral("yyyy-MM-dd HH:mm")));
    state_ = QStringLiteral("ready");
    emit changed();
    return true;
}

void HxReleaseNotes::refresh() {
    if (state_ == QLatin1String("loading"))
        return;
    if (all_.isEmpty())
        loadCache();
    pending_ = {};
    state_ = QStringLiteral("loading");
    message_ = tr("正在获取更新日志…");
    emit changed();
    // the quota is per exit IP and shared by every HX app: while it is out, read the releases feed instead
    const bool api = effectiveUrl(1).host() == QUrl(githubApiBase()).host() && effectiveUrl(1).scheme().startsWith(QLatin1String("http"));
    if (const qint64 until = api && githubToken().isEmpty() ? apiBlockedUntil(QDateTime::currentSecsSinceEpoch()) : 0)
        return fetchFeed(apiBlockedText(until));
    fetch(1);
}

QString HxReleaseNotes::etagFile() const { return cacheFile() + QStringLiteral(".etag"); }

// github.com/<o>/<r>/releases.atom: the newest 10 releases, no API quota. Merged over the cache, newest first.
void HxReleaseNotes::fetchFeed(const QString &why) {
    if (owner_.isEmpty() || repo_.isEmpty())
        return finish(all_.isEmpty() ? QStringLiteral("error") : QStringLiteral("ready"),
                      all_.isEmpty() ? tr("获取更新日志失败: ") + why : tr("%1; 显示的是缓存").arg(why));
    QNetworkRequest req(releasesFeedUrl(owner_, repo_));
    req.setHeader(QNetworkRequest::UserAgentHeader, repo_.toLower() + QLatin1Char('/') + currentVersion_);
    req.setRawHeader("Accept", "application/atom+xml");
    req.setTransferTimeout(30000);
    reply_ = net_->get(req);
    connect(reply_, &QNetworkReply::finished, this, [this, why, r = reply_.data()] {
        r->deleteLater();
        const QList<Release> feed = r->error() == QNetworkReply::NoError ? parseReleasesFeed(r->readAll(), tagPrefix_, revisionTag_)
                                                                          : QList<Release>{};
        if (feed.isEmpty())
            return finish(all_.isEmpty() ? QStringLiteral("error") : QStringLiteral("ready"),
                          all_.isEmpty() ? tr("获取更新日志失败: ") + why : tr("%1; 显示的是缓存").arg(why));
        // the feed's bodies are rebuilt from HTML, the cache's are the original Markdown: keep the cache's
        QList<Release> merged = all_;
        for (const Release &f : feed) {
            const bool known = std::any_of(merged.cbegin(), merged.cend(), [&f](const Release &c) { return c.tag == f.tag; });
            if (!known)
                merged << f;
        }
        std::stable_sort(merged.begin(), merged.end(), [](const Release &a, const Release &b) {
            return compareVersions(*parseVersion(a.version), *parseVersion(b.version)) > 0;
        });
        all_ = merged;
        finish(QStringLiteral("ready"), tr("%1; 最近的版本改从 releases.atom 读取").arg(why));
    });
}

void HxReleaseNotes::fetch(int page) {
    QNetworkRequest req(effectiveUrl(page));
    // a 304 to If-None-Match costs no quota: only the first page, the one that changes, carries it
    if (page == 1 && !all_.isEmpty()) {
        QFile tag(etagFile());
        if (tag.open(QIODevice::ReadOnly))
            req.setRawHeader("If-None-Match", tag.readAll().trimmed());
    }
    req.setHeader(QNetworkRequest::UserAgentHeader, (repo_.isEmpty() ? QStringLiteral("hxui") : repo_.toLower()) +
                                                        QLatin1Char('/') + currentVersion_);
    req.setRawHeader("Accept", "application/vnd.github+json");
    req.setTransferTimeout(30000);
    const QByteArray token = githubToken();
    if (req.url().host() == QLatin1String("api.github.com") && !token.isEmpty())
        req.setRawHeader("Authorization", "Bearer " + token);
    reply_ = net_->get(req);
    connect(reply_, &QNetworkReply::finished, this, [this, page, r = reply_.data()] { onPage(r, page); });
}

void HxReleaseNotes::onPage(QNetworkReply *reply, int page) {
    reply->deleteLater();
    const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (status == 304) // unchanged since the cached answer
        return finish(QStringLiteral("ready"), QString());
    if (const qint64 until = rateLimitedUntil(reply, QDateTime::currentSecsSinceEpoch())) {
        setApiBlockedUntil(until);
        qWarning("[update] %s", qPrintable(apiBlockedText(until)));
        return fetchFeed(apiBlockedText(until));
    }
    if (reply->error() != QNetworkReply::NoError) {
        const QString why = replyErrorText(reply);
        return finish(all_.isEmpty() ? QStringLiteral("error") : QStringLiteral("ready"),
                      all_.isEmpty() ? tr("获取更新日志失败: ") + why : tr("获取失败 (%1), 显示的是缓存").arg(why));
    }
    if (page == 1)
        etag_ = reply->rawHeader("ETag");
    const QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
    const QJsonArray items = doc.isObject() ? QJsonArray{doc.object()} : doc.array();
    for (const QJsonValue &v : items)
        pending_.append(v);
    const bool paged = effectiveUrl(1) != effectiveUrl(2);
    if (paged && items.size() >= kPerPage && page < maxPages_)
        return fetch(page + 1);

    const QByteArray json = QJsonDocument(pending_).toJson(QJsonDocument::Compact);
    all_ = parseReleases(json, tagPrefix_, revisionTag_);
    QDir().mkpath(QFileInfo(cacheFile()).absolutePath());
    QSaveFile out(cacheFile());
    if (out.open(QIODevice::WriteOnly)) {
        out.write(json);
        out.commit();
    }
    QFile tag(etagFile());
    if (etag_.isEmpty())
        tag.remove();
    else if (tag.open(QIODevice::WriteOnly | QIODevice::Truncate))
        tag.write(etag_);
    finish(QStringLiteral("ready"), all_.isEmpty() ? tr("还没有发布过版本") : QString());
}

void HxReleaseNotes::finish(const QString &state, const QString &message) {
    if (state == QLatin1String("error"))
        qWarning("[update] %s", qPrintable(message));
    state_ = state;
    message_ = message;
    emit changed();
}

QList<Release> HxReleaseNotes::shown() const {
    QList<Release> out;
    for (const Release &r : all_)
        if (allowPrerelease_ || !r.prerelease || r.version == currentVersion_)
            out.append(r);
    return out;
}

QVariantMap HxReleaseNotes::toMap(const Release &r) const {
    return {{QStringLiteral("tag"), r.tag},
            {QStringLiteral("version"), r.version},
            {QStringLiteral("name"), r.name},
            {QStringLiteral("date"), r.published.isValid() ? r.published.toLocalTime().toString(QStringLiteral("yyyy-MM-dd")) : QString()},
            {QStringLiteral("body"), r.body},
            {QStringLiteral("url"), r.url},
            {QStringLiteral("prerelease"), r.prerelease},
            {QStringLiteral("current"), r.version == currentVersion_},
            {QStringLiteral("newer"), isNewer(r.version, currentVersion_)}};
}

QVariantList HxReleaseNotes::releases() const {
    QVariantList out;
    for (const Release &r : shown())
        out.append(toMap(r));
    return out;
}

QStringList HxReleaseNotes::versions() const {
    QStringList out;
    for (const Release &r : shown())
        out.append(r.version);
    return out;
}

QString HxReleaseNotes::latest() const {
    const QList<Release> list = shown();
    return list.isEmpty() ? QString() : list.constFirst().version;
}

QVariantList HxReleaseNotes::between(const QString &from, const QString &to) const {
    QVariantList out;
    for (const Release &r : releasesBetween(shown(), from, to))
        out.append(toMap(r));
    return out;
}

QString HxReleaseNotes::summary(const QString &from, const QString &to) const {
    return summarize(releasesBetween(shown(), from, to));
}

QString HxReleaseNotes::floorVersion(const QString &version) const {
    const auto want = parseVersion(version);
    if (!want)
        return {};
    for (const Release &r : shown()) // newest first
        if (const auto v = parseVersion(r.version); v && compareVersions(*v, *want) <= 0)
            return r.version;
    return {};
}

} // namespace hxui
