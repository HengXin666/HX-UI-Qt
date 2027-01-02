// HxUpdater against a fake release on disk: newer version offered, same version = latest, checksum
// mismatch rejected (original kept, no partial file), a good download installed with a backup, monorepo
// tag prefixes resolved from a release list, the test URL variable, and the unsupported state; the stable
// symlink and .desktop files repointed, $APPIMAGE resolved through a link, same-name replacement, missing asset;
// the releases feed that avoids the API quota; the proxy setting; the swap record install() writes, a rollback
// by the startup guard, and the rolled-back version not offered again. Against a mock GitHub (mock_github.h): the
// release is resolved from releases.atom, else from the releases/latest redirect, never from the API; a rate-limited
// API answer is remembered for every app until its reset; no network is told apart from the quota.
#include "mock_github.h"
#include "update/github.h"
#include "update/updater.h"
#include "update/installer.h"
#include "update/swap_guard.h"
#include "update/version.h"

#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSignalSpy>
#include <QTcpServer>
#include <QTcpSocket>
#include <QTemporaryDir>
#include <QTest>

using hxui::HxUpdater;

class TestUpdater : public QObject {
    Q_OBJECT

    QTemporaryDir tmp_;
    QTemporaryDir cache_;
    QString app_;     // the "installed" AppImage
    QString arch_ = hxui::update::releaseArch();

    static void write(const QString &path, const QByteArray &data) {
        QFile f(path);
        QVERIFY(f.open(QIODevice::WriteOnly | QIODevice::Truncate));
        f.write(data);
    }
    static QByteArray read(const QString &path) {
        QFile f(path);
        return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray();
    }
    QString url(const QString &name) const { return QUrl::fromLocalFile(tmp_.filePath(name)).toString(); }

    // release.json for `tag` whose asset holds `payload`; SHA256SUMS lists `sumFor` (default: payload)
    QUrl publish(const QString &tag, const QByteArray &payload, const QByteArray &sumFor = {}) {
        const QString version = hxui::update::versionFromTag(tag, QStringLiteral("v")).mid(tag.startsWith('v') ? 1 : 0);
        const QString asset = QStringLiteral("App-%1-%2.AppImage").arg(version, arch_);
        write(tmp_.filePath(QStringLiteral("dl-") + asset), payload);
        const QByteArray sha = QCryptographicHash::hash(sumFor.isEmpty() ? payload : sumFor, QCryptographicHash::Sha256).toHex();
        write(tmp_.filePath(QStringLiteral("SHA256SUMS")), sha + "  " + asset.toUtf8() + "\n");
        const QJsonObject rel{
            {"tag_name", tag},
            {"html_url", "https://example.invalid/releases/" + tag},
            {"assets", QJsonArray{QJsonObject{{"name", asset}, {"browser_download_url", url("dl-" + asset)}, {"size", payload.size()}},
                                  QJsonObject{{"name", "SHA256SUMS"}, {"browser_download_url", url("SHA256SUMS")}}}}};
        write(tmp_.filePath(QStringLiteral("release.json")), QJsonDocument(rel).toJson());
        return QUrl(url(QStringLiteral("release.json")));
    }

    void configure(HxUpdater &u, const QUrl &release) {
        u.setProperty("repo", QStringLiteral("App"));
        u.setProperty("currentVersion", QStringLiteral("1.0.0"));
        u.setProperty("assetPattern", QStringLiteral("App-{version}-{arch}.AppImage"));
        u.setProperty("urlEnv", QString());
        u.setReleaseUrl(release);
        u.setAppImage(app_);
    }

private slots:
    void initTestCase() {
        QVERIFY(cache_.isValid()); // the shared API gate file lands here, not in the real cache
        qputenv("XDG_CACHE_HOME", QFile::encodeName(cache_.path()));
    }

    void init() {
        QVERIFY(tmp_.isValid());
        QDir(tmp_.path()).removeRecursively();
        QDir().mkpath(tmp_.path());
        app_ = tmp_.filePath(QStringLiteral("App-1.0.0-%1.AppImage").arg(arch_));
        write(app_, "old build");
    }

    void unsupportedWithoutAppImage() {
        HxUpdater u;
        u.setAppImage(QString());
        QCOMPARE(u.state(), QStringLiteral("unsupported"));
        QVERIFY(!u.supported());
        QVERIFY(u.message().contains(QStringLiteral("AppImage")));
    }

    void newerVersionIsOffered() {
        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "new build"));
        QCOMPARE(u.state(), QStringLiteral("idle"));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        QCOMPARE(u.latest(), QStringLiteral("1.2.0"));
        QVERIFY(u.notesUrl().endsWith(QStringLiteral("v1.2.0")));
        QVERIFY(u.lastCheck() > 0);
    }

    void sameVersionIsLatest() {
        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.0.0"), "same build"));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("latest"));
        QVERIFY(u.message().contains(QStringLiteral("1.0.0")));
    }

    void checksumMismatchIsRejected() {
        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "tampered build", "the real build"));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        u.install();
        QTRY_COMPARE(u.state(), QStringLiteral("error"));
        QVERIFY2(u.message().contains(QStringLiteral("校验不符")), qPrintable(u.message()));
        QCOMPARE(read(app_), QByteArray("old build"));
        const QStringList left = QDir(tmp_.path()).entryList({QStringLiteral("*.part")}, QDir::Files | QDir::Hidden);
        QVERIFY2(left.isEmpty(), qPrintable(left.join(',')));
    }

    void goodDownloadIsInstalled() {
        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "new build"));
        QSignalSpy restart(&u, &HxUpdater::restartRequested);
        u.setProperty("handleRestart", false);
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        u.install();
        QTRY_COMPARE(u.state(), QStringLiteral("ready"));
        const QString installed = tmp_.filePath(QStringLiteral("App-1.2.0-%1.AppImage").arg(arch_));
        QCOMPARE(u.installedPath(), installed);
        QCOMPARE(read(installed), QByteArray("new build"));
        QVERIFY(QFileInfo(installed).isExecutable());
        QVERIFY(!QFile::exists(app_));
        QCOMPARE(read(tmp_.filePath(QStringLiteral(".old/App-1.0.0-%1.AppImage").arg(arch_))), QByteArray("old build"));
        QCOMPARE(u.progress(), 1.0);
        u.restart();
        QCOMPARE(restart.count(), 1);
        QCOMPARE(restart.at(0).at(0).toString(), installed);
    }

    void tagPrefixPicksFromList() {
        publish(QStringLiteral("v9.9.9"), "unused"); // writes the asset files we point at below
        const QString asset = QStringLiteral("App-1.3.0-%1.AppImage").arg(arch_);
        const QJsonArray list{
            QJsonObject{{"tag_name", "studio-v5.0.0"}, {"assets", QJsonArray{}}},
            QJsonObject{{"tag_name", "app-v2.0.0"}, {"draft", true}, {"assets", QJsonArray{}}},
            QJsonObject{{"tag_name", "app-v1.4.0-rc.1"}, {"prerelease", true}, {"assets", QJsonArray{}}},
            QJsonObject{{"tag_name", "app-v1.3.0"},
                        {"assets", QJsonArray{QJsonObject{{"name", asset}, {"browser_download_url", url("x")}},
                                              QJsonObject{{"name", "SHA256SUMS"}, {"browser_download_url", url("SHA256SUMS")}}}}}};
        write(tmp_.filePath(QStringLiteral("list.json")), QJsonDocument(list).toJson());
        HxUpdater u;
        configure(u, QUrl(url(QStringLiteral("list.json"))));
        u.setProperty("tagPrefix", QStringLiteral("app-v"));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        QCOMPARE(u.latest(), QStringLiteral("1.3.0"));
    }

    // what an install script sets up: a stable symlink, a menu entry and an autostart entry pointing at it
    void stableLinkAndDesktopFilesRepointed() {
        const QString link = tmp_.filePath(QStringLiteral("App.AppImage"));
        QVERIFY(QFile::link(QFileInfo(app_).fileName(), link));
        const QString cfg = tmp_.filePath(QStringLiteral("cfg")), data = tmp_.filePath(QStringLiteral("data"));
        QDir().mkpath(cfg + "/autostart");
        QDir().mkpath(data + "/applications");
        write(cfg + "/autostart/app.desktop", ("[Desktop Entry]\nExec=" + app_ + " --hidden\n").toUtf8());
        write(data + "/applications/app.desktop", "[Desktop Entry]\nExec=/somewhere/else\n");
        qputenv("XDG_CONFIG_HOME", cfg.toUtf8());
        qputenv("XDG_DATA_HOME", data.toUtf8());

        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "new build"));
        u.setProperty("stableLink", QStringLiteral("App.AppImage"));
        u.setProperty("desktopFiles", QStringList{QStringLiteral("{config}/autostart/app.desktop"),
                                                  QStringLiteral("{data}/applications/app.desktop"),
                                                  QStringLiteral("{config}/missing.desktop")});
        QSignalSpy installed(&u, &HxUpdater::installed);
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        u.install();
        QTRY_COMPARE(u.state(), QStringLiteral("ready"));
        qunsetenv("XDG_CONFIG_HOME");
        qunsetenv("XDG_DATA_HOME");

        const QString fresh = tmp_.filePath(QStringLiteral("App-1.2.0-%1.AppImage").arg(arch_));
        QVERIFY(QFileInfo(link).isSymLink());
        QCOMPARE(QFileInfo(link).symLinkTarget(), fresh);
        QCOMPARE(read(link), QByteArray("new build"));
        QVERIFY(read(cfg + "/autostart/app.desktop").contains((fresh + " --hidden").toUtf8()));
        QCOMPARE(read(data + "/applications/app.desktop"), QByteArray("[Desktop Entry]\nExec=/somewhere/else\n"));
        QCOMPARE(installed.count(), 1);
        QCOMPARE(installed.at(0).at(1).toString(), fresh);
    }

    // install() leaves a pending swap record; a new build that never confirms is rolled back by the startup guard
    // (link and .desktop entry point at the old file again) and its version is not offered again
    void unconfirmedInstallRolledBackAndSkipped() {
        const QString link = tmp_.filePath(QStringLiteral("App.AppImage"));
        QVERIFY(QFile::link(QFileInfo(app_).fileName(), link));
        const QString entry = tmp_.filePath(QStringLiteral("app.desktop"));
        write(entry, ("[Desktop Entry]\nExec=" + app_ + "\n").toUtf8());

        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "new build"));
        u.setProperty("stableLink", QStringLiteral("App.AppImage"));
        u.setProperty("desktopFiles", QStringList{entry});
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        u.install();
        QTRY_COMPARE(u.state(), QStringLiteral("ready"));

        const QString record = u.swapRecord();
        QCOMPARE(record, tmp_.filePath(QStringLiteral(".old/App.swap.json")));
        const auto r = hxui::update::readSwapRecord(record);
        QVERIFY(r);
        QCOMPARE(r->state, QStringLiteral("pending"));
        QCOMPARE(r->live, link);
        QCOMPARE(r->restore, app_);
        QCOMPARE(r->previous, tmp_.filePath(QStringLiteral(".old/App-1.0.0-%1.AppImage").arg(arch_)));
        QCOMPARE(r->to, QStringLiteral("1.2.0"));

        using hxui::update::StartupVerdict;
        for (int i = 0; i < hxui::update::kDefaultStartAttempts; ++i)
            QCOMPARE(hxui::update::guardStartup(record, link).verdict, StartupVerdict::Pending);
        const auto g = hxui::update::guardStartup(record, link);
        QCOMPARE(g.verdict, StartupVerdict::RolledBack);
        QCOMPARE(read(link), QByteArray("old build"));
        QCOMPARE(read(app_), QByteArray("old build"));
        QVERIFY(read(entry).contains(app_.toUtf8()));

        HxUpdater again;
        configure(again, publish(QStringLiteral("v1.2.0"), "new build"));
        again.check();
        QTRY_COMPARE(again.state(), QStringLiteral("latest"));
        QVERIFY2(again.message().contains(QStringLiteral("1.2.0")), qPrintable(again.message()));
        configure(again, publish(QStringLiteral("v1.3.0"), "newer build"));
        again.check();
        QTRY_COMPARE(again.state(), QStringLiteral("available"));
    }

    // launched through the stable link: $APPIMAGE is the link, the versioned file is what is replaced
    void appImageResolvedThroughLink() {
        const QString link = tmp_.filePath(QStringLiteral("App.AppImage"));
        QVERIFY(QFile::link(QFileInfo(app_).fileName(), link));
        qputenv("APPIMAGE", link.toUtf8());
        HxUpdater u;
        qunsetenv("APPIMAGE");
        QCOMPARE(u.appImage(), QFileInfo(app_).canonicalFilePath());
    }

    // a link that points elsewhere (another install) is left alone
    void foreignLinkLeftAlone() {
        write(tmp_.filePath(QStringLiteral("other.AppImage")), "other");
        const QString link = tmp_.filePath(QStringLiteral("App.AppImage"));
        QVERIFY(QFile::link(QStringLiteral("other.AppImage"), link));
        QVERIFY(!hxui::update::repointStableLink(link, app_, tmp_.filePath(QStringLiteral("App-2.0.0.AppImage"))));
        QCOMPARE(read(link), QByteArray("other"));
    }

    // a file renamed by the user (no version in its name) is replaced under the same name
    void unversionedNameReplacedInPlace() {
        const QString plain = tmp_.filePath(QStringLiteral("App.AppImage"));
        QVERIFY(QFile::rename(app_, plain));
        app_ = plain;
        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "new build"));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        u.install();
        QTRY_COMPARE(u.state(), QStringLiteral("ready"));
        QCOMPARE(u.installedPath(), plain);
        QCOMPARE(read(plain), QByteArray("new build"));
        QCOMPARE(read(tmp_.filePath(QStringLiteral(".old/App.AppImage"))), QByteArray("old build"));
    }

    void missingAssetIsAnError() {
        publish(QStringLiteral("v1.2.0"), "new build");
        const QJsonObject rel{{"tag_name", "v1.2.0"},
                              {"assets", QJsonArray{QJsonObject{{"name", "SHA256SUMS"}, {"browser_download_url", url("SHA256SUMS")}}}}};
        write(tmp_.filePath(QStringLiteral("noasset.json")), QJsonDocument(rel).toJson());
        HxUpdater u;
        configure(u, QUrl(url(QStringLiteral("noasset.json"))));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("error"));
        QVERIFY2(u.message().contains(QStringLiteral("App-1.2.0")), qPrintable(u.message()));
    }

    void envOverridesReleaseUrl() {
        HxUpdater u;
        u.setProperty("owner", QStringLiteral("BileCig518"));
        u.setProperty("repo", QStringLiteral("HXLoLi-Studio"));
        u.setProperty("urlEnv", QStringLiteral("HXUI_TEST_UPDATE_URL"));
        QCOMPARE(u.effectiveReleaseUrl(),
                 QUrl(QStringLiteral("https://api.github.com/repos/BileCig518/HXLoLi-Studio/releases/latest")));
        u.setProperty("tagPrefix", QStringLiteral("studio-v"));
        QCOMPARE(u.effectiveReleaseUrl(),
                 QUrl(QStringLiteral("https://api.github.com/repos/BileCig518/HXLoLi-Studio/releases?per_page=30")));
        qputenv("HXUI_TEST_UPDATE_URL", "file:///tmp/fake.json");
        QCOMPARE(u.effectiveReleaseUrl(), QUrl(QStringLiteral("file:///tmp/fake.json")));
        qunsetenv("HXUI_TEST_UPDATE_URL");
    }

    // .old keeps keepOld builds of this app (the one just replaced and the newest others), other apps untouched
    void backupsPrunedToKeepOld() {
        const QDir old(tmp_.filePath(QStringLiteral(".old")));
        QVERIFY(old.mkpath(QStringLiteral(".")));
        for (int i = 1; i <= 4; ++i) {
            const QString f = old.filePath(QStringLiteral("App-0.%1.0-%2.AppImage").arg(i).arg(arch_));
            write(f, "older");
            QFile h(f);
            QVERIFY(h.open(QIODevice::ReadWrite));
            QVERIFY(h.setFileTime(QDateTime::currentDateTime().addDays(i - 10), QFileDevice::FileModificationTime));
        }
        write(old.filePath(QStringLiteral("Other-1.0.0-x86_64.AppImage")), "other app");
        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "new build"));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        u.install();
        QTRY_COMPARE(u.state(), QStringLiteral("ready"));
        QStringList left = old.entryList({QStringLiteral("App-*.AppImage")}, QDir::Files);
        left.sort();
        QCOMPARE(left, (QStringList{QStringLiteral("App-0.3.0-%1.AppImage").arg(arch_), QStringLiteral("App-0.4.0-%1.AppImage").arg(arch_),
                                    QStringLiteral("App-1.0.0-%1.AppImage").arg(arch_)}));
        QVERIFY(QFile::exists(old.filePath(QStringLiteral("Other-1.0.0-x86_64.AppImage"))));
    }

    // rolling builds of main: v0.1.0-r10 is newer than r9 (ASCII would put "r10" first) and counts as a release
    void revisionTagOrdersByNumber() {
        HxUpdater u;
        configure(u, publish(QStringLiteral("v0.1.0-r10"), "r10 build"));
        u.setProperty("currentVersion", QStringLiteral("0.1.0-r9"));
        u.setProperty("revisionTag", QStringLiteral("r"));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        QCOMPARE(u.latest(), QStringLiteral("0.1.0-r10"));
    }

    // checkIntervalHours and the other preferences live in settingsFile; 0 checks at every start
    void checkIntervalInSettingsFile() {
        const QString ini = tmp_.filePath(QStringLiteral("conf/update.ini"));
        {
            HxUpdater u;
            u.setSettingsFile(ini);
            u.setSettingsGroup(QStringLiteral("update"));
            QCOMPARE(u.checkIntervalHours(), 24);
            u.setCheckIntervalHours(0);
            u.setAutoInstall(true);
        }
        HxUpdater u;
        configure(u, publish(QStringLiteral("v1.2.0"), "new build"));
        u.setProperty("autoInstall", false);
        u.setSettingsFile(ini);
        u.setSettingsGroup(QStringLiteral("update"));
        QCOMPARE(u.checkIntervalHours(), 0);
        QVERIFY(u.autoInstall());
        u.setAutoInstall(false);
        u.setLastCheck(QDateTime::currentSecsSinceEpoch());
        u.setProperty("startupDelay", 0);
        u.checkOnStartup();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));

        HxUpdater daily;
        configure(daily, publish(QStringLiteral("v1.2.0"), "new build"));
        daily.setCheckIntervalHours(24);
        daily.setLastCheck(QDateTime::currentSecsSinceEpoch());
        daily.setProperty("startupDelay", 0);
        daily.checkOnStartup();
        QTest::qWait(100);
        QCOMPARE(daily.state(), QStringLiteral("idle"));
    }

    // The releases feed needs no API quota: tags come out newest first, one per entry, and assets have fixed URLs
    void releasesFeedGivesTagsWithoutTheApi() {
        const QByteArray atom =
            "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
            "<feed xmlns=\"http://www.w3.org/2005/Atom\">\n"
            "  <link type=\"text/html\" rel=\"alternate\" href=\"https://github.com/BileCig518/hx-pxy/releases\"/>\n"
            "  <entry><id>tag:github.com,2008:Repository/1/client-v0.3.1</id>\n"
            "    <link rel=\"alternate\" type=\"text/html\" href=\"https://github.com/BileCig518/hx-pxy/releases/tag/client-v0.3.1\"/>\n"
            "    <title>client-v0.3.1</title></entry>\n"
            "  <entry><link rel=\"alternate\" type=\"text/html\" href=\"https://github.com/BileCig518/hx-pxy/releases/tag/v0.16.0\"/></entry>\n"
            "  <entry><link rel=\"alternate\" type=\"text/html\" href=\"https://github.com/BileCig518/hx-pxy/releases/tag/client-v0.3.0\"/></entry>\n"
            "</feed>\n";
        QCOMPARE(hxui::update::tagsFromReleasesFeed(atom),
                 (QStringList{QStringLiteral("client-v0.3.1"), QStringLiteral("v0.16.0"), QStringLiteral("client-v0.3.0")}));
        QVERIFY(hxui::update::tagsFromReleasesFeed("not xml").isEmpty());
        QCOMPARE(hxui::update::releasesFeedUrl(QStringLiteral("BileCig518"), QStringLiteral("hx-pxy")),
                 QUrl(QStringLiteral("https://github.com/BileCig518/hx-pxy/releases.atom")));
        QCOMPARE(hxui::update::webAssetUrl(QStringLiteral("o"), QStringLiteral("r"), QStringLiteral("client-v0.3.1"),
                                           QStringLiteral("SHA256SUMS")),
                 QUrl(QStringLiteral("https://github.com/o/r/releases/download/client-v0.3.1/SHA256SUMS")));
    }

    // the check goes through the proxy: release.invalid resolves nowhere else
    void proxyCarriesTheCheck() {
        publish(QStringLiteral("v1.3.0"), "via proxy");
        const QByteArray body = read(tmp_.filePath(QStringLiteral("release.json")));
        QTcpServer proxy;
        QVERIFY(proxy.listen(QHostAddress::LocalHost));
        QByteArray seen;
        connect(&proxy, &QTcpServer::newConnection, this, [&proxy, &seen, body] {
            QTcpSocket *s = proxy.nextPendingConnection();
            connect(s, &QTcpSocket::readyRead, s, [s, &seen, body] {
                seen += s->readAll();
                if (!seen.contains("\r\n\r\n")) return;
                s->write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: "
                         + QByteArray::number(body.size()) + "\r\n\r\n" + body);
                s->disconnectFromHost();
            });
        });
        HxUpdater u;
        configure(u, QUrl(QStringLiteral("http://release.invalid/release.json")));
        const QString address = QStringLiteral("127.0.0.1:%1").arg(proxy.serverPort());
        u.setProxy(address);
        QCOMPARE(u.proxy(), address);
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        QCOMPARE(u.latest(), QStringLiteral("1.3.0"));
        QVERIFY(seen.startsWith("GET http://release.invalid/release.json"));
        u.setProxy(QStringLiteral("not a proxy"));
        QVERIFY(u.proxy().isEmpty());
    }

    // -- the resolver against a mock GitHub --------------------------------------------------------------------------

    // owner/repo set, no pinned URL: what check() asks goes to the mock
    void mockConfigure(HxUpdater &u, MockGitHub &gh) {
        qputenv("HXUI_GITHUB_BASE", gh.base());
        qunsetenv("GITHUB_TOKEN");
        qunsetenv("GH_TOKEN");
        u.setProperty("owner", QStringLiteral("o"));
        u.setProperty("repo", QStringLiteral("App"));
        u.setProperty("currentVersion", QStringLiteral("1.0.0"));
        u.setProperty("assetPattern", QStringLiteral("App-{version}-{arch}.AppImage"));
        u.setProperty("urlEnv", QString());
        u.setAppImage(app_);
    }
    static QByteArray atomWith(const QByteArray &tag) {
        return "<?xml version=\"1.0\"?><feed xmlns=\"http://www.w3.org/2005/Atom\"><entry>"
               "<link rel=\"alternate\" href=\"https://github.com/o/App/releases/tag/" + tag + "\"/>"
               "<title>" + tag + "</title><updated>2027-01-02T08:00:00Z</updated>"
               "<content type=\"html\">&lt;h3&gt;修复&lt;/h3&gt;&lt;ul&gt;&lt;li&gt;fix: x (#7)&lt;/li&gt;&lt;/ul&gt;</content>"
               "</entry></feed>";
    }

    void resolvedFromTheFeedWithoutTheApi() {
        MockGitHub gh;
        gh.routes["/o/App/releases.atom"] = {200, {{"Content-Type", "application/atom+xml"}}, atomWith("v1.4.0")};
        HxUpdater u;
        mockConfigure(u, gh);
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        QCOMPARE(u.latest(), QStringLiteral("1.4.0"));
        QCOMPARE(gh.count("GET /api/"), 0);
        QCOMPARE(gh.count("GET /o/App/releases.atom"), 1);
    }

    // the feed fails (GitHub hiccup): releases/latest redirects to the tag page, still no API
    void resolvedFromTheLatestRedirect() {
        MockGitHub gh;
        gh.routes["/o/App/releases.atom"] = {502, {}, "bad gateway"};
        gh.routes["/o/App/releases/latest"] = {302, {{"Location", gh.base() + "/o/App/releases/tag/v1.5.0"}}, {}};
        gh.routes["/o/App/releases/tag/v1.5.0"] = {200, {}, "<html>"};
        HxUpdater u;
        mockConfigure(u, gh);
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        QCOMPARE(u.latest(), QStringLiteral("1.5.0"));
        QCOMPARE(gh.count("HEAD /o/App/releases/latest"), 1);
        QCOMPARE(gh.count("GET /api/"), 0);
    }

    // a rate-limited API answer: the reset is kept for every app, the web path answers, and the next check does not
    // ask the API again before the reset
    void rateLimitIsRememberedUntilReset() {
        MockGitHub gh;
        const qint64 reset = QDateTime::currentSecsSinceEpoch() + 1200;
        gh.routes["/api/repos/o/App/releases/latest"] = {
            403, {{"X-RateLimit-Remaining", "0"}, {"X-RateLimit-Reset", QByteArray::number(reset)}}, "{\"message\":\"API rate limit exceeded\"}"};
        gh.routes["/o/App/releases/latest"] = {302, {{"Location", gh.base() + "/o/App/releases/tag/v1.6.0"}}, {}};
        gh.routes["/o/App/releases/tag/v1.6.0"] = {200, {}, "<html>"};
        QFile::remove(hxui::update::apiGateFile());
        HxUpdater u;
        mockConfigure(u, gh);
        u.setReleaseUrl(QUrl(QString::fromLatin1(gh.base() + "/api/repos/o/App/releases/latest")));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("available"));
        QCOMPARE(u.latest(), QStringLiteral("1.6.0"));
        QCOMPARE(gh.count("GET /api/"), 1);
        QCOMPARE(hxui::update::apiBlockedUntil(QDateTime::currentSecsSinceEpoch()), reset);

        HxUpdater again; // another app behind the same exit IP
        mockConfigure(again, gh);
        again.setReleaseUrl(u.releaseUrl());
        again.check();
        QTRY_COMPARE(again.state(), QStringLiteral("available"));
        QCOMPARE(gh.count("GET /api/"), 1); // not asked again
        QFile::remove(hxui::update::apiGateFile());
    }

    void rateLimitHeaders() {
        using hxui::update::rateLimitedUntil;
        QCOMPARE(rateLimitedUntil(403, {}, "0", "1000", 100), 1000);
        QCOMPARE(rateLimitedUntil(429, "30", {}, {}, 100), 130);
        QCOMPARE(rateLimitedUntil(403, {}, "42", "1000", 100), 0); // quota left: a refusal, not the limit
        QCOMPARE(rateLimitedUntil(403, {}, {}, {}, 100), 160);
        QCOMPARE(rateLimitedUntil(200, {}, "0", "1000", 100), 0);
        QCOMPARE(hxui::update::webReleaseUrl(QUrl("http://127.0.0.1:9/api/repos/o/r/releases/latest")),
                 QUrl("http://127.0.0.1:9/o/r/releases/latest"));
    }

    // nothing answers: 网络不通, and the API is not tried behind the same dead network
    void noNetworkIsNotTheQuota() {
        quint16 port = 0;
        {
            QTcpServer closed;
            QVERIFY(closed.listen(QHostAddress::LocalHost));
            port = closed.serverPort();
        }
        HxUpdater u;
        MockGitHub unused;
        mockConfigure(u, unused);
        qputenv("HXUI_GITHUB_BASE", "http://127.0.0.1:" + QByteArray::number(port));
        u.check();
        QTRY_COMPARE(u.state(), QStringLiteral("error"));
        QVERIFY2(u.message().contains(QStringLiteral("网络不通")), qPrintable(u.message()));
        QVERIFY2(!u.message().contains(QStringLiteral("额度")), qPrintable(u.message()));
        qunsetenv("HXUI_GITHUB_BASE");
    }
};

QTEST_GUILESS_MAIN(TestUpdater)
#include "tst_updater.moc"
