#include "sqlite_migrator.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <algorithm>
#include <cstdio>

namespace hxui::update {

namespace {

QString sqlLiteral(const QString &s) {
    QString q = s;
    q.replace(QLatin1Char('\''), QStringLiteral("''"));
    return QLatin1Char('\'') + q + QLatin1Char('\'');
}

void pruneSnapshots(const QString &dbPath, int keep) {
    const QFileInfo fi(dbPath);
    const QRegularExpression re(QRegularExpression::anchoredPattern(
        QRegularExpression::escape(fi.fileName()) + QStringLiteral("\\.pre-v(\\d+)")));
    QList<std::pair<int, QString>> found;
    for (const QFileInfo &s : fi.absoluteDir().entryInfoList({fi.fileName() + QStringLiteral(".pre-v*")}, QDir::Files)) {
        const auto m = re.match(s.fileName());
        if (m.hasMatch())
            found.append({m.captured(1).toInt(), s.absoluteFilePath()});
    }
    std::sort(found.begin(), found.end(), [](const auto &a, const auto &b) { return a.first > b.first; });
    for (qsizetype i = keep; i < found.size(); ++i)
        QFile::remove(found[i].second);
}

// VACUUM INTO a temporary name, then rename: the snapshot path never holds a partial copy
QString snapshot(const QString &dbPath, const SqlOps &db, int target, int keep) {
    const QString dest = sqliteSnapshotPath(dbPath, target);
    if (QFileInfo::exists(dest))
        return {};
    const QString tmp = dest + QStringLiteral(".tmp");
    QFile::remove(tmp);
    if (!db.exec(QStringLiteral("VACUUM INTO ") + sqlLiteral(tmp))) {
        QFile::remove(tmp);
        return QStringLiteral("snapshot before migrating to %1 failed: %2").arg(target).arg(db.lastError());
    }
    QFile::setPermissions(tmp, QFileDevice::ReadOwner | QFileDevice::WriteOwner);
    if (std::rename(QFile::encodeName(tmp).constData(), QFile::encodeName(dest).constData()) != 0) {
        QFile::remove(tmp);
        return QStringLiteral("cannot publish the snapshot %1").arg(dest);
    }
    pruneSnapshots(dbPath, keep);
    return {};
}

bool runStep(const SqlOps &db, const Migration &m) {
    if (m.run)
        return m.run(db);
    for (const QString &sql : m.statements)
        if (!db.exec(sql))
            return false;
    return true;
}

} // namespace

QString sqliteSnapshotPath(const QString &dbPath, int version) {
    return dbPath + QStringLiteral(".pre-v%1").arg(version);
}

MigrationResult migrateSqlite(const QString &dbPath, const SqlOps &db, const QList<Migration> &chain,
                              int keepSnapshots) {
    MigrationResult r;
    for (qsizetype i = 0; i < chain.size(); ++i)
        if (chain[i].version != int(i) + 1) {
            r.error = QStringLiteral("migration %1 is out of order (expected %2)").arg(chain[i].version).arg(i + 1);
            return r;
        }
    r.supported = int(chain.size());
    const auto uv = db.scalar(QStringLiteral("PRAGMA user_version"));
    if (!uv) {
        r.error = QStringLiteral("cannot read user_version: ") + db.lastError();
        return r;
    }
    r.from = r.to = int(*uv);
    if (r.from > r.supported) {
        r.status = MigrationResult::Status::Newer;
        r.error = QStringLiteral("database schema %1 is newer than this build's %2; opened read-only")
                      .arg(r.from)
                      .arg(r.supported);
        return r;
    }
    if (r.from == r.supported) {
        r.status = MigrationResult::Status::UpToDate;
        return r;
    }
    const auto objects = db.scalar(QStringLiteral("SELECT count(*) FROM sqlite_master"));
    if (!objects) {
        r.error = QStringLiteral("cannot read the schema: ") + db.lastError();
        return r;
    }
    const bool fresh = r.from == 0 && *objects == 0;
    if (!fresh && !dbPath.isEmpty() && dbPath != QLatin1String(":memory:")) {
        r.error = snapshot(dbPath, db, r.supported, keepSnapshots);
        if (!r.error.isEmpty())
            return r;
        r.snapshot = sqliteSnapshotPath(dbPath, r.supported);
    }
    for (const Migration &m : chain) {
        if (m.version <= r.to)
            continue;
        const bool ok = db.exec(QStringLiteral("BEGIN IMMEDIATE")) && runStep(db, m) &&
                        db.exec(QStringLiteral("PRAGMA user_version = %1").arg(m.version)) &&
                        db.exec(QStringLiteral("COMMIT"));
        if (!ok) {
            r.error = QStringLiteral("migration to %1 failed: %2").arg(m.version).arg(db.lastError());
            db.exec(QStringLiteral("ROLLBACK"));
            return r;
        }
        r.to = m.version;
    }
    r.status = fresh ? MigrationResult::Status::Created : MigrationResult::Status::Migrated;
    return r;
}

} // namespace hxui::update
