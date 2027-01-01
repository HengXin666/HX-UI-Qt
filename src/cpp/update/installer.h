// Put a downloaded, verified AppImage in place: the new file is renamed over atomically and the old one
// is kept in .old/ next to it (keepOld builds of the app, as hx-appimage-install.sh). From HXLoLi-Studio's src/update/installer.{h,cpp}; the backup prune
// takes the asset prefix instead of a fixed "HXLoLi_Studio-".
#pragma once

#include <QString>
#include <QStringList>

namespace hxui::update {

struct InstallResult {
    QString newPath;    // the path to start from now on
    QString backupPath; // backup of the old file
    QString error;      // non-empty on failure; the original file is left untouched
};

// part must sit in the same directory as current (so rename is atomic). When the file name carries the old
// version, the new file takes the new version in its name; the old file moves into .old/. Of the backups whose
// names start with backupPrefix the newest keepOld stay (empty prefix: all stay).
InstallResult installAppImage(const QString &part, const QString &current, const QString &oldVersion,
                              const QString &newVersion, const QString &backupPrefix, int keepOld = 3);

// Repoint the symlink `link` to newPath (relative target, swapped in atomically) when it currently points at
// oldPath; returns whether it changed. Missing links and links to other files are left alone.
bool repointStableLink(const QString &link, const QString &oldPath, const QString &newPath);

// Replace oldExe with newExe in .desktop files (autostart entries...); returns how many files changed
int repointDesktopFiles(const QStringList &files, const QString &oldExe, const QString &newExe);

} // namespace hxui::update
