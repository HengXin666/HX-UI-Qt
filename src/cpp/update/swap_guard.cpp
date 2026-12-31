#include "swap_guard.h"

#include "installer.h"
#include "state_file.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonObject>
#include <QThread>
#include <cstdio>
#include <unistd.h>

namespace hxui::update {

namespace {

const QStringList kKeys{QStringLiteral("app"),       QStringLiteral("live"),     QStringLiteral("installed"),
                        QStringLiteral("previous"),  QStringLiteral("restore"),  QStringLiteral("from"),
                        QStringLiteral("to"),        QStringLiteral("state"),    QStringLiteral("attempts"),
                        QStringLiteral("desktopFiles"), QStringLiteral("rejected"), QStringLiteral("reason")};

StateFile recordFile(const QString &path) { return StateFile(path, kSwapRecordSchema, kKeys); }

QStringList strings(const QJsonValue &v) {
    QStringList out;
    for (const QJsonValue &e : v.toArray())
        out << e.toString();
    return out;
}

bool renameOver(const QString &from, const QString &to) {
    return std::rename(QFile::encodeName(from).constData(), QFile::encodeName(to).constData()) == 0;
}

QString canonical(const QString &path) {
    const QString c = QFileInfo(path).canonicalFilePath();
    return c.isEmpty() ? QFileInfo(path).absoluteFilePath() : c;
}

// Same path again: hard-link previous next to it and rename over, so `to` always holds a complete file
bool restoreOver(const QString &previous, const QString &to) {
    const QString tmp = to + QStringLiteral(".rollback");
    QFile::remove(tmp);
    if (::link(QFile::encodeName(previous).constData(), QFile::encodeName(tmp).constData()) != 0 &&
        !QFile::copy(previous, tmp))
        return false;
    if (!renameOver(tmp, to)) {
        QFile::remove(tmp);
        return false;
    }
    return true;
}

// Repoint the symlink `link` to target whatever it points at now (repointStableLink needs the old target)
bool pointLink(const QString &link, const QString &target) {
    const QFileInfo l(link), t(target);
    const QString tmp = link + QStringLiteral(".new");
    QFile::remove(tmp);
    if (!QFile::link(l.absolutePath() == t.absolutePath() ? t.fileName() : t.absoluteFilePath(), tmp))
        return false;
    if (!renameOver(tmp, link)) {
        QFile::remove(tmp);
        return false;
    }
    return true;
}

} // namespace

QString swapRecordPath(const QString &installDir, const QString &app) {
    return QDir(installDir).filePath(QStringLiteral(".old/") + app + QStringLiteral(".swap.json"));
}

QString swapRecordForAppImage(const QString &app) {
    const QString env = qEnvironmentVariable("APPIMAGE");
    if (env.isEmpty())
        return {};
    return swapRecordPath(QFileInfo(canonical(env)).absolutePath(), app);
}

std::optional<SwapRecord> readSwapRecord(const QString &path, QString *error) {
    StateFile f = recordFile(path);
    const StateFile::Loaded l = f.load();
    if (l.status == StateFile::Status::Missing)
        return std::nullopt;
    if (l.status == StateFile::Status::Corrupt) {
        if (error)
            *error = QStringLiteral("swap record unreadable (%1), kept as %2").arg(l.error, l.backupPath);
        return std::nullopt;
    }
    const QJsonObject o = l.data;
    SwapRecord r;
    r.app = o.value(QStringLiteral("app")).toString();
    r.live = o.value(QStringLiteral("live")).toString();
    r.installed = o.value(QStringLiteral("installed")).toString();
    r.previous = o.value(QStringLiteral("previous")).toString();
    r.restore = o.value(QStringLiteral("restore")).toString();
    r.from = o.value(QStringLiteral("from")).toString();
    r.to = o.value(QStringLiteral("to")).toString();
    r.state = o.value(QStringLiteral("state")).toString();
    r.attempts = o.value(QStringLiteral("attempts")).toInt();
    r.desktopFiles = strings(o.value(QStringLiteral("desktopFiles")));
    r.rejected = strings(o.value(QStringLiteral("rejected")));
    r.reason = o.value(QStringLiteral("reason")).toString();
    return r;
}

bool writeSwapRecord(const QString &path, const SwapRecord &r, QString *error) {
    StateFile f = recordFile(path);
    f.load(); // carries keys a newer writer added; refuses below when the record is newer
    const QJsonObject o{
        {QStringLiteral("app"), r.app},
        {QStringLiteral("live"), r.live},
        {QStringLiteral("installed"), r.installed},
        {QStringLiteral("previous"), r.previous},
        {QStringLiteral("restore"), r.restore},
        {QStringLiteral("from"), r.from},
        {QStringLiteral("to"), r.to},
        {QStringLiteral("state"), r.state},
        {QStringLiteral("attempts"), r.attempts},
        {QStringLiteral("desktopFiles"), QJsonArray::fromStringList(r.desktopFiles)},
        {QStringLiteral("rejected"), QJsonArray::fromStringList(r.rejected)},
        {QStringLiteral("reason"), r.reason},
    };
    if (f.save(o))
        return true;
    if (error)
        *error = f.error();
    return false;
}

bool markSwapPending(const QString &path, SwapRecord record, QString *error) {
    if (const auto old = readSwapRecord(path))
        for (const QString &v : old->rejected)
            if (!record.rejected.contains(v))
                record.rejected << v;
    record.rejected.removeAll(record.to); // installing it on purpose (--force, a manual pick) clears the mark
    record.state = QStringLiteral("pending");
    record.attempts = 0;
    record.reason.clear();
    return writeSwapRecord(path, record, error);
}

StartupCheck guardStartup(const QString &path, const QString &runningFile, int maxAttempts) {
    StartupCheck c;
    if (path.isEmpty() || runningFile.isEmpty())
        return c;
    QString error;
    auto r = readSwapRecord(path, &error);
    if (!r || r->state != QLatin1String("pending") || canonical(runningFile) != canonical(r->installed)) {
        c.message = error;
        return c;
    }
    ++r->attempts;
    if (r->attempts <= maxAttempts) {
        c.verdict = writeSwapRecord(path, *r, &error) ? StartupVerdict::Pending : StartupVerdict::NoSwap;
        c.message = error;
        return c;
    }
    const QString reason = QStringLiteral("%1 started %2 times without confirming").arg(r->to).arg(r->attempts - 1);
    error = rollbackSwap(path, reason);
    c.verdict = error.isEmpty() ? StartupVerdict::RolledBack : StartupVerdict::Failed;
    c.restartPath = r->live.isEmpty() ? r->restore : r->live;
    c.message = error.isEmpty() ? reason : error;
    qWarning("[update] %s: %s", qPrintable(r->app), qPrintable(c.message));
    return c;
}

bool confirmSwap(const QString &path, QString *error) {
    auto r = readSwapRecord(path, error);
    if (!r || r->state != QLatin1String("pending"))
        return false;
    r->state = QStringLiteral("confirmed");
    return writeSwapRecord(path, *r, error);
}

QString rollbackSwap(const QString &path, const QString &reason) {
    QString error;
    auto r = readSwapRecord(path, &error);
    if (!r)
        return error.isEmpty() ? QStringLiteral("no swap record at ") + path : error;
    if (r->state == QLatin1String("rolledBack"))
        return QStringLiteral("already rolled back");
    if (!QFileInfo::exists(r->previous))
        return QStringLiteral("previous build missing: ") + r->previous;
    const QString restore = r->restore.isEmpty() ? r->installed : r->restore;
    if (canonical(restore) == canonical(r->installed)) {
        if (!restoreOver(r->previous, restore))
            return QStringLiteral("cannot put %1 back over %2").arg(r->previous, restore);
    } else {
        if (!renameOver(r->previous, restore))
            return QStringLiteral("cannot move %1 back to %2").arg(r->previous, restore);
        // the rejected build stays in .old/ for a look; previous names the build that can be swapped back in
        const QString kept = QFileInfo(r->previous).absoluteDir().filePath(QFileInfo(r->installed).fileName());
        if (QFileInfo::exists(r->installed) && renameOver(r->installed, kept))
            r->previous = kept;
    }
    const QFileInfo live(r->live);
    if (!r->live.isEmpty() && live.isSymLink() && canonical(r->live) != canonical(restore) &&
        !pointLink(r->live, restore))
        qWarning("[update] could not repoint %s to %s", qPrintable(r->live), qPrintable(restore));
    repointDesktopFiles(r->desktopFiles, r->installed, restore);
    r->state = QStringLiteral("rolledBack");
    r->reason = reason;
    if (!r->rejected.contains(r->to))
        r->rejected << r->to;
    writeSwapRecord(path, *r, &error);
    return {};
}

bool isRejected(const QString &path, const QString &version) {
    if (path.isEmpty() || version.isEmpty() || !QFileInfo::exists(path))
        return false;
    const auto r = readSwapRecord(path);
    return r && r->rejected.contains(version);
}

QStringList regressions(const Health &before, const Health &after) {
    QStringList out;
    for (auto it = before.constBegin(); it != before.constEnd(); ++it)
        if (it.value() && !after.value(it.key(), false))
            out << it.key();
    return out;
}

QStringList watchSwap(const Health &before, const std::function<Health()> &probe, const WatchTiming &t,
                      const std::function<bool(int)> &sleep) {
    const auto wait = [&](int ms) {
        if (sleep)
            return sleep(ms);
        QThread::msleep(ulong(ms));
        return true;
    };
    QStringList worse;
    for (int waited = 0;; waited += t.pollMs) {
        worse = regressions(before, probe());
        if (worse.isEmpty() || waited >= t.recoverMs)
            break;
        if (!wait(t.pollMs))
            return {};
    }
    if (!worse.isEmpty())
        return worse;
    bool lastBad = false;
    for (int i = 0; i < t.steadyChecks; ++i) {
        if (!wait(t.steadyGapMs))
            return {};
        worse = regressions(before, probe());
        if (!worse.isEmpty() && lastBad)
            return worse;
        lastBad = !worse.isEmpty();
    }
    return lastBad ? worse : QStringList();
}

} // namespace hxui::update
