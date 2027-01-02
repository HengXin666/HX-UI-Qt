// HxUpdater: GitHub-Release AppImage self-updater. Finds the newest release, downloads the AppImage and
// SHA256SUMS, verifies the hash and swaps the file in place (old one kept in .old/), then offers a restart.
// Part of HxUpdateCore (no QML dependency); the HxUi module registers it for QML in update_qml.h.
//
// Generalised from HXLoLi-Studio's src/update/updater.{h,cpp} (same states, messages and behaviour):
// the repository, asset name pattern, tag prefix, checksum file name and the test URL variable are
// properties instead of constants, and the preferences can persist themselves through QSettings.
//
// QML:
//   HxUpdater {
//       id: updater
//       owner: "BileCig518"; repo: "HXLoLi-Studio"
//       currentVersion: Qt.application.version
//       assetPattern: "HXLoLi_Studio-{version}-{arch}.AppImage"
//       urlEnv: "HXLOLI_STUDIO_UPDATE_URL"     // a fake release (http or file URL) for tests
//       settingsGroup: "update"                // persist autoCheck / autoInstall / lastCheck
//       Component.onCompleted: checkOnStartup()
//   }
//   UpdateStatus { updater: updater }
//
// Release lookup, cheapest first: github.com/<o>/<r>/releases.atom, then (for tagPrefix "" or "v") the redirect of
// github.com/<o>/<r>/releases/latest; neither is the API, so neither has its 60-an-hour limit. The API
// (/releases/latest, or /releases for a monorepo prefix such as "hx-pxy-v1.2.0") is asked only when those fail, when
// a token is set, or when releaseUrl / urlEnv pin a URL. A rate-limited answer is remembered for every HX app
// (github.h apiBlockedUntil) and the API is not asked again before X-RateLimit-Reset / Retry-After. Messages say
// 网络不通 when no server answered, and the quota with the time it returns when GitHub refused.
// A test URL may return either shape.
//
// Install side: $APPIMAGE is resolved through symlinks, so the versioned file is what gets replaced.
// stableLink names a symlink next to it (e.g. "MyApp.AppImage", made by an install script) that is
// repointed to the new file when it pointed at the old one; desktopFiles (autostart entries, menu
// entries; {config} {data} {home} expand to the XDG directories) get the old path replaced by the new.
// Then a pending swap record is written (swapRecord(), swap_guard.h) for the new build to confirm or roll back.
#pragma once

#include <QCryptographicHash>
#include <QFile>
#include <QJsonObject>
#include <QObject>
#include <QPointer>
#include <QStringList>
#include <QUrl>

class QNetworkAccessManager;
class QNetworkReply;
class QNetworkRequest;

namespace hxui {

class HxUpdater : public QObject {
    Q_OBJECT
    // configuration
    Q_PROPERTY(QString owner MEMBER owner_ NOTIFY configChanged)
    Q_PROPERTY(QString repo MEMBER repo_ NOTIFY configChanged)
    Q_PROPERTY(QString currentVersion MEMBER currentVersion_ NOTIFY configChanged)
    Q_PROPERTY(QString assetPattern MEMBER assetPattern_ NOTIFY configChanged)
    Q_PROPERTY(QString tagPrefix MEMBER tagPrefix_ NOTIFY configChanged)
    Q_PROPERTY(QString sumsName MEMBER sumsName_ NOTIFY configChanged)
    Q_PROPERTY(QString urlEnv MEMBER urlEnv_ NOTIFY configChanged)
    Q_PROPERTY(QUrl releaseUrl READ releaseUrl WRITE setReleaseUrl NOTIFY configChanged)
    Q_PROPERTY(QString appImage READ appImage WRITE setAppImage NOTIFY configChanged)
    Q_PROPERTY(QStringList desktopFiles MEMBER desktopFiles_ NOTIFY configChanged)
    Q_PROPERTY(QString stableLink MEMBER stableLink_ NOTIFY configChanged)
    // builds of this app kept in .old/ after an install (the one just replaced included)
    Q_PROPERTY(int keepOld MEMBER keepOld_ NOTIFY configChanged)
    Q_PROPERTY(bool allowPrerelease MEMBER allowPrerelease_ NOTIFY configChanged)
    // "r": a tag whose only pre-release part is r<N> (v0.1.0-r21, rolling builds of main) is a release, r9 < r10
    Q_PROPERTY(QString revisionTag MEMBER revisionTag_ NOTIFY configChanged)
    Q_PROPERTY(bool handleRestart MEMBER handleRestart_ NOTIFY configChanged)
    Q_PROPERTY(int startupDelay MEMBER startupDelayMs_ NOTIFY configChanged)
    Q_PROPERTY(QString settingsGroup READ settingsGroup WRITE setSettingsGroup NOTIFY configChanged)
    // INI file for the preferences (e.g. ~/.config/<app>/update.ini) instead of the application's QSettings;
    // needs settingsGroup too
    Q_PROPERTY(QString settingsFile READ settingsFile WRITE setSettingsFile NOTIFY configChanged)
    // HTTP proxy "host:port" for the check and the download; empty uses the application proxy
    Q_PROPERTY(QString proxy READ proxy WRITE setProxy NOTIFY configChanged)
    // state
    Q_PROPERTY(QString state READ state NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QString latest READ latest NOTIFY changed)
    Q_PROPERTY(QString notesUrl READ notesUrl NOTIFY changed)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(bool supported READ supported NOTIFY changed)
    // preferences
    Q_PROPERTY(bool autoCheck READ autoCheck WRITE setAutoCheck NOTIFY prefsChanged)
    Q_PROPERTY(bool autoInstall READ autoInstall WRITE setAutoInstall NOTIFY prefsChanged)
    Q_PROPERTY(qint64 lastCheck READ lastCheck WRITE setLastCheck NOTIFY prefsChanged)
    // checkOnStartup checks when the last check is this old; 0 checks at every start
    Q_PROPERTY(int checkIntervalHours READ checkIntervalHours WRITE setCheckIntervalHours NOTIFY prefsChanged)
public:
    enum class State { Idle, Unsupported, Checking, Latest, Available, Downloading, Ready, Error };
    Q_ENUM(State)

    explicit HxUpdater(QObject *parent = nullptr);
    ~HxUpdater() override;

    // urlEnv's value when set, else releaseUrl when set, else the GitHub API URL for owner/repo
    QUrl effectiveReleaseUrl() const;

    // Checks when autoCheck is on and the last check is checkIntervalHours old, after startupDelay ms
    Q_INVOKABLE void checkOnStartup();
    Q_INVOKABLE void check();
    Q_INVOKABLE void install();
    // Emits restartRequested; with handleRestart (default) also starts the new file and quits
    Q_INVOKABLE void restart();
    // Start an AppImage detached without this AppImage's runtime variables (LD_LIBRARY_PATH, APPDIR,
    // QT_PLUGIN_PATH, ...), so the new file does not load the old mount's libraries. restart() uses it.
    static bool startDetachedClean(const QString &path, const QStringList &args = {});
    // desktopFiles with {config}, {data} and {home} expanded ($XDG_CONFIG_HOME, $XDG_DATA_HOME, $HOME)
    QStringList expandedDesktopFiles() const;
    // The swap record install() writes (swap_guard.h): <AppImage dir>/.old/<asset prefix>.swap.json. The new build
    // calls guardStartup() and confirmSwap() on it; a version rolled back there is not offered again.
    Q_INVOKABLE QString swapRecord() const;
    // The asset pattern's literal prefix without its trailing separator ("HX-MiteMite"), else repo
    QString guardApp() const;

    State stateValue() const;
    QString state() const;
    QString message() const;
    QString latest() const { return latest_; }
    QString proxy() const { return proxy_; }
    void setProxy(const QString &hostPort);
    QString notesUrl() const { return notesUrl_; }
    double progress() const { return progress_; }
    bool supported() const { return unsupportedReason().isEmpty(); }
    QString installedPath() const { return installedPath_; }
    QUrl releaseUrl() const { return releaseUrl_; }
    void setReleaseUrl(const QUrl &url);
    QString appImage() const { return appImage_; }
    void setAppImage(const QString &path);
    QString settingsGroup() const { return settingsGroup_; }
    void setSettingsGroup(const QString &group);
    QString settingsFile() const { return settingsFile_; }
    void setSettingsFile(const QString &path);
    int checkIntervalHours() const { return checkIntervalHours_; }
    void setCheckIntervalHours(int hours);
    bool autoCheck() const { return autoCheck_; }
    void setAutoCheck(bool on);
    bool autoInstall() const { return autoInstall_; }
    void setAutoInstall(bool on);
    qint64 lastCheck() const { return lastCheck_; }
    void setLastCheck(qint64 secs);

signals:
    void configChanged();
    void changed();
    void progressChanged();
    void prefsChanged();
    // the new version is installed; quit this process and start `path`
    void restartRequested(const QString &path);
    // the new file is in place (stable link and .desktop files repointed)
    void installed(const QString &oldPath, const QString &newPath);

private:
    QString unsupportedReason() const;
    QString wantedAsset() const;
    QString assetPrefix() const;
    void setState(State s, const QString &message = {});
    void onRelease(QNetworkReply *reply);
    QJsonObject pickRelease(const QByteArray &body) const;
    void checkWeb();
    void checkFeed();
    void checkApi(bool webTried);
    bool takeTag(const QString &tag, const QString &notesUrl);
    void offer(const QString &tag);
    void onSums(QNetworkReply *reply);
    void onDownloaded();
    void fail(const QString &message);
    void savePrefs();
    void loadPrefs();
    QNetworkRequest request(const QUrl &url) const;
    QNetworkReply *get(const QUrl &url);

    QString owner_, repo_, currentVersion_;
    QString assetPattern_ = QStringLiteral("{repo}-{version}-{arch}.AppImage");
    QString tagPrefix_ = QStringLiteral("v");
    QString sumsName_ = QStringLiteral("SHA256SUMS");
    QString urlEnv_ = QStringLiteral("HXUI_UPDATE_URL");
    QUrl releaseUrl_;
    QString appImage_;
    QStringList desktopFiles_;
    QString stableLink_;
    int keepOld_ = 3;
    bool allowPrerelease_ = false;
    QString revisionTag_;
    QString settingsFile_;
    int checkIntervalHours_ = 24;
    bool handleRestart_ = true;
    int startupDelayMs_ = 20000; // let the tray, library and network come up first
    QString settingsGroup_;
    bool autoCheck_ = true;   // check at startup (at most once a day)
    bool autoInstall_ = false; // install what the check finds, else only offer it
    qint64 lastCheck_ = 0;    // seconds since epoch

    QString proxy_;
    QNetworkAccessManager *net_;
    State state_ = State::Idle;
    QString message_;
    QString latest_;
    QString latestTag_;
    QString notesUrl_;
    QUrl assetUrl_;
    QUrl sumsUrl_;
    qint64 assetSize_ = -1;
    bool webTried_ = false; // releases/latest was asked during this check
    QByteArray expectedSha_;
    double progress_ = 0;
    QPointer<QNetworkReply> reply_;
    QFile part_;
    QCryptographicHash hash_{QCryptographicHash::Sha256};
    QString installedPath_;
};

} // namespace hxui
