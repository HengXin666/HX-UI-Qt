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
// Library version, e.g. "0.1.0"
QString version();
// Font diagnostics for an app's --font-report: font lists and the tofu count of sample (or given) texts.
QString fontReport(const QStringList &samples = {});
} // namespace hxui
