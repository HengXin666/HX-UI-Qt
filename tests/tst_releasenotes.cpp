// Release notes: rolling versions in order (r9 < r10), the range (from, to] in both directions, bullet lines of
// GitHub's generated notes and of categorised notes, the merged summary (one entry per PR, kinds in order), and
// HxReleaseNotes reading a release list from a file URL, caching it, and showing the cache when the fetch fails.
// Against a mock GitHub: page 1 asked again with If-None-Match (a 304 keeps the cache), and a rate-limited API
// answered from releases.atom, merged over the cache, with the quota and its reset time in the message.
#include "mock_github.h"
#include "update/github.h"
#include "update/release_feed.h"
#include "update/release_notes.h"
#include "update/version.h"

#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>
#include <QTimeZone>

using namespace hxui::update;

namespace {

int cmp(const char *a, const char *b) { return compareVersions(*parseVersion(QString::fromLatin1(a)), *parseVersion(QString::fromLatin1(b))); }

QJsonObject rel(const QString &tag, const QString &body, bool prerelease = false, bool draft = false) {
    return {{"tag_name", tag}, {"name", "App " + tag}, {"body", body}, {"prerelease", prerelease}, {"draft", draft},
            {"html_url", "https://github.com/o/App/releases/tag/" + tag}, {"published_at", "2027-01-01T01:50:00Z"}};
}

// r8 (GitHub's generated notes), r9 and r10 (categorised), r11-g... (a branch prerelease), a draft, another tool's tag
QByteArray releasesJson() {
    const QJsonArray list{
        rel("v0.1.0-r11-gabc1234", "### 新功能\n\n- **branch** 试验 ([#60](https://github.com/o/App/pull/60))", true),
        rel("v0.1.0-r9",
            "### 新功能\n\n- **player** 上一集按钮 ([#38](https://github.com/o/App/pull/38))\n\n### 修复\n\n"
            "- **upgrade** 进度不再丢 ([#45](https://github.com/o/App/pull/45))"),
        rel("v0.1.0-r10",
            "构建: 0.1.0-r10 · abc1234 · 2027-01-01\n\n### 性能\n\n- **viewer** 解码快一倍 ([#50](https://github.com/o/App/pull/50))\n\n"
            "### 修复\n\n- **upgrade** 进度不再丢 ([#45](https://github.com/o/App/pull/45))\n\n**完整对比**: https://x"),
        rel("v0.1.0-r8",
            "## What's Changed\n* feat(ui): 设置页 by @bot in https://github.com/o/App/pull/35\n"
            "* docs: README by @bot in https://github.com/o/App/pull/36\n\n## New Contributors\n"
            "* @bot made their first contribution in https://github.com/o/App/pull/35\n\n"
            "**Full Changelog**: https://github.com/o/App/compare/v0.1.0-r7...v0.1.0-r8"),
        rel("v0.1.0-r12", "draft", false, true),
        rel("tool-v9.0.0", "other app"),
    };
    return QJsonDocument(list).toJson();
}

QStringList versionsOf(const QList<Release> &list) {
    QStringList out;
    for (const Release &r : list)
        out << r.version;
    return out;
}

} // namespace

class TestReleaseNotes : public QObject {
    Q_OBJECT
    QTemporaryDir tmp_;

private slots:
    void initTestCase() {
        QVERIFY(tmp_.isValid());
        qputenv("XDG_CACHE_HOME", QFile::encodeName(tmp_.filePath(QStringLiteral("cache"))));
        QCoreApplication::setApplicationName(QStringLiteral("tst_releasenotes"));
    }

    void rollingVersionsInOrder() {
        QVERIFY(cmp("0.1.0-r9", "0.1.0-r10") < 0);
        QVERIFY(cmp("0.1.0-r10", "0.1.0-r9") > 0);
        QVERIFY(cmp("0.1.0-r9-gabc1234", "0.1.0-r10") < 0);
        QVERIFY(cmp("0.1.0-r21-gabc1234", "0.1.0-r21") > 0);
        QVERIFY(cmp("1.0.0-rc2", "1.0.0-rc10") < 0);
        QVERIFY(cmp("0.1.0", "0.1.0-r21") > 0);
        QVERIFY(cmp("1.0.0-alpha", "1.0.0-beta") < 0);
        QVERIFY(isNewer(QStringLiteral("0.1.0-r10"), QStringLiteral("0.1.0-r9")));
        QVERIFY(!isPrerelease(*parseVersion(QStringLiteral("0.1.0-r21")), QStringLiteral("r")));
        QVERIFY(isPrerelease(*parseVersion(QStringLiteral("0.1.0-r21")), QString()));
        QVERIFY(isPrerelease(*parseVersion(QStringLiteral("0.1.0-r21-gabc1234")), QStringLiteral("r")));
        QVERIFY(isPrerelease(*parseVersion(QStringLiteral("0.1.0-rc.1")), QStringLiteral("r")));
        QVERIFY(!isPrerelease(*parseVersion(QStringLiteral("0.1.0")), QStringLiteral("r")));
    }

    void parseKeepsVersionsNewestFirst() {
        const QList<Release> list = parseReleases(releasesJson(), QStringLiteral("v"), QStringLiteral("r"));
        QCOMPARE(versionsOf(list), (QStringList{"0.1.0-r11-gabc1234", "0.1.0-r10", "0.1.0-r9", "0.1.0-r8"}));
        const QList<Release> mine = parseReleases(releasesJson(), QStringLiteral("tool-v"));
        QCOMPARE(versionsOf(mine), QStringList{"9.0.0"});
        QVERIFY(list.at(0).prerelease);
        QVERIFY(!list.at(1).prerelease);
        QCOMPARE(list.at(1).published, QDateTime(QDate(2027, 1, 1), QTime(1, 50), QTimeZone::UTC));
    }

    void rangeIsHalfOpenEitherWay() {
        const QList<Release> list = parseReleases(releasesJson(), QStringLiteral("v"), QStringLiteral("r"));
        QCOMPARE(versionsOf(releasesBetween(list, QStringLiteral("0.1.0-r8"), QStringLiteral("0.1.0-r10"))),
                 (QStringList{"0.1.0-r10", "0.1.0-r9"}));
        QCOMPARE(versionsOf(releasesBetween(list, QStringLiteral("0.1.0-r10"), QStringLiteral("0.1.0-r8"))),
                 (QStringList{"0.1.0-r10", "0.1.0-r9"}));
        QVERIFY(releasesBetween(list, QStringLiteral("0.1.0-r10"), QStringLiteral("0.1.0-r10")).isEmpty());
        // a dev build between two releases
        QCOMPARE(versionsOf(releasesBetween(list, QStringLiteral("0.1.0-r9-gdeadbee"), QStringLiteral("0.1.0-r10"))),
                 QStringList{"0.1.0-r10"});
    }

    void bulletLinesOfBothFormats() {
        const QList<Release> list = parseReleases(releasesJson(), QStringLiteral("v"), QStringLiteral("r"));
        const QList<NoteItem> generated = noteItems(list.at(3).body); // r8: GitHub's What's Changed
        QCOMPARE(generated.size(), 2); // New Contributors skipped
        QCOMPARE(generated.at(0).kind, QStringLiteral("新功能"));
        QCOMPARE(generated.at(0).scope, QStringLiteral("ui"));
        QCOMPARE(generated.at(0).text, QStringLiteral("设置页"));
        QCOMPARE(generated.at(0).pr, 35);
        QCOMPARE(generated.at(0).prUrl, QStringLiteral("https://github.com/o/App/pull/35"));
        QCOMPARE(generated.at(1).kind, QStringLiteral("其他"));
        const QList<NoteItem> grouped = noteItems(list.at(2).body); // r9: ### 新功能 / ### 修复
        QCOMPARE(grouped.size(), 2);
        QCOMPARE(grouped.at(1).kind, QStringLiteral("修复"));
        QCOMPARE(grouped.at(1).scope, QStringLiteral("upgrade"));
        QCOMPARE(grouped.at(1).pr, 45);
        QCOMPARE(formatItem(grouped.at(1)), QStringLiteral("- **upgrade** 进度不再丢 ([#45](https://github.com/o/App/pull/45))"));
        QCOMPARE(noteItems(QStringLiteral("### Bug Fixes\n- crash on start (#7)")).at(0).kind, QStringLiteral("修复"));
    }

    void summaryMergesByKindOncePerPr() {
        const QList<Release> list = parseReleases(releasesJson(), QStringLiteral("v"), QStringLiteral("r"));
        const QString md = summarize(releasesBetween(list, QStringLiteral("0.1.0-r7"), QStringLiteral("0.1.0-r10")));
        QCOMPARE(md.count(QStringLiteral("#45]")), 1); // listed by r9 and r10
        const qsizetype feat = md.indexOf(QStringLiteral("### 新功能")), fix = md.indexOf(QStringLiteral("### 修复")),
                        perf = md.indexOf(QStringLiteral("### 性能")), other = md.indexOf(QStringLiteral("### 其他"));
        QVERIFY(feat >= 0 && feat < fix && fix < perf && perf < other);
        QVERIFY(md.contains(QStringLiteral("- **player** 上一集按钮 ([#38](https://github.com/o/App/pull/38))")));
        QVERIFY(md.contains(QStringLiteral("- **ui** 设置页 ([#35]")));
        QVERIFY(!md.contains(QStringLiteral("made their first")));
        QVERIFY(summarize({}).isEmpty());
    }

    void fetchesCachesAndFallsBack() {
        const QString file = tmp_.filePath(QStringLiteral("releases.json"));
        QFile f(file);
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write(releasesJson());
        f.close();

        hxui::HxReleaseNotes notes;
        notes.setProperty("owner", QStringLiteral("o"));
        notes.setProperty("repo", QStringLiteral("App"));
        notes.setProperty("revisionTag", QStringLiteral("r"));
        notes.setProperty("currentVersion", QStringLiteral("0.1.0-r9"));
        notes.setProperty("releaseUrl", QUrl::fromLocalFile(file));
        QCOMPARE(notes.state(), QStringLiteral("idle"));
        notes.refresh();
        QTRY_COMPARE(notes.state(), QStringLiteral("ready"));
        // prereleases are hidden, the current build is marked, newer ones flagged
        QCOMPARE(notes.versions(), (QStringList{"0.1.0-r10", "0.1.0-r9", "0.1.0-r8"}));
        const QVariantMap r9 = notes.releases().at(1).toMap();
        QVERIFY(r9.value("current").toBool());
        QVERIFY(notes.releases().at(0).toMap().value("newer").toBool());
        QCOMPARE(r9.value("date").toString().left(4), QStringLiteral("2027"));
        QCOMPARE(notes.between(QStringLiteral("0.1.0-r9"), QStringLiteral("0.1.0-r10")).size(), 1);
        QVERIFY(notes.summary(QStringLiteral("0.1.0-r9"), QStringLiteral("0.1.0-r10")).contains(QStringLiteral("### 性能")));
        QCOMPARE(notes.floorVersion(QStringLiteral("0.1.0-r9-gdeadbee")), QStringLiteral("0.1.0-r9"));
        QVERIFY(QFile::exists(notes.cacheFile()));
        QVERIFY(notes.cacheFile().startsWith(tmp_.filePath(QStringLiteral("cache"))));

        // the source is gone: the cache is shown with a note
        hxui::HxReleaseNotes offline;
        offline.setProperty("owner", QStringLiteral("o"));
        offline.setProperty("repo", QStringLiteral("App"));
        offline.setProperty("revisionTag", QStringLiteral("r"));
        offline.setProperty("releaseUrl", QUrl::fromLocalFile(tmp_.filePath(QStringLiteral("missing.json"))));
        offline.refresh();
        QTRY_VERIFY(offline.state() != QStringLiteral("loading"));
        QCOMPARE(offline.state(), QStringLiteral("ready"));
        QCOMPARE(offline.versions().size(), 3);
        QVERIFY2(offline.message().contains(QStringLiteral("缓存")), qPrintable(offline.message()));

        // no source and no cache: an error
        hxui::HxReleaseNotes none;
        none.setProperty("repo", QStringLiteral("Nothing"));
        none.setProperty("releaseUrl", QUrl::fromLocalFile(tmp_.filePath(QStringLiteral("missing.json"))));
        none.refresh();
        QTRY_COMPARE(none.state(), QStringLiteral("error"));
        QVERIFY(none.releases().isEmpty());
    }

    void etagAndFeedSpareTheQuota() {
        MockGitHub gh;
        qputenv("HXUI_GITHUB_BASE", gh.base());
        qunsetenv("GITHUB_TOKEN");
        qunsetenv("GH_TOKEN");
        QFile::remove(apiGateFile());
        const QByteArray page1 = "/api/repos/o/Quota/releases?per_page=100&page=1";
        gh.routes[page1] = {200, {{"ETag", "\"abc\""}, {"Content-Type", "application/json"}}, releasesJson()};
        auto make = [](hxui::HxReleaseNotes &n) {
            n.setProperty("owner", QStringLiteral("o"));
            n.setProperty("repo", QStringLiteral("Quota"));
            n.setProperty("revisionTag", QStringLiteral("r"));
            n.setProperty("currentVersion", QStringLiteral("0.1.0-r9"));
        };
        hxui::HxReleaseNotes first;
        make(first);
        first.refresh();
        QTRY_COMPARE(first.state(), QStringLiteral("ready"));
        QCOMPARE(first.versions().size(), 3);

        // unchanged: If-None-Match "abc" -> 304, the cache stays, nothing counted
        gh.routes[page1] = {304, {{"ETag", "\"abc\""}}, {}};
        hxui::HxReleaseNotes second;
        make(second);
        second.refresh();
        QTRY_COMPARE(second.state(), QStringLiteral("ready"));
        QTRY_VERIFY(second.message().isEmpty());
        QVERIFY2(gh.requests.constLast().toLower().contains("if-none-match: \"abc\""), gh.requests.constLast().constData());
        QCOMPARE(second.versions().size(), 3);

        // the quota is out: the newest release comes from the feed, the message names the quota and its reset
        const qint64 reset = QDateTime::currentSecsSinceEpoch() + 900;
        gh.routes[page1] = {403, {{"X-RateLimit-Remaining", "0"}, {"X-RateLimit-Reset", QByteArray::number(reset)}}, "{}"};
        gh.routes["/o/Quota/releases.atom"] = {200, {}, "<?xml version=\"1.0\"?><feed xmlns=\"http://www.w3.org/2005/Atom\"><entry>"
            "<link rel=\"alternate\" href=\"https://github.com/o/Quota/releases/tag/v0.1.0-r13\"/><title>r13</title>"
            "<updated>2027-01-02T08:00:00Z</updated><content type=\"html\">&lt;h3&gt;修复&lt;/h3&gt;&lt;ul&gt;&lt;li&gt;"
            "&lt;strong&gt;upgrade&lt;/strong&gt; 不再查 API (&lt;a href=\"https://github.com/o/Quota/pull/61\"&gt;#61&lt;/a&gt;)"
            "&lt;/li&gt;&lt;/ul&gt;</content></entry></feed>"};
        hxui::HxReleaseNotes limited;
        make(limited);
        limited.refresh();
        QTRY_COMPARE(limited.state(), QStringLiteral("ready"));
        QCOMPARE(limited.latest(), QStringLiteral("0.1.0-r13"));
        QCOMPARE(limited.versions().size(), 4);
        QVERIFY2(limited.message().contains(QStringLiteral("额度")) && limited.message().contains(QStringLiteral("恢复")),
                 qPrintable(limited.message()));
        QVERIFY2(limited.releases().at(0).toMap().value("body").toString().contains(
                     QStringLiteral("- **upgrade** 不再查 API ([#61](https://github.com/o/Quota/pull/61))")),
                 qPrintable(limited.releases().at(0).toMap().value("body").toString()));
        QCOMPARE(apiBlockedUntil(QDateTime::currentSecsSinceEpoch()), reset);

        // while blocked, the API is not asked at all
        const int apiAsked = gh.count("GET /api/");
        hxui::HxReleaseNotes blocked;
        make(blocked);
        blocked.refresh();
        QTRY_COMPARE(blocked.state(), QStringLiteral("ready"));
        QCOMPARE(gh.count("GET /api/"), apiAsked);
        QCOMPARE(blocked.latest(), QStringLiteral("0.1.0-r13"));
        QFile::remove(apiGateFile());
        qunsetenv("HXUI_GITHUB_BASE");
    }

    void feedHtmlBackToMarkdown() {
        QCOMPARE(htmlToMarkdown(QStringLiteral("<h2>What's Changed</h2><ul><li>feat(ui): a by <a href=\"https://x/u\">@b</a></li>"
                                               "<li>fix: <code>c</code> &amp; d</li></ul>")),
                 QStringLiteral("### What's Changed\n\n- feat(ui): a by [@b](https://x/u)\n- fix: `c` & d"));
    }
};

QTEST_GUILESS_MAIN(TestReleaseNotes)
#include "tst_releasenotes.moc"
