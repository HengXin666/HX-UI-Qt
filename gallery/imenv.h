// Input method environment for the gallery's text fields on Plasma Wayland. The session exports QT_IM_MODULE=fcitx,
// but an AppImage's Qt has no fcitx plugin unless one is bundled, so typing went nowhere. On Wayland the compositor
// speaks text-input-v3 (KWin with Fcitx 5 as its virtual keyboard) and Qt's wayland plugin implements it without any
// plugin: the decision puts "wayland" first and keeps the requested module (the bundled fcitx5 plugin) as the
// fallback. Nothing here is X11: on Wayland QT_QPA_PLATFORM is pinned to wayland so Qt never falls back to xcb.
// Same logic as HX-Island src/ui/im_env.h (its PR #103).
//   applyImEnvironment() before QGuiApplication; decideImEnvironment() is the pure part (tests/tst_imenv.cpp)
#pragma once

#include <QByteArray>
#include <QList>
#include <QPair>
#include <QString>

namespace hxgallery {

struct ImEnvInput {
    QString qpaPlatform;      // QT_QPA_PLATFORM
    QString waylandDisplay;   // WAYLAND_DISPLAY
    QString sessionType;      // XDG_SESSION_TYPE
    QString imModule;         // QT_IM_MODULE
    QString imModules;        // QT_IM_MODULES (Qt >= 6.7 reads this list before QT_IM_MODULE)
    int qtVersion = 0;        // runtime Qt, as QT_VERSION_CHECK
    bool requestedPluginPresent = false; // a platforminputcontexts plugin for imModule is installed
};

struct ImEnvDecision {
    bool wayland = false;
    // env changes in order: second is the new value, a null QString means unset
    QList<QPair<QByteArray, QString>> set;
    QString mode;   // what Qt will use: "wayland;fcitx", "wayland", "fcitx", "none"
    QString reason; // one line for the log
};

ImEnvDecision decideImEnvironment(const ImEnvInput &in);

// Reads the real environment, applies the decision, logs "[ime] ...". Call before QGuiApplication.
ImEnvDecision applyImEnvironment();
// true when a platforminputcontexts plugin answering `key` (fcitx, fcitx5, ibus, ...) is installed beside the
// executable (AppImage: usr/plugins), in Qt's plugin dir or in QT_PLUGIN_PATH
bool imPluginPresent(const QString &key);

} // namespace hxgallery
