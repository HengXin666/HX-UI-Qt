// Staged swap with a rollback watchdog, in the hx-pxy launcher's style, for AppImages and daemons.
//
// The swap record (<install dir>/.old/<app>.swap.json, a StateFile of schema 1) is written by whoever put the new
// file in place: HxUpdater, or packaging/hx-appimage-install.sh, which writes the same format. It names the path
// that is started (live: a stable symlink or the file), the new file, the previous file kept in .old/ and where it
// goes back to. The new build then:
//   1. calls guardStartup() first thing in main(): it counts unconfirmed starts of the new file; past maxAttempts it
//      restores the previous file, marks the version rejected and answers RolledBack with the path to start instead
//   2. calls confirmSwap() once it works (window shown, daemon serving); the previous file stays in .old/
// A supervisor that can measure health (hx-pxy style) takes a Health before the swap and runs watchSwap() after it;
// a non-empty answer is what got worse, and rollbackSwap() undoes the swap. HxUpdater skips rejected versions.
//
//   const QString rec = swapRecordForAppImage("HX-MiteMite");
//   const auto g = guardStartup(rec, qEnvironmentVariable("APPIMAGE"));
//   if (g.verdict == StartupVerdict::RolledBack) { HxUpdater::startDetachedClean(g.restartPath); return 0; }
//   ...after the main window is up: confirmSwap(rec);
#pragma once

#include <QMap>
#include <QString>
#include <QStringList>
#include <functional>
#include <optional>

namespace hxui::update {

inline constexpr int kSwapRecordSchema = 1;
inline constexpr int kDefaultStartAttempts = 2;

struct SwapRecord {
    QString app;            // the asset prefix, e.g. HX-MiteMite
    QString live;           // the path that is started (stable symlink, or the file itself)
    QString installed;      // the new file
    QString previous;       // the file it replaced, kept in .old/
    QString restore;        // where previous goes back on a rollback
    QString from, to;       // versions
    QString state;          // pending, confirmed, rolledBack
    int attempts = 0;       // starts of the new file not yet confirmed
    QStringList desktopFiles; // .desktop files repointed to installed, repointed back on a rollback
    QStringList rejected;   // versions rolled back; the updater does not offer them again
    QString reason;         // why the last rollback happened
};

// <installDir>/.old/<app>.swap.json
QString swapRecordPath(const QString &installDir, const QString &app);
// The record next to $APPIMAGE (resolved through symlinks); empty when not started as an AppImage
QString swapRecordForAppImage(const QString &app);

std::optional<SwapRecord> readSwapRecord(const QString &path, QString *error = nullptr);
bool writeSwapRecord(const QString &path, const SwapRecord &record, QString *error = nullptr);
// After the new file is in place: state pending, no attempts; versions already rejected stay rejected
bool markSwapPending(const QString &path, SwapRecord record, QString *error = nullptr);

enum class StartupVerdict {
    NoSwap,     // nothing pending for this file
    Pending,    // this start was counted; confirm it once the build works
    RolledBack, // restartPath is the previous build: start it and exit
    Failed,     // a rollback was due and failed; message says why
};
struct StartupCheck {
    StartupVerdict verdict = StartupVerdict::NoSwap;
    QString restartPath;
    QString message;
};
StartupCheck guardStartup(const QString &path, const QString &runningFile, int maxAttempts = kDefaultStartAttempts);
bool confirmSwap(const QString &path, QString *error = nullptr);
// Puts the previous file back (atomic rename), repoints live and the .desktop files, rejects the version.
// Returns an error, empty on success.
QString rollbackSwap(const QString &path, const QString &reason);
bool isRejected(const QString &path, const QString &version);

// Named health checks, true while working (e.g. "ready", "serving", "bus name")
using Health = QMap<QString, bool>;
// The checks that worked before and fail after; a check that already failed is never blamed on the swap
QStringList regressions(const Health &before, const Health &after);
struct WatchTiming {
    int recoverMs = 30000;  // how long the new build may take to be as good as before
    int pollMs = 1000;
    int steadyChecks = 3;   // then it has to stay so this many readings in a row (one bad reading forgiven)
    int steadyGapMs = 2000;
};
// Empty: keep the swap. Otherwise what got worse. sleep(ms) returns false to cancel (then empty); the default sleeps.
QStringList watchSwap(const Health &before, const std::function<Health()> &probe, const WatchTiming &timing = {},
                      const std::function<bool(int)> &sleep = {});

} // namespace hxui::update
