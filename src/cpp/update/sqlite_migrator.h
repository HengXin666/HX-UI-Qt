// SQLite schema migrations on PRAGMA user_version, safe across upgrades and downgrades:
// - each Migration lifts the database to its version inside one transaction together with the user_version bump;
//   a failed step rolls back and leaves the database at the last version that committed
// - before the first pending step on a database that holds anything, a consistent copy is written with VACUUM INTO
//   to <db>.pre-v<target> (an existing one, from an earlier run that failed, is the older copy and is kept); the
//   newest 3 are kept
// - a database newer than the chain is not touched: status Newer, and the app runs read-only and says so
// The driver is reached through SqlOps, so QtSql (sqlops_qtsql.h) and the sqlite3 C API (sqlops_sqlite3.h) both work.
//
//   const QList<Migration> chain{
//       {1, {"CREATE TABLE spans(id INTEGER PRIMARY KEY, start_ms INTEGER NOT NULL)"}},
//       {2, {"ALTER TABLE spans ADD COLUMN site TEXT NOT NULL DEFAULT ''"}},
//   };
//   const auto r = migrateSqlite(path, sqlOps(db), chain);
//   if (r.readOnly()) showBanner(r.error);
#pragma once

#include <QList>
#include <QString>
#include <QStringList>
#include <functional>
#include <optional>

namespace hxui::update {

struct SqlOps {
    std::function<bool(const QString &sql)> exec;                    // one statement; false on error
    std::function<std::optional<qint64>(const QString &sql)> scalar; // first column of the first row; nullopt on error
    std::function<QString()> lastError;
};

struct Migration {
    int version = 0;                          // ascending, starting at 1
    QStringList statements;                   // run in order, one statement each
    std::function<bool(const SqlOps &)> run;  // instead of statements, for steps that need code
};

struct MigrationResult {
    enum class Status {
        UpToDate, // already at the chain's last version
        Created,  // an empty database brought to the last version (nothing to snapshot)
        Migrated, // brought up from `from`, snapshot first
        Newer,    // database newer than the chain: untouched
        Failed,   // a step or the snapshot failed: database at `to`, error says why
    };
    Status status = Status::Failed;
    int from = 0;       // user_version found
    int to = 0;         // user_version now
    int supported = 0;  // the chain's last version
    QString snapshot;   // the pre-migration copy, when one was taken
    QString error;
    bool readOnly() const { return status == Status::Newer || status == Status::Failed; }
};

// <db>.pre-v<version>
QString sqliteSnapshotPath(const QString &dbPath, int version);
// dbPath names the database file (for the snapshot); empty or ":memory:" takes none
MigrationResult migrateSqlite(const QString &dbPath, const SqlOps &db, const QList<Migration> &chain,
                              int keepSnapshots = 3);

} // namespace hxui::update
