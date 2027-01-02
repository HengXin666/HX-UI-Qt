#include "wallpaper.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImageReader>
#include <QMap>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QUrl>

QString HxWallpaper::path() {
    if (!done_)
        detect();
    return path_;
}

QString HxWallpaper::origin() {
    if (!done_)
        detect();
    return origin_;
}

void HxWallpaper::reload() {
    const QString before = path_;
    done_ = false;
    detect();
    if (path_ != before)
        emit changed();
}

QString HxWallpaper::resolveImage(const QString &urlOrPath) {
    QString p = urlOrPath.trimmed();
    if (p.startsWith(QLatin1String("file:")))
        p = QUrl(p).toLocalFile();
    if (p.isEmpty())
        return {};
    const QFileInfo fi(p);
    if (fi.isFile())
        return fi.absoluteFilePath();
    if (!fi.isDir())
        return {};
    // a wallpaper package: contents/images/<W>x<H>.<ext>; take the largest
    QString best;
    qint64 bestArea = -1;
    const QDir dir(fi.absoluteFilePath() + QStringLiteral("/contents/images"));
    for (const QFileInfo &f : dir.entryInfoList(QDir::Files)) {
        const QSize s = QImageReader(f.absoluteFilePath()).size();
        const qint64 area = qint64(s.width()) * s.height();
        if (area > bestArea) {
            bestArea = area;
            best = f.absoluteFilePath();
        }
    }
    return best;
}

// [Containments][N] holds lastScreen / wallpaperplugin; [Containments][N][Wallpaper][org.kde.image][General] Image=
QString HxWallpaper::fromPlasmaConfig(const QString &text, int screen) {
    static const QRegularExpression head(QStringLiteral("^\\[Containments\\]\\[(\\d+)\\](.*)$"));
    struct C { int screen = -1; QString image; bool desktop = false; };
    QMap<int, C> cs;
    int cur = -1;
    QString sub;
    for (const QString &raw : text.split(QLatin1Char('\n'))) {
        const QString line = raw.trimmed();
        if (line.startsWith(QLatin1Char('['))) {
            const auto m = head.match(line);
            cur = m.hasMatch() ? m.captured(1).toInt() : -1;
            sub = m.hasMatch() ? m.captured(2) : QString();
            continue;
        }
        if (cur < 0)
            continue;
        const int eq = line.indexOf(QLatin1Char('='));
        if (eq <= 0)
            continue;
        const QString key = line.left(eq).trimmed(), value = line.mid(eq + 1).trimmed();
        C &c = cs[cur];
        if (sub.isEmpty() && key == QLatin1String("lastScreen"))
            c.screen = value.toInt();
        else if (sub.isEmpty() && key == QLatin1String("wallpaperplugin"))
            c.desktop = true;
        else if (sub == QLatin1String("[Wallpaper][org.kde.image][General]") && key == QLatin1String("Image"))
            c.image = value;
    }
    QString first;
    for (const C &c : cs) {
        if (c.image.isEmpty())
            continue;
        if (c.screen == screen)
            return c.image;
        if (first.isEmpty())
            first = c.image;
    }
    return first;
}

QString HxWallpaper::fromGSettingsValue(const QString &value) {
    QString v = value.trimmed();
    if (v.size() >= 2 && (v.startsWith(QLatin1Char('\'')) || v.startsWith(QLatin1Char('"'))))
        v = v.mid(1, v.size() - 2);
    return v;
}

void HxWallpaper::detect() {
    done_ = true;
    path_.clear();
    origin_.clear();
    const QString env = resolveImage(qEnvironmentVariable("HXUI_WALLPAPER"));
    if (!env.isEmpty()) {
        path_ = env;
        origin_ = QStringLiteral("env");
        return;
    }
    const QString cfgDir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    QFile kde(cfgDir + QStringLiteral("/plasma-org.kde.plasma.desktop-appletsrc"));
    if (kde.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QString p = resolveImage(fromPlasmaConfig(QString::fromUtf8(kde.readAll())));
        if (!p.isEmpty()) {
            path_ = p;
            origin_ = QStringLiteral("kde");
            return;
        }
    }
    const QString desktop = qEnvironmentVariable("XDG_CURRENT_DESKTOP").toLower();
    if (QStandardPaths::findExecutable(QStringLiteral("gsettings")).isEmpty() || desktop.contains(QLatin1String("kde")))
        return;
    auto get = [](const QString &schema, const QString &key) {
        QProcess p;
        p.start(QStringLiteral("gsettings"), {QStringLiteral("get"), schema, key});
        if (!p.waitForFinished(800))
            return QString();
        return fromGSettingsValue(QString::fromUtf8(p.readAllStandardOutput()));
    };
    const bool dark = get(QStringLiteral("org.gnome.desktop.interface"), QStringLiteral("color-scheme")).contains(QLatin1String("dark"));
    QString p = dark ? resolveImage(get(QStringLiteral("org.gnome.desktop.background"), QStringLiteral("picture-uri-dark"))) : QString();
    if (p.isEmpty())
        p = resolveImage(get(QStringLiteral("org.gnome.desktop.background"), QStringLiteral("picture-uri")));
    if (!p.isEmpty()) {
        path_ = p;
        origin_ = QStringLiteral("gnome");
    }
}
