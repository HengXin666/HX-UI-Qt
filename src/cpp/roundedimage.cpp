#include "roundedimage.h"

#include <QImageReader>
#include <QPainter>
#include <QPainterPath>

namespace hxui {

RoundedImage::RoundedImage(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setAntialiasing(true);
}

QString RoundedImage::localPath(const QUrl &url) {
    if (url.isEmpty())
        return {};
    if (url.scheme() == QLatin1String("qrc"))
        return QLatin1Char(':') + url.path();
    if (url.isLocalFile())
        return url.toLocalFile();
    if (url.scheme().isEmpty())
        return url.toString();
    return {};
}

void RoundedImage::setSource(const QUrl &url) {
    if (url == source_)
        return;
    const bool wasReady = ready();
    source_ = url;
    image_ = QImage();
    const QString path = localPath(url);
    if (!path.isEmpty()) {
        QImageReader reader(path);
        reader.setAutoTransform(true);
        image_ = reader.read();
    }
    emit sourceChanged();
    if (wasReady != ready())
        emit readyChanged();
    update();
}

void RoundedImage::setRadius(qreal r) {
    if (qFuzzyCompare(r, radius_))
        return;
    radius_ = r;
    emit radiusChanged();
    update();
}

void RoundedImage::paint(QPainter *p) {
    if (image_.isNull() || width() <= 0 || height() <= 0)
        return;
    p->setRenderHint(QPainter::Antialiasing);
    p->setRenderHint(QPainter::SmoothPixmapTransform);
    const QRectF box(0, 0, width(), height());
    QPainterPath clip;
    clip.addRoundedRect(box, radius_, radius_);
    p->setClipPath(clip);
    // cover: scale to fill, crop the overflow (Image.PreserveAspectCrop)
    const QSizeF src = image_.size();
    const qreal scale = std::max(box.width() / src.width(), box.height() / src.height());
    const QSizeF shown(box.width() / scale, box.height() / scale);
    const QRectF from((src.width() - shown.width()) / 2, (src.height() - shown.height()) / 2, shown.width(), shown.height());
    p->drawImage(box, image_, from);
}

} // namespace hxui
