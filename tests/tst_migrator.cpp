// migrateSqlite through QtSql and the sqlite3 C API: a fresh database is created without a snapshot; an existing one
// is snapshotted (VACUUM INTO, readable, 3 kept) before migrating; a failed step rolls back to the last committed
// version; a newer database is left untouched; upgrade -> downgrade -> upgrade keeps every row; a bad chain is refused
#include "update/sqlite_migrator.h"
#include "update/sqlops_qtsql.h"
#ifdef HXUI_TEST_SQLITE3
#include "update/sqlops_sqlite3.h"
#endif

#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

using namespace hxui::update;
using St = MigrationResult::Status;

namespace {

const QList<Migration> kV1{
    {1, {QStringLiteral("CREATE TABLE spans(id INTEGER PRIMARY KEY, title TEXT NOT NULL)")}, {}},
};
const QList<Migration> kV2 = kV1 + QList<Migration>{
    {2, {QStringLiteral("ALTER TABLE spans ADD COLUMN site TEXT NOT NULL DEFAULT ''"),
         QStringLiteral("CREATE INDEX spans_site ON spans(site)")}, {}},
};

} // namespace

class TestMigrator : public QObject {
    Q_OBJECT

    QTemporaryDir tmp_;
    QString path_;
    int n_ = 0;

    QSqlDatabase open(const QString &path) {
        QSqlDatabase db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), QStringLiteral("c%1").arg(++n_));
        db.setDatabaseName(path);
        if (!db.open())
            qFatal("open %s", qPrintable(path));
        return db;
    }
    static qint64 scalar(const QSqlDatabase &db, const QString &sql) { return sqlOps(db).scalar(sql).value_or(-1); }

private slots:
    void init() {
        for (const QString &f : QDir(tmp_.path()).entryList(QDir::Files))
            QFile::remove(tmp_.filePath(f));
        path_ = tmp_.filePath(QStringLiteral("store.db"));
    }

    void freshIsCreatedWithoutSnapshot() {
        QSqlDatabase db = open(path_);
        const auto r = migrateSqlite(path_, sqlOps(db), kV2);
        QCOMPARE(r.status, St::Created);
        QCOMPARE(r.from, 0);
        QCOMPARE(r.to, 2);
        QVERIFY(r.snapshot.isEmpty());
        QCOMPARE(scalar(db, QStringLiteral("PRAGMA user_version")), 2);
        QCOMPARE(migrateSqlite(path_, sqlOps(db), kV2).status, St::UpToDate);
        QVERIFY(QDir(tmp_.path()).entryList({QStringLiteral("store.db.pre-v*")}).isEmpty());
    }

    void upgradeDowngradeUpgradeKeepsRows() {
        {
            QSqlDatabase db = open(path_);
            QCOMPARE(migrateSqlite(path_, sqlOps(db), kV1).status, St::Created);
            QVERIFY(sqlOps(db).exec(QStringLiteral("INSERT INTO spans(title) VALUES ('a'), ('b')")));
        }
        {
            QSqlDatabase db = open(path_);
            const auto r = migrateSqlite(path_, sqlOps(db), kV2);
            QCOMPARE(r.status, St::Migrated);
            QCOMPARE(r.from, 1);
            QCOMPARE(r.snapshot, sqliteSnapshotPath(path_, 2));
            QVERIFY(sqlOps(db).exec(QStringLiteral("UPDATE spans SET site = 'x' WHERE title = 'a'")));
            // the snapshot is a whole v1 database
            QSqlDatabase snap = open(r.snapshot);
            QCOMPARE(scalar(snap, QStringLiteral("PRAGMA user_version")), 1);
            QCOMPARE(scalar(snap, QStringLiteral("SELECT count(*) FROM spans")), 2);
            QCOMPARE(QFile::permissions(r.snapshot) & (QFileDevice::ReadOther | QFileDevice::ReadGroup),
                     QFileDevice::Permissions());
        }
        {
            QSqlDatabase db = open(path_); // the older build
            const auto r = migrateSqlite(path_, sqlOps(db), kV1);
            QCOMPARE(r.status, St::Newer);
            QVERIFY(r.readOnly());
            QCOMPARE(r.from, 2);
            QCOMPARE(scalar(db, QStringLiteral("PRAGMA user_version")), 2);
        }
        {
            QSqlDatabase db = open(path_);
            QCOMPARE(migrateSqlite(path_, sqlOps(db), kV2).status, St::UpToDate);
            QCOMPARE(scalar(db, QStringLiteral("SELECT count(*) FROM spans")), 2);
            QCOMPARE(scalar(db, QStringLiteral("SELECT count(*) FROM spans WHERE site = 'x'")), 1);
        }
    }

    void failedStepRollsBack() {
        QSqlDatabase db = open(path_);
        QCOMPARE(migrateSqlite(path_, sqlOps(db), kV1).status, St::Created);
        QVERIFY(sqlOps(db).exec(QStringLiteral("INSERT INTO spans(title) VALUES ('a')")));
        const QList<Migration> bad = kV1 + QList<Migration>{
            {2, {QStringLiteral("ALTER TABLE spans ADD COLUMN site TEXT"), QStringLiteral("THIS IS NOT SQL")}, {}},
        };
        const auto r = migrateSqlite(path_, sqlOps(db), bad);
        QCOMPARE(r.status, St::Failed);
        QCOMPARE(r.to, 1);
        QVERIFY(r.error.contains(QStringLiteral("migration to 2")));
        QCOMPARE(scalar(db, QStringLiteral("PRAGMA user_version")), 1);
        // the first statement of the failed step did not stick either
        QCOMPARE(scalar(db, QStringLiteral("SELECT count(*) FROM pragma_table_info('spans') WHERE name = 'site'")), 0);
        QCOMPARE(scalar(db, QStringLiteral("SELECT count(*) FROM spans")), 1);
        QVERIFY(QFile::exists(sqliteSnapshotPath(path_, 2)));
        // fixed chain on the next start: the snapshot of the failed run is the older copy and stays
        const auto again = migrateSqlite(path_, sqlOps(db), kV2);
        QCOMPARE(again.status, St::Migrated);
        QCOMPARE(again.to, 2);
    }

    void codeStepAndUnversionedLegacy() {
        QSqlDatabase db = open(path_);
        // a database from before user_version was kept: tables, version 0
        QVERIFY(sqlOps(db).exec(QStringLiteral("CREATE TABLE spans(id INTEGER PRIMARY KEY, title TEXT NOT NULL)")));
        QList<Migration> chain{
            {1, {}, [](const SqlOps &ops) { return ops.exec(QStringLiteral("CREATE TABLE IF NOT EXISTS spans(id INTEGER)")); }},
        };
        const auto r = migrateSqlite(path_, sqlOps(db), chain);
        QCOMPARE(r.status, St::Migrated);
        QVERIFY(QFile::exists(sqliteSnapshotPath(path_, 1)));
    }

    void snapshotsPruned() {
        QSqlDatabase db = open(path_);
        QList<Migration> chain;
        for (int v = 1; v <= 5; ++v) {
            chain << Migration{v, {QStringLiteral("CREATE TABLE t%1(x)").arg(v)}, {}};
            QVERIFY(migrateSqlite(path_, sqlOps(db), chain).status != St::Failed);
        }
        QCOMPARE(QDir(tmp_.path()).entryList({QStringLiteral("store.db.pre-v*")}, QDir::Files, QDir::Name),
                 (QStringList{QStringLiteral("store.db.pre-v3"), QStringLiteral("store.db.pre-v4"),
                              QStringLiteral("store.db.pre-v5")}));
    }

    void badChainRefused() {
        QSqlDatabase db = open(path_);
        const QList<Migration> gap{{1, {QStringLiteral("CREATE TABLE a(x)")}, {}}, {3, {QStringLiteral("CREATE TABLE b(x)")}, {}}};
        const auto r = migrateSqlite(path_, sqlOps(db), gap);
        QCOMPARE(r.status, St::Failed);
        QCOMPARE(scalar(db, QStringLiteral("PRAGMA user_version")), 0);
    }

    void sqlite3Api() {
#ifdef HXUI_TEST_SQLITE3
        sqlite3 *db = nullptr;
        QCOMPARE(sqlite3_open(QFile::encodeName(path_).constData(), &db), SQLITE_OK);
        QCOMPARE(migrateSqlite(path_, sqlOps(db), kV1).status, St::Created);
        QVERIFY(sqlOps(db).exec(QStringLiteral("INSERT INTO spans(title) VALUES ('a')")));
        const auto r = migrateSqlite(path_, sqlOps(db), kV2);
        QCOMPARE(r.status, St::Migrated);
        QCOMPARE(sqlOps(db).scalar(QStringLiteral("PRAGMA user_version")).value_or(-1), 2);
        QCOMPARE(migrateSqlite(path_, sqlOps(db), kV1).status, St::Newer);
        sqlite3_close(db);
#else
        QSKIP("sqlite3 development files not found");
#endif
    }
};

QTEST_GUILESS_MAIN(TestMigrator)
#include "tst_migrator.moc"
