// HxWallpaper: finds the desktop wallpaper, the backdrop a Glass material samples when the compositor cannot blur
// behind the window (idea from qtacrylicmaterial, MIT: blur the wallpaper image itself, no compositor needed).
// Order: env HXUI_WALLPAPER=path, KDE Plasma (the org.kde.image `Image=` of the desktop containment on screen 0 in
// ~/.config/plasma-org.kde.plasma.desktop-appletsrc; a wallpaper package picks its largest image), GNOME
// (gsettings org.gnome.desktop.background picture-uri, -dark when the colour scheme prefers dark), else nothing.
//   Glass { wallpaper: HxWallpaper.path }     // "" = none found: Glass falls back to its opaque tint
//   HxWallpaper.reload()                       // after the user changed the wallpaper
// Detection runs once, lazily, on first use of `path` (the GNOME lookup starts one short gsettings process).
#pragma once

#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class HxWallpaper : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString path READ path NOTIFY changed)
    Q_PROPERTY(QString origin READ origin NOTIFY changed) // "env" | "kde" | "gnome" | ""
    Q_PROPERTY(bool found READ found NOTIFY changed)

public:
    explicit HxWallpaper(QObject *parent = nullptr) : QObject(parent) {}

    QString path();
    QString origin();
    bool found() { return !path().isEmpty(); }
    Q_INVOKABLE void reload();

    // parsers, public for tests
    static QString fromPlasmaConfig(const QString &configText, int screen = 0);
    static QString resolveImage(const QString &urlOrPath); // file:// URL or package dir -> an image file
    static QString fromGSettingsValue(const QString &value);  // "'file:///x.jpg'" -> /x.jpg

signals:
    void changed();

private:
    void detect();
    bool done_ = false;
    QString path_, origin_;
};
