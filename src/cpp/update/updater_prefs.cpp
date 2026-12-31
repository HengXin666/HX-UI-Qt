// HxUpdater's preferences (autoCheck, autoInstall, lastCheck, checkIntervalHours) in QSettings or settingsFile
#include "updater.h"

#include <QSettings>
#include <memory>

namespace hxui {

namespace {
std::unique_ptr<QSettings> openPrefs(const QString &file) {
    return file.isEmpty() ? std::make_unique<QSettings>() : std::make_unique<QSettings>(file, QSettings::IniFormat);
}
} // namespace

void HxUpdater::setSettingsGroup(const QString &group) {
    if (group == settingsGroup_)
        return;
    settingsGroup_ = group;
    loadPrefs();
    emit configChanged();
}

void HxUpdater::setSettingsFile(const QString &path) {
    if (path == settingsFile_)
        return;
    settingsFile_ = path;
    loadPrefs();
    emit configChanged();
}

void HxUpdater::loadPrefs() {
    if (settingsGroup_.isEmpty())
        return;
    const auto s = openPrefs(settingsFile_);
    s->beginGroup(settingsGroup_);
    autoCheck_ = s->value(QStringLiteral("autoCheck"), autoCheck_).toBool();
    autoInstall_ = s->value(QStringLiteral("autoInstall"), autoInstall_).toBool();
    lastCheck_ = s->value(QStringLiteral("lastCheck"), lastCheck_).toLongLong();
    checkIntervalHours_ = s->value(QStringLiteral("checkIntervalHours"), checkIntervalHours_).toInt();
    emit prefsChanged();
}

void HxUpdater::savePrefs() {
    emit prefsChanged();
    if (settingsGroup_.isEmpty())
        return;
    const auto s = openPrefs(settingsFile_);
    s->beginGroup(settingsGroup_);
    s->setValue(QStringLiteral("autoCheck"), autoCheck_);
    s->setValue(QStringLiteral("autoInstall"), autoInstall_);
    s->setValue(QStringLiteral("lastCheck"), lastCheck_);
    s->setValue(QStringLiteral("checkIntervalHours"), checkIntervalHours_);
}

void HxUpdater::setAutoCheck(bool on) {
    if (autoCheck_ != on) {
        autoCheck_ = on;
        savePrefs();
    }
}
void HxUpdater::setAutoInstall(bool on) {
    if (autoInstall_ != on) {
        autoInstall_ = on;
        savePrefs();
    }
}
void HxUpdater::setCheckIntervalHours(int hours) {
    if (hours >= 0 && checkIntervalHours_ != hours) {
        checkIntervalHours_ = hours;
        savePrefs();
    }
}
void HxUpdater::setLastCheck(qint64 secs) {
    if (lastCheck_ != secs) {
        lastCheck_ = secs;
        savePrefs();
    }
}

} // namespace hxui
