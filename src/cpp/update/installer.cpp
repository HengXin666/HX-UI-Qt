#include "installer.h"

#include "version.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <algorithm>
#include <cstdio>
#include <unistd.h>

namespace hxui::update {

namespace {

const QString kBackupDir = QStringLiteral(".old");

bool renameOver(const QString &from, const QString &to) {
    return std::rename(QFile::encodeName(from).constData(), QFile::encodeName(to).constData()) == 0;
}

// Keep the backup just made and the newest (count - 1) others, as hx-appimage-install.sh does; files of other apps
// in .old (other prefixes) are left alone
void pruneBackups(const QDir &dir, const QString &prefix, const QString &keep, int count) {
    if (prefix.isEmpty())
        return;
    int kept = 1;
    for (const QFileInfo &f : dir.entryInfoList({prefix + QStringLiteral("*.AppImage")}, QDir::Files, QDir::Time))
        if (f.fileName() != keep && ++kept > count)
            QFile::remove(f.absoluteFilePath());
}

} // namespace

InstallResult installAppImage(const QString &part, const QString &current, const QString &oldVersion,
                              const QString &newVersion, const QString &backupPrefix, int keepOld) {
    InstallResult r;
    const QFileInfo cur(current);
    QDir dir = cur.absoluteDir();
    if (!QFile::setPermissions(part, QFile::permissions(part) | QFileDevice::ExeOwner | QFileDevice::ExeGroup |
                                         QFileDevice::ExeOther | QFileDevice::ReadGroup | QFileDevice::ReadOther)) {
        r.error = QStringLiteral("无法设为可执行: ") + part;
        return r;
    }
    if (!dir.mkpath(kBackupDir)) {
        r.error = QStringLiteral("无法创建备份目录: ") + dir.filePath(kBackupDir);
        return r;
    }
    const QDir backups(dir.filePath(kBackupDir));
    r.backupPath = backups.filePath(cur.fileName());
    r.newPath = dir.filePath(targetFileName(cur.fileName(), oldVersion, newVersion));
    QFile::remove(r.backupPath);

    if (r.newPath == cur.absoluteFilePath()) {
        // Same name: hard-link a backup of the old file first, then rename the new one over it atomically,
        // so the path holds a complete file at every moment
        const QByteArray from = QFile::encodeName(current), to = QFile::encodeName(r.backupPath);
        if (::link(from.constData(), to.constData()) != 0 && !QFile::copy(current, r.backupPath)) {
            r.error = QStringLiteral("无法备份旧文件到 ") + r.backupPath;
            return r;
        }
        if (!renameOver(part, r.newPath)) {
            r.error = QStringLiteral("无法替换 ") + r.newPath;
            return r;
        }
    } else {
        if (!renameOver(part, r.newPath)) {
            r.error = QStringLiteral("无法写入 ") + r.newPath;
            return r;
        }
        if (!renameOver(current, r.backupPath))
            qWarning("[update] old file kept in place: %s", qPrintable(current));
    }
    pruneBackups(backups, backupPrefix, cur.fileName(), std::max(1, keepOld));
    return r;
}

bool repointStableLink(const QString &link, const QString &oldPath, const QString &newPath) {
    const QFileInfo l(link);
    const QFileInfo target(newPath);
    // symLinkTarget resolves a relative target against the link's directory
    if (!l.isSymLink() || l.absoluteFilePath() == target.absoluteFilePath() ||
        l.symLinkTarget() != QFileInfo(oldPath).absoluteFilePath())
        return false;
    const bool sameDir = l.absolutePath() == target.absolutePath();
    const QString tmp = link + QStringLiteral(".new");
    QFile::remove(tmp);
    if (!QFile::link(sameDir ? target.fileName() : target.absoluteFilePath(), tmp))
        return false;
    if (!renameOver(tmp, link)) {
        QFile::remove(tmp);
        return false;
    }
    return true;
}

int repointDesktopFiles(const QStringList &files, const QString &oldExe, const QString &newExe) {
    int changed = 0;
    if (oldExe == newExe)
        return 0;
    for (const QString &path : files) {
        QFile in(path);
        if (!in.open(QIODevice::ReadOnly))
            continue;
        QString text = QString::fromUtf8(in.readAll());
        in.close();
        if (!text.contains(oldExe))
            continue;
        text.replace(oldExe, newExe);
        QSaveFile out(path);
        if (out.open(QIODevice::WriteOnly) && out.write(text.toUtf8()) >= 0 && out.commit())
            ++changed;
    }
    return changed;
}

} // namespace hxui::update
