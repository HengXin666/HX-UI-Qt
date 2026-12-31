#include "updater.h"

#include "github.h"
#include "installer.h"
#include "swap_guard.h"
#include "version.h"

#include <QCoreApplication>
#include <QDir>
#include <QDateTime>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkProxy>
#include <QNetworkReply>
#include <QProcess>
#include <QRegularExpression>
#include <QSettings>
#include <QTimer>

namespace hxui {

using namespace update;

namespace {

constexpr qint64 kCheckInterval = 24 * 3600;

// launched through a symlink, the versioned file it points at is what gets replaced
QString resolvedAppImage() {
    const QString env = qEnvironmentVariable("APPIMAGE");
    if (env.isEmpty())
        return {};
    const QString real = QFileInfo(env).canonicalFilePath();
    return real.isEmpty() ? env : real;
}

QString xdgDir(const char *var, const QString &fallback) {
    const QString v = qEnvironmentVariable(var);
    return v.isEmpty() ? QDir::homePath() + fallback : v;
}
const QString kRateLimited = QStringLiteral("GitHub 接口达到访问次数上限 (未登录每小时 60 次)");

} // namespace

HxUpdater::HxUpdater(QObject *parent)
    : QObject(parent), appImage_(resolvedAppImage()), net_(new QNetworkAccessManager(this)) {}

HxUpdater::~HxUpdater() {
    if (reply_)
        reply_->abort();
    if (part_.isOpen())
        part_.remove();
}

QUrl HxUpdater::effectiveReleaseUrl() const {
    const QString env = urlEnv_.isEmpty() ? QString() : qEnvironmentVariable(urlEnv_.toUtf8().constData());
    if (!env.isEmpty())
        return QUrl(env);
    if (!releaseUrl_.isEmpty())
        return releaseUrl_;
    const bool list = !tagPrefix_.isEmpty() && tagPrefix_ != QLatin1String("v");
    return QUrl(QStringLiteral("https://api.github.com/repos/%1/%2/releases%3")
                    .arg(owner_, repo_, list ? QStringLiteral("?per_page=30") : QStringLiteral("/latest")));
}

QString HxUpdater::wantedAsset() const {
    QString pattern = assetPattern_;
    pattern.replace(QLatin1String("{repo}"), repo_);
    return assetName(pattern, latest_, latestTag_);
}

QString HxUpdater::unsupportedReason() const {
    if (appImage_.isEmpty())
        return tr("只有 AppImage 能自动更新; 源码构建请用 git 更新");
    const QFileInfo f(appImage_);
    if (!f.isFile() || !QFileInfo(f.absolutePath()).isWritable())
        return tr("AppImage 所在目录不可写: ") + f.absolutePath();
    return {};
}

HxUpdater::State HxUpdater::stateValue() const {
    return state_ == State::Idle && !supported() ? State::Unsupported : state_;
}

QString HxUpdater::state() const {
    switch (stateValue()) {
    case State::Idle: return QStringLiteral("idle");
    case State::Unsupported: return QStringLiteral("unsupported");
    case State::Checking: return QStringLiteral("checking");
    case State::Latest: return QStringLiteral("latest");
    case State::Available: return QStringLiteral("available");
    case State::Downloading: return QStringLiteral("downloading");
    case State::Ready: return QStringLiteral("ready");
    case State::Error: return QStringLiteral("error");
    }
    return {};
}

QString HxUpdater::message() const {
    return stateValue() == State::Unsupported && message_.isEmpty() ? unsupportedReason() : message_;
}

void HxUpdater::setState(State s, const QString &message) {
    state_ = s;
    message_ = message;
    emit changed();
}

void HxUpdater::fail(const QString &message) {
    qWarning("[update] %s", qPrintable(message));
    if (part_.isOpen())
        part_.remove();
    setState(State::Error, message);
}

void HxUpdater::setReleaseUrl(const QUrl &url) {
    if (url == releaseUrl_)
        return;
    releaseUrl_ = url;
    emit configChanged();
}

void HxUpdater::setAppImage(const QString &path) {
    if (path == appImage_)
        return;
    appImage_ = path;
    emit configChanged();
    emit changed(); // supported / state may flip
}

void HxUpdater::setSettingsGroup(const QString &group) {
    if (group == settingsGroup_)
        return;
    settingsGroup_ = group;
    if (!group.isEmpty()) {
        QSettings s;
        s.beginGroup(group);
        autoCheck_ = s.value(QStringLiteral("autoCheck"), autoCheck_).toBool();
        autoInstall_ = s.value(QStringLiteral("autoInstall"), autoInstall_).toBool();
        lastCheck_ = s.value(QStringLiteral("lastCheck"), lastCheck_).toLongLong();
        emit prefsChanged();
    }
    emit configChanged();
}

void HxUpdater::savePrefs() {
    emit prefsChanged();
    if (settingsGroup_.isEmpty())
        return;
    QSettings s;
    s.beginGroup(settingsGroup_);
    s.setValue(QStringLiteral("autoCheck"), autoCheck_);
    s.setValue(QStringLiteral("autoInstall"), autoInstall_);
    s.setValue(QStringLiteral("lastCheck"), lastCheck_);
}

void HxUpdater::setAutoCheck(bool on) {
    if (autoCheck_ != on) {
        autoCheck_ = on;
        savePrefs();
    }
}
void HxUpdater::setAutoInstall(bool on) {
    if (autoInstall_ != on) {
        autoInstall_ = on;
        savePrefs();
    }
}
void HxUpdater::setLastCheck(qint64 secs) {
    if (lastCheck_ != secs) {
        lastCheck_ = secs;
        savePrefs();
    }
}

QNetworkRequest HxUpdater::request(const QUrl &url) const {
    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader,
                  (repo_.isEmpty() ? QStringLiteral("hxui") : repo_.toLower()) + QLatin1Char('/') + currentVersion_);
    req.setRawHeader("Accept", "application/vnd.github+json");
    req.setTransferTimeout(30000);
    // the token goes to the release API only, never along a download redirect to another host
    const QByteArray token = githubToken();
    if (url == effectiveReleaseUrl() && url.host().endsWith(QLatin1String("github.com")) && !token.isEmpty())
        req.setRawHeader("Authorization", "Bearer " + token);
    return req;
}

void HxUpdater::setProxy(const QString &hostPort) {
    const QString value = hostPort.trimmed();
    if (value == proxy_) return;
    const qsizetype colon = value.lastIndexOf(QLatin1Char(':'));
    bool ok = false;
    const int port = colon > 0 ? value.mid(colon + 1).toInt(&ok) : 0;
    if (value.isEmpty() || !ok || port <= 0 || port > 65535) {
        proxy_.clear();
        net_->setProxy(QNetworkProxy(QNetworkProxy::DefaultProxy));
    } else {
        proxy_ = value;
        net_->setProxy(QNetworkProxy(QNetworkProxy::HttpProxy, value.left(colon), quint16(port)));
    }
    emit configChanged();
}

QNetworkReply *HxUpdater::get(const QUrl &url) { return net_->get(request(url)); }

void HxUpdater::checkOnStartup() {
    if (!supported() || !autoCheck_)
        return;
    if (QDateTime::currentSecsSinceEpoch() - lastCheck_ < kCheckInterval)
        return;
    QTimer::singleShot(startupDelayMs_, this, [this] {
        if (state_ == State::Idle)
            check();
    });
}

void HxUpdater::check() {
    if (!supported() || state_ == State::Checking || state_ == State::Downloading || state_ == State::Ready)
        return;
    setState(State::Checking, tr("正在检查更新…"));
    // The releases feed and download pages cost no API quota, so they come first; the API is used when the
    // caller pinned a release URL, when a token is set, or when the feed could not be read.
    const bool pinned = !releaseUrl_.isEmpty() ||
                        (!urlEnv_.isEmpty() && !qEnvironmentVariable(urlEnv_.toUtf8().constData()).isEmpty());
    if (pinned || !githubToken().isEmpty() || owner_.isEmpty() || repo_.isEmpty())
        return checkApi();
    checkFeed();
}

void HxUpdater::checkApi() {
    reply_ = get(effectiveReleaseUrl());
    connect(reply_, &QNetworkReply::finished, this, [this, r = reply_.data()] { onRelease(r); });
}

void HxUpdater::checkFeed() {
    QNetworkRequest req = request(releasesFeedUrl(owner_, repo_));
    req.setRawHeader("Accept", "application/atom+xml");
    reply_ = net_->get(req);
    connect(reply_, &QNetworkReply::finished, this, [this, r = reply_.data()] {
        r->deleteLater();
        if (r->error() != QNetworkReply::NoError) {
            qWarning("[update] releases feed failed (%s), asking the API", qPrintable(r->errorString()));
            return checkApi();
        }
        QString tag;
        for (const QString &t : tagsFromReleasesFeed(r->readAll())) {
            const QString v = versionFromTag(t, tagPrefix_.isEmpty() ? QStringLiteral("v") : tagPrefix_);
            const auto parsed = parseVersion(v);
            if (!parsed || (!parsed->pre.isEmpty() && !allowPrerelease_))
                continue;
            tag = t;
            break;
        }
        if (tag.isEmpty()) {
            qWarning("[update] no matching tag in the releases feed, asking the API");
            return checkApi();
        }
        if (!takeTag(tag, QStringLiteral("https://github.com/%1/%2/releases/tag/%3").arg(owner_, repo_, tag)))
            return;
        assetUrl_ = webAssetUrl(owner_, repo_, tag, wantedAsset());
        sumsUrl_ = webAssetUrl(owner_, repo_, tag, sumsName_);
        offer(tag);
    });
}

QJsonObject HxUpdater::pickRelease(const QByteArray &body) const {
    const QJsonDocument doc = QJsonDocument::fromJson(body);
    if (doc.isObject())
        return doc.object();
    // a release list (newest first): first published release whose tag has our prefix
    for (const QJsonValue &v : doc.array()) {
        const QJsonObject o = v.toObject();
        if (o.value(QStringLiteral("draft")).toBool())
            continue;
        if (o.value(QStringLiteral("prerelease")).toBool() && !allowPrerelease_)
            continue;
        if (!versionFromTag(o.value(QStringLiteral("tag_name")).toString(), tagPrefix_).isEmpty())
            return o;
    }
    return {};
}

void HxUpdater::onRelease(QNetworkReply *reply) {
    reply->deleteLater();
    if (isRateLimited(reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt()))
        return checkWeb();
    if (reply->error() != QNetworkReply::NoError)
        return fail(tr("检查更新失败: ") + reply->errorString());
    const QJsonObject rel = pickRelease(reply->readAll());
    if (rel.isEmpty())
        return fail(tr("没有找到可用的 Release") +
                    (tagPrefix_.size() > 1 ? QStringLiteral(" (tag 前缀 %1)").arg(tagPrefix_) : QString()));
    const QString tag = rel.value(QStringLiteral("tag_name")).toString();
    if (!takeTag(tag, rel.value(QStringLiteral("html_url")).toString()))
        return;
    const QString want = wantedAsset();
    for (const QJsonValue &a : rel.value(QStringLiteral("assets")).toArray()) {
        const QJsonObject o = a.toObject();
        const QString name = o.value(QStringLiteral("name")).toString();
        const QUrl url(o.value(QStringLiteral("browser_download_url")).toString());
        if (name == want) {
            assetUrl_ = url;
            assetSize_ = o.value(QStringLiteral("size")).toInteger(-1);
        } else if (name == sumsName_) {
            sumsUrl_ = url;
        }
    }
    offer(tag);
}

// Rate limited: the web page releases/latest redirects to releases/tag/<tag>; assets use fixed names
void HxUpdater::checkWeb() {
    const QUrl web = webReleaseUrl(effectiveReleaseUrl());
    if (web.isEmpty())
        return fail(kRateLimited + tr(", 请稍后再试"));
    reply_ = net_->head(request(web));
    connect(reply_, &QNetworkReply::finished, this, [this, web, r = reply_.data()] {
        r->deleteLater();
        const QString tag = tagFromReleaseUrl(r->url());
        if (r->error() != QNetworkReply::NoError || tag.isEmpty())
            return fail(kRateLimited + tr(", 改从网页获取也失败 (%1); 请稍后再试, 或设置环境变量 GITHUB_TOKEN")
                                           .arg(r->error() != QNetworkReply::NoError ? r->errorString()
                                                                                     : tr("没找到版本号")));
        if (!takeTag(tag, r->url().toString()))
            return;
        assetUrl_ = assetDownloadUrl(web, tag, wantedAsset());
        sumsUrl_ = assetDownloadUrl(web, tag, sumsName_);
        offer(tag);
    });
}

bool HxUpdater::takeTag(const QString &tag, const QString &notesUrl) {
    setLastCheck(QDateTime::currentSecsSinceEpoch());
    const auto v = parseVersion(versionFromTag(tag, tagPrefix_));
    if (!v) {
        fail(tr("Release 的版本号看不懂: ") + tag);
        return false;
    }
    latest_ = formatVersion(*v);
    latestTag_ = tag;
    notesUrl_ = notesUrl;
    if (!isNewer(latest_, currentVersion_)) {
        setState(State::Latest, tr("已是最新版本 ") + currentVersion_);
        return false;
    }
    if (isRejected(swapRecord(), latest_)) {
        setState(State::Latest, tr("%1 上次换上后没有通过启动检查, 已回滚; 继续使用 %2").arg(latest_, currentVersion_));
        return false;
    }
    assetUrl_.clear();
    sumsUrl_.clear();
    assetSize_ = -1;
    return true;
}

void HxUpdater::offer(const QString &tag) {
    if (assetUrl_.isEmpty() || sumsUrl_.isEmpty())
        return fail(tr("Release %1 缺少 %2 或 %3").arg(tag, wantedAsset(), sumsName_));
    setState(State::Available, tr("发现新版本 ") + latest_);
    if (autoInstall_)
        install();
}

void HxUpdater::install() {
    if (state_ != State::Available && !(state_ == State::Error && !assetUrl_.isEmpty()))
        return;
    progress_ = 0;
    emit progressChanged();
    setState(State::Downloading, tr("正在下载 ") + latest_);
    reply_ = get(sumsUrl_);
    connect(reply_, &QNetworkReply::finished, this, [this, r = reply_.data()] { onSums(r); });
}

void HxUpdater::onSums(QNetworkReply *reply) {
    reply->deleteLater();
    if (reply->error() != QNetworkReply::NoError)
        return fail(tr("下载校验文件失败: ") + reply->errorString());
    expectedSha_ = parseSha256Sums(reply->readAll()).value(wantedAsset());
    if (expectedSha_.isEmpty())
        return fail(tr("%1 里没有 %2").arg(sumsName_, wantedAsset()));

    // the temporary file sits in the same directory so the final rename is atomic
    const QFileInfo cur(appImage_);
    part_.setFileName(cur.absolutePath() + QStringLiteral("/.") + wantedAsset() + QStringLiteral(".part"));
    if (!part_.open(QIODevice::WriteOnly | QIODevice::Truncate))
        return fail(tr("无法写入 ") + part_.fileName());
    hash_.reset();
    reply_ = get(assetUrl_);
    connect(reply_, &QNetworkReply::readyRead, this, [this, r = reply_.data()] {
        const QByteArray chunk = r->readAll();
        hash_.addData(chunk);
        if (part_.write(chunk) != chunk.size())
            r->abort();
    });
    connect(reply_, &QNetworkReply::downloadProgress, this, [this](qint64 got, qint64 total) {
        if (total <= 0)
            total = assetSize_;
        progress_ = total > 0 ? double(got) / double(total) : 0;
        emit progressChanged();
    });
    connect(reply_, &QNetworkReply::finished, this, &HxUpdater::onDownloaded);
}

void HxUpdater::onDownloaded() {
    QNetworkReply *r = reply_;
    r->deleteLater();
    const QByteArray rest = r->readAll();
    hash_.addData(rest);
    const bool written = part_.write(rest) == rest.size() && part_.flush();
    if (r->error() != QNetworkReply::NoError)
        return fail(tr("下载失败: ") + r->errorString());
    if (!written)
        return fail(tr("写入失败 (磁盘满了?): ") + part_.fileName());
    const QByteArray got = hash_.result().toHex();
    if (got != expectedSha_)
        return fail(tr("校验不符, 已丢弃下载: 期望 %1, 实际 %2")
                        .arg(QString::fromLatin1(expectedSha_), QString::fromLatin1(got)));
    part_.close();

    const QString oldPath = QFileInfo(appImage_).absoluteFilePath();
    const InstallResult res = installAppImage(part_.fileName(), oldPath, currentVersion_, latest_, assetPrefix());
    if (!res.error.isEmpty()) {
        QFile::remove(part_.fileName());
        return fail(res.error);
    }
    installedPath_ = res.newPath;
    const QString link = stableLink_.isEmpty() ? QString()
                                               : QDir(QFileInfo(oldPath).absolutePath()).filePath(stableLink_);
    const bool linked = !link.isEmpty() && repointStableLink(link, oldPath, res.newPath);
    repointDesktopFiles(expandedDesktopFiles(), oldPath, res.newPath);
    // the new build counts its starts and confirms itself (swap_guard.h); unconfirmed, it is rolled back
    const SwapRecord record{.app = guardApp(), .live = linked ? link : res.newPath, .installed = res.newPath,
                            .previous = res.backupPath, .restore = oldPath, .from = currentVersion_, .to = latest_,
                            .desktopFiles = expandedDesktopFiles()};
    QString recordError;
    if (!markSwapPending(swapRecord(), record, &recordError))
        qWarning("[update] swap record not written: %s", qPrintable(recordError));
    emit installed(oldPath, res.newPath);
    qInfo("[update] installed %s (backup %s)", qPrintable(res.newPath), qPrintable(res.backupPath));
    progress_ = 1;
    emit progressChanged();
    setState(State::Ready, tr("已更新到 %1, 重启后生效").arg(latest_));
}

void HxUpdater::restart() {
    if (state_ != State::Ready)
        return;
    emit restartRequested(installedPath_);
    if (handleRestart_ && startDetachedClean(installedPath_, QCoreApplication::arguments().mid(1)))
        QCoreApplication::quit();
}

bool HxUpdater::startDetachedClean(const QString &path, const QStringList &args) {
    QProcess p;
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    for (const char *k : {"LD_LIBRARY_PATH", "QT_PLUGIN_PATH", "QML_IMPORT_PATH", "QML2_IMPORT_PATH", "APPDIR",
                          "APPIMAGE", "ARGV0", "OWD"})
        env.remove(QString::fromLatin1(k));
    p.setProgram(path);
    p.setArguments(args);
    p.setProcessEnvironment(env);
    return p.startDetached();
}

// literal part of the asset pattern before the first placeholder
QString HxUpdater::assetPrefix() const {
    QString prefix = assetPattern_;
    prefix.replace(QLatin1String("{repo}"), repo_);
    return prefix.section(QLatin1Char('{'), 0, 0);
}

QString HxUpdater::guardApp() const {
    const QString app = assetPrefix().remove(QRegularExpression(QStringLiteral("[-_.]+$")));
    return app.isEmpty() ? repo_ : app;
}

QString HxUpdater::swapRecord() const {
    if (appImage_.isEmpty())
        return {};
    return swapRecordPath(QFileInfo(appImage_).absolutePath(), guardApp());
}

QStringList HxUpdater::expandedDesktopFiles() const {
    QStringList out;
    for (QString f : desktopFiles_) {
        f.replace(QLatin1String("{config}"), xdgDir("XDG_CONFIG_HOME", QStringLiteral("/.config")));
        f.replace(QLatin1String("{data}"), xdgDir("XDG_DATA_HOME", QStringLiteral("/.local/share")));
        f.replace(QLatin1String("{home}"), QDir::homePath());
        out << f;
    }
    return out;
}

} // namespace hxui
