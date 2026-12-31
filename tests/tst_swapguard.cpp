// The swap record and rollback watchdog: a pending swap counts starts of the new file and rolls back past the limit
// (same-name file and versioned file + stable symlink, .desktop files repointed back), confirm keeps the previous
// build, rejected versions stay rejected until installed on purpose, the record format the install script writes
// is read, and watchSwap's regression rules (recovery window, steady readings, one flaky reading forgiven)
#include "update/swap_guard.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTest>

using namespace hxui::update;

class TestSwapGuard : public QObject {
    Q_OBJECT

    QTemporaryDir tmp_;
    QString apps_;

    static void write(const QString &path, const QByteArray &data) {
        QFile f(path);
        QVERIFY(f.open(QIODevice::WriteOnly | QIODevice::Truncate));
        f.write(data);
    }
    static QByteArray read(const QString &path) {
        QFile f(path);
        return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray();
    }
    QString at(const QString &name) const { return QDir(apps_).filePath(name); }

    // ~/Apps after an update from 1.0.0 to 1.1.0 with versioned names and a stable link
    SwapRecord versionedSwap() {
        QDir(apps_).mkpath(QStringLiteral(".old"));
        write(at(QStringLiteral(".old/App-1.0.0-x86_64.AppImage")), "old build");
        write(at(QStringLiteral("App-1.1.0-x86_64.AppImage")), "new build");
        QFile::remove(at(QStringLiteral("App.AppImage")));
        QFile::link(QStringLiteral("App-1.1.0-x86_64.AppImage"), at(QStringLiteral("App.AppImage")));
        SwapRecord r;
        r.app = QStringLiteral("App");
        r.live = at(QStringLiteral("App.AppImage"));
        r.installed = at(QStringLiteral("App-1.1.0-x86_64.AppImage"));
        r.previous = at(QStringLiteral(".old/App-1.0.0-x86_64.AppImage"));
        r.restore = at(QStringLiteral("App-1.0.0-x86_64.AppImage"));
        r.from = QStringLiteral("1.0.0");
        r.to = QStringLiteral("1.1.0");
        return r;
    }
    QString record() const { return swapRecordPath(apps_, QStringLiteral("App")); }

private slots:
    void init() {
        QDir(tmp_.path()).removeRecursively();
        QDir().mkpath(tmp_.path() + QStringLiteral("/Apps"));
        apps_ = tmp_.path() + QStringLiteral("/Apps");
    }

    void recordRoundTrip() {
        SwapRecord r = versionedSwap();
        r.rejected = {QStringLiteral("0.9.0")};
        QVERIFY(markSwapPending(record(), r));
        const auto back = readSwapRecord(record());
        QVERIFY(back);
        QCOMPARE(back->state, QStringLiteral("pending"));
        QCOMPARE(back->attempts, 0);
        QCOMPARE(back->installed, r.installed);
        QCOMPARE(back->rejected, QStringList{QStringLiteral("0.9.0")});
        QCOMPARE(record(), apps_ + QStringLiteral("/.old/App.swap.json"));
    }

    void startsCountedThenRolledBackWithLink() {
        SwapRecord r = versionedSwap();
        const QString desktop = tmp_.filePath(QStringLiteral("app.desktop"));
        write(desktop, ("[Desktop Entry]\nExec=" + r.installed + " %f\n").toUtf8());
        r.desktopFiles = {desktop};
        QVERIFY(markSwapPending(record(), r));

        // started through the link: the guard resolves it to the new file
        for (int i = 1; i <= kDefaultStartAttempts; ++i) {
            const auto g = guardStartup(record(), r.live);
            QCOMPARE(g.verdict, StartupVerdict::Pending);
            QCOMPARE(readSwapRecord(record())->attempts, i);
        }
        const auto g = guardStartup(record(), r.live);
        QCOMPARE(g.verdict, StartupVerdict::RolledBack);
        QCOMPARE(g.restartPath, r.live);
        QCOMPARE(QFileInfo(r.live).symLinkTarget(), r.restore);
        QCOMPARE(read(r.live), QByteArray("old build"));
        QVERIFY(!QFile::exists(r.installed));
        QCOMPARE(read(at(QStringLiteral(".old/App-1.1.0-x86_64.AppImage"))), QByteArray("new build"));
        QVERIFY(read(desktop).contains(r.restore.toUtf8()));
        const auto after = readSwapRecord(record());
        QCOMPARE(after->state, QStringLiteral("rolledBack"));
        QVERIFY(after->reason.contains(QStringLiteral("1.1.0")));
        QVERIFY(isRejected(record(), QStringLiteral("1.1.0")));
        QVERIFY(!isRejected(record(), QStringLiteral("1.2.0")));
        // the old build starting now is not the swapped-in file: nothing to do
        QCOMPARE(guardStartup(record(), r.live).verdict, StartupVerdict::NoSwap);
        QVERIFY(!rollbackSwap(record(), QStringLiteral("again")).isEmpty());
    }

    void sameNameRollback() {
        QDir(apps_).mkpath(QStringLiteral(".old"));
        const QString live = at(QStringLiteral("App.AppImage"));
        write(live, "new build");
        write(at(QStringLiteral(".old/App.AppImage")), "old build");
        SwapRecord r;
        r.app = QStringLiteral("App");
        r.live = r.installed = r.restore = live;
        r.previous = at(QStringLiteral(".old/App.AppImage"));
        r.to = QStringLiteral("2.0.0");
        QVERIFY(markSwapPending(record(), r));
        QVERIFY(rollbackSwap(record(), QStringLiteral("bus name never appeared")).isEmpty());
        QCOMPARE(read(live), QByteArray("old build"));
        QVERIFY(QFile::exists(r.previous)); // still there for another swap
        QCOMPARE(readSwapRecord(record())->reason, QStringLiteral("bus name never appeared"));
    }

    void confirmKeepsPrevious() {
        SwapRecord r = versionedSwap();
        QVERIFY(markSwapPending(record(), r));
        QCOMPARE(guardStartup(record(), r.installed).verdict, StartupVerdict::Pending);
        QVERIFY(confirmSwap(record()));
        QCOMPARE(readSwapRecord(record())->state, QStringLiteral("confirmed"));
        QVERIFY(QFile::exists(r.previous));
        for (int i = 0; i < 5; ++i)
            QCOMPARE(guardStartup(record(), r.installed).verdict, StartupVerdict::NoSwap);
        QVERIFY(!confirmSwap(record())); // nothing pending any more
        // a manual rollback after confirming still works: the previous build was kept
        QVERIFY(rollbackSwap(record(), QStringLiteral("user asked")).isEmpty());
        QCOMPARE(read(r.live), QByteArray("old build"));
    }

    void rejectedKeptUntilInstalledOnPurpose() {
        SwapRecord r = versionedSwap();
        QVERIFY(markSwapPending(record(), r));
        QVERIFY(rollbackSwap(record(), QStringLiteral("x")).isEmpty());
        SwapRecord next = versionedSwap();
        next.to = QStringLiteral("1.2.0");
        QVERIFY(markSwapPending(record(), next));
        QVERIFY(isRejected(record(), QStringLiteral("1.1.0")));
        next.to = QStringLiteral("1.1.0");
        QVERIFY(markSwapPending(record(), next));
        QVERIFY(!isRejected(record(), QStringLiteral("1.1.0")));
    }

    void missingPreviousIsAnError() {
        SwapRecord r = versionedSwap();
        QFile::remove(r.previous);
        QVERIFY(markSwapPending(record(), r));
        QVERIFY(rollbackSwap(record(), QStringLiteral("x")).contains(QStringLiteral("previous build missing")));
        QCOMPARE(read(r.live), QByteArray("new build"));
    }

    // what packaging/hx-appimage-install.sh writes
    void scriptRecordFormat() {
        QDir(apps_).mkpath(QStringLiteral(".old"));
        write(record(), R"({
    "schema": 1,
    "app": "App",
    "live": "/a/App.AppImage",
    "installed": "/a/App-1.1.0-x86_64.AppImage",
    "previous": "/a/.old/App-1.0.0-x86_64.AppImage",
    "restore": "/a/App-1.0.0-x86_64.AppImage",
    "from": "1.0.0",
    "to": "1.1.0",
    "state": "pending",
    "attempts": 0,
    "desktopFiles": [
    ],
    "rejected": [
        "0.9.0"
    ],
    "reason": ""
}
)");
        const auto r = readSwapRecord(record());
        QVERIFY(r);
        QCOMPARE(r->state, QStringLiteral("pending"));
        QCOMPARE(r->restore, QStringLiteral("/a/App-1.0.0-x86_64.AppImage"));
        QCOMPARE(r->rejected, QStringList{QStringLiteral("0.9.0")});
        QVERIFY(isRejected(record(), QStringLiteral("0.9.0")));
    }

    void newerRecordIsLeftAlone() {
        QDir(apps_).mkpath(QStringLiteral(".old"));
        const QByteArray newer = R"({"schema": 2, "state": "pending", "installed": "/x"})";
        write(record(), newer);
        QVERIFY(!confirmSwap(record()));
        QCOMPARE(read(record()), newer);
    }

    void regressionRules() {
        const Health before{{QStringLiteral("ready"), true}, {QStringLiteral("proxy"), false}};
        QVERIFY(regressions(before, {{QStringLiteral("ready"), true}}).isEmpty());
        QCOMPARE(regressions(before, {{QStringLiteral("ready"), false}, {QStringLiteral("proxy"), false}}),
                 QStringList{QStringLiteral("ready")});
        QCOMPARE(regressions(before, {}), QStringList{QStringLiteral("ready")});
    }

    void watchRecoversWithinWindow() {
        const Health before{{QStringLiteral("ready"), true}};
        int reads = 0;
        const auto probe = [&] { return Health{{QStringLiteral("ready"), ++reads > 3}}; };
        WatchTiming t{5000, 1000, 3, 1000};
        QVERIFY(watchSwap(before, probe, t, [](int) { return true; }).isEmpty());
        QCOMPARE(reads, 4 + 3);
    }

    void watchGivesUpAfterWindow() {
        const Health before{{QStringLiteral("ready"), true}};
        int slept = 0;
        const auto probe = [] { return Health{{QStringLiteral("ready"), false}}; };
        const QStringList worse = watchSwap(before, probe, {3000, 1000, 3, 1000}, [&](int ms) { slept += ms; return true; });
        QCOMPARE(worse, QStringList{QStringLiteral("ready")});
        QCOMPARE(slept, 3000);
    }

    void watchForgivesOneFlakyReading() {
        const Health before{{QStringLiteral("ready"), true}};
        QList<bool> seq{true, true, false, true};
        int i = 0;
        const auto probe = [&] { return Health{{QStringLiteral("ready"), seq.value(i++, true)}}; };
        QVERIFY(watchSwap(before, probe, {0, 10, 3, 10}, [](int) { return true; }).isEmpty());
        seq = {true, true, false, false};
        i = 0;
        QCOMPARE(watchSwap(before, probe, {0, 10, 3, 10}, [](int) { return true; }), QStringList{QStringLiteral("ready")});
        seq = {true, true, true, false};
        i = 0;
        QCOMPARE(watchSwap(before, probe, {0, 10, 3, 10}, [](int) { return true; }), QStringList{QStringLiteral("ready")});
    }

    void watchCancelled() {
        const auto probe = [] { return Health{{QStringLiteral("ready"), false}}; };
        QVERIFY(watchSwap({{QStringLiteral("ready"), true}}, probe, {}, [](int) { return false; }).isEmpty());
    }
};

QTEST_GUILESS_MAIN(TestSwapGuard)
#include "tst_swapguard.moc"
