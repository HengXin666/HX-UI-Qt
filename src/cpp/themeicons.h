// ThemeIcons: icons that are not Lucide strokes, for Menu entries and anything else that takes an image source.
// Exposed to QML as the singleton `ThemeIcons`:
//   ThemeIcons.source("org.kde.dolphin")   -> "image://hxui-theme/org.kde.dolphin" (freedesktop icon theme), or ""
//   ThemeIcons.source("/opt/app/icon.png") -> "file:///opt/app/icon.png"
//   ThemeIcons.source("image://my/x")      -> unchanged (any url with a scheme)
// A theme name the theme does not have gives "", so the caller falls back to a Lucide icon. The image provider is
// added to the engine with the singleton; QIcon is GUI-thread only, so it renders there whichever thread asks.
#pragma once

#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class QJSEngine;
class QQmlEngine;

namespace hxui {

class ThemeIcons : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    // adds the image provider to the engine (none: only source() and urlFor()). Not default-constructible, so QML
    // makes the singleton through create()
    explicit ThemeIcons(QQmlEngine *engine, QObject *parent = nullptr);
    static ThemeIcons *create(QQmlEngine *engine, QJSEngine *) { return new ThemeIcons(engine); }

    // an image source for a theme icon name, an absolute file path or a url; "" when there is nothing to show
    Q_INVOKABLE QString source(const QString &icon);
    // true when the current icon theme (or its fallbacks) has this name
    Q_INVOKABLE static bool hasThemeIcon(const QString &name);

    // the url form without an engine: a url or path as source(), a theme name as image://hxui-theme/<name>
    static QString urlFor(const QString &icon);
    static void registerProvider(QQmlEngine *engine);
    static constexpr const char *providerId = "hxui-theme";
};

} // namespace hxui
