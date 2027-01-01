// HX-UI-Qt consumer header. Include it in exactly one source file (main.cpp): it imports the static QML
// plugin so `import HxUi` resolves. Call hxui::init(app) once after creating the QGuiApplication.
#pragma once

#include <QGuiApplication>
#include <QString>
#include <QtQml/qqmlextensionplugin.h>

#ifndef HXUI_NO_PLUGIN_IMPORT
Q_IMPORT_QML_PLUGIN(HxUiPlugin)
#endif

namespace hxui {
// Application font = the first installed family of the HX-UI stack plus every installed CJK, script, emoji and
// symbol fallback (see src/cpp/fonts.h), so mixed-script text never draws tofu.
void init(QGuiApplication &app);
// Vibrancy (Theme.translucentSidebar): ask for an 8-bit alpha channel on every window created from now on
// (QSurfaceFormat::defaultFormat and QQuickWindow::setDefaultAlphaBuffer). Call it in main() before the first
// window is created (before engine.load). Without an alpha buffer the Wayland surface is opaque (Qt Wayland sends
// the whole window as the opaque region) and KWin has nothing to blur. AppWindow's color "transparent" already
// asks for alpha on its own window; this also covers windows whose format is set before QML runs, and the
// popups/notices that must not be opaque. HXUI_TRANSLUCENCY=0 turns it off (returns false).
bool prepareTranslucency();
// Library version, e.g. "0.1.0"
QString version();
// Font diagnostics for an app's --font-report: font lists and the tofu count of sample (or given) texts.
QString fontReport(const QStringList &samples = {});
} // namespace hxui
