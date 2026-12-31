#include "themeicons.h"

#include <QCoreApplication>
#include <QIcon>
#include <QPixmap>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QThread>
#include <QUrl>

#include <algorithm>

namespace hxui {

namespace {

bool isUrl(const QString &s) {
    const qsizetype colon = s.indexOf(QLatin1Char(':'));
    return colon > 1 && (s.mid(colon, 3) == QLatin1String("://") || s.startsWith(QLatin1String("file:"))
                         || s.startsWith(QLatin1String("qrc:")) || s.startsWith(QLatin1String("data:")));
}

QImage render(const QString &name, int edge) {
    const QIcon icon = QIcon::fromTheme(name);
    return icon.isNull() ? QImage() : icon.pixmap(QSize(edge, edge)).toImage();
}

class ThemeIconProvider : public QQuickImageProvider {
public:
    ThemeIconProvider() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &requested) override {
        const QString name = QUrl::fromPercentEncoding(id.toUtf8());
        const int edge = std::clamp(std::max(requested.width(), requested.height()) > 0
                                        ? std::max(requested.width(), requested.height()) : 32, 8, 512);
        QImage img;
        if (QThread::currentThread() == qApp->thread())
            img = render(name, edge);
        else // an asynchronous Image: the icon theme is read on the GUI thread
            QMetaObject::invokeMethod(qApp, [&] { img = render(name, edge); }, Qt::BlockingQueuedConnection);
        if (size)
            *size = img.size();
        return img;
    }
};

} // namespace

bool ThemeIcons::hasThemeIcon(const QString &name) {
    return !name.isEmpty() && QIcon::hasThemeIcon(name);
}

QString ThemeIcons::urlFor(const QString &icon) {
    if (icon.isEmpty())
        return {};
    if (isUrl(icon))
        return icon;
    if (icon.startsWith(QLatin1Char('/')))
        return QUrl::fromLocalFile(icon).toString();
    return QStringLiteral("image://%1/%2").arg(QLatin1String(providerId),
                                               QString::fromUtf8(QUrl::toPercentEncoding(icon)));
}

QString ThemeIcons::source(const QString &icon) {
    const bool themeName = !isUrl(icon) && !icon.startsWith(QLatin1Char('/'));
    return themeName && !hasThemeIcon(icon) ? QString() : urlFor(icon);
}

ThemeIcons::ThemeIcons(QQmlEngine *engine, QObject *parent) : QObject(parent) {
    registerProvider(engine);
}

void ThemeIcons::registerProvider(QQmlEngine *engine) {
    if (engine && !engine->imageProvider(QLatin1String(providerId)))
        engine->addImageProvider(QLatin1String(providerId), new ThemeIconProvider);
}

} // namespace hxui
