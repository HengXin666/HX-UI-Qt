#include "release_feed.h"

#include "github.h"
#include "version.h"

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
    QUrl url(QStringLiteral("https://api.github.com/repos/%1/%2/releases").arg(owner_, repo_));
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
    fetch(1);
}

void HxReleaseNotes::fetch(int page) {
    QNetworkRequest req(effectiveUrl(page));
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
    if (reply->error() != QNetworkReply::NoError) {
        const QString why = isRateLimited(status) ? tr("GitHub 接口达到访问次数上限, 稍后再试") : reply->errorString();
        return finish(all_.isEmpty() ? QStringLiteral("error") : QStringLiteral("ready"),
                      all_.isEmpty() ? tr("获取更新日志失败: ") + why : tr("获取失败 (%1), 显示的是缓存").arg(why));
    }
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
