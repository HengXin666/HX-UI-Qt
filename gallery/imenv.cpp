// Input method environment (imenv.h)
#include "imenv.h"

#include <QDir>
#include <QFileInfo>
#include <QLibraryInfo>
#include <QStringList>
#include <QVersionNumber>
#include <QtGlobal>

namespace hxgallery {

namespace {

const QString kWayland = QStringLiteral("wayland");

bool isWaylandPlatform(const QString &p) { return p.startsWith(kWayland); } // wayland, wayland-egl, "wayland;xcb"

} // namespace

ImEnvDecision decideImEnvironment(const ImEnvInput &in) {
    ImEnvDecision d;
    const QString platform = in.qpaPlatform.trimmed();
    if (platform.isEmpty() || platform.startsWith(QLatin1String("xcb"))) {
        // never X11: a Wayland session gets the wayland plugin even when something exported xcb
        if (!in.waylandDisplay.isEmpty() || in.sessionType == kWayland) {
            d.wayland = true;
            d.set.append({"QT_QPA_PLATFORM", kWayland});
        }
    } else {
        d.wayland = isWaylandPlatform(platform);
    }
    const QString requested = in.imModule.trimmed();
    if (!d.wayland) {
        d.mode = requested.isEmpty() ? QStringLiteral("none") : requested;
        d.reason = QStringLiteral("not on Wayland (%1), input method left as is").arg(platform.isEmpty() ? QStringLiteral("no display") : platform);
        return d;
    }
    const QStringList already = in.imModules.split(QLatin1Char(';'), Qt::SkipEmptyParts);
    if (in.qtVersion >= QT_VERSION_CHECK(6, 7, 0)) {
        if (already.contains(kWayland)) {
            d.mode = already.join(QLatin1Char(';'));
            d.reason = QStringLiteral("QT_IM_MODULES already names wayland");
            return d;
        }
        QStringList list{kWayland};
        for (const QString &m : already + QStringList{requested})
            if (!m.isEmpty() && !list.contains(m))
                list << m;
        d.mode = list.join(QLatin1Char(';'));
        d.set.append({"QT_IM_MODULES", d.mode});
        d.reason = QStringLiteral("Wayland text-input first%1")
                       .arg(list.size() > 1 ? QStringLiteral(", then %1 (%2)").arg(list.mid(1).join(QLatin1Char(';')),
                                                                     in.requestedPluginPresent ? QStringLiteral("plugin present") : QStringLiteral("no plugin"))
                                            : QString());
        return d;
    }
    // Qt < 6.7 reads one module; the wayland plugin uses text-input only when none is requested
    if (!requested.isEmpty() && requested != kWayland && in.requestedPluginPresent) {
        d.mode = requested;
        d.reason = QStringLiteral("Qt < 6.7: keeping %1, its plugin is installed").arg(requested);
        return d;
    }
    d.mode = kWayland;
    if (!requested.isEmpty())
        d.set.append({"QT_IM_MODULE", QString()});
    d.reason = requested.isEmpty() || requested == kWayland
                   ? QStringLiteral("Qt < 6.7: Wayland text-input")
                   : QStringLiteral("Qt < 6.7: no %1 plugin, Wayland text-input instead").arg(requested);
    return d;
}

bool imPluginPresent(const QString &key) {
    if (key.isEmpty())
        return false;
    QStringList dirs;
    // before QGuiApplication, QLibraryInfo may not have read the AppImage's qt.conf yet: look beside the binary too
    const QString exe = QFileInfo(QStringLiteral("/proc/self/exe")).canonicalFilePath();
    if (!exe.isEmpty())
        dirs << QFileInfo(exe).dir().absoluteFilePath(QStringLiteral("../plugins"));
    dirs << QLibraryInfo::path(QLibraryInfo::PluginsPath);
    dirs << qEnvironmentVariable("QT_PLUGIN_PATH").split(QLatin1Char(':'), Qt::SkipEmptyParts);
    // fcitx5-qt answers both "fcitx" and "fcitx5"; ibus's plugin is libibusplatforminputcontextplugin
    QStringList names{QStringLiteral("lib%1platforminputcontextplugin.so").arg(key)};
    if (key == QLatin1String("fcitx") || key == QLatin1String("fcitx5"))
        names = {QStringLiteral("libfcitx5platforminputcontextplugin.so"), QStringLiteral("libfcitxplatforminputcontextplugin.so")};
    for (const QString &d : dirs)
        for (const QString &n : names)
            if (QFileInfo::exists(QDir(d).absoluteFilePath(QStringLiteral("platforminputcontexts/") + n)))
                return true;
    return false;
}

ImEnvDecision applyImEnvironment() {
    ImEnvInput in;
    in.qpaPlatform = qEnvironmentVariable("QT_QPA_PLATFORM");
    in.waylandDisplay = qEnvironmentVariable("WAYLAND_DISPLAY");
    in.sessionType = qEnvironmentVariable("XDG_SESSION_TYPE");
    in.imModule = qEnvironmentVariable("QT_IM_MODULE");
    in.imModules = qEnvironmentVariable("QT_IM_MODULES");
    in.qtVersion = [] {
        const QVersionNumber v = QLibraryInfo::version();
        return QT_VERSION_CHECK(v.majorVersion(), v.minorVersion(), v.microVersion());
    }();
    in.requestedPluginPresent = imPluginPresent(in.imModule.trimmed());
    const ImEnvDecision d = decideImEnvironment(in);
    for (const auto &[name, value] : d.set) {
        if (value.isNull())
            qunsetenv(name.constData());
        else
            qputenv(name.constData(), value.toUtf8());
    }
    qInfo("[ime] %s: %s", qPrintable(d.mode), qPrintable(d.reason));
    return d;
}

} // namespace hxgallery
