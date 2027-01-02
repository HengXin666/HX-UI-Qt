#include "glassbackdrop.h"

#include <QCache>
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QQuickWindow>
#include <QScreen>
#include <QUrl>
#include <algorithm>
#include <cmath>

namespace {
QString localPath(const QString &s) {
    if (s.startsWith(QLatin1String("qrc:")))
        return QLatin1Char(':') + QUrl(s).path();
    if (s.startsWith(QLatin1String("file:")))
        return QUrl(s).toLocalFile();
    return s;
}

// one horizontal + one vertical running-sum box blur pass over premultiplied ARGB32
void boxBlur(QImage &img, int r) {
    if (r < 1)
        return;
    const int w = img.width(), h = img.height();
    QList<QRgb> line(std::max(w, h));
    auto pass = [&](int count, int len, auto at) {
        for (int i = 0; i < count; ++i) {
            for (int j = 0; j < len; ++j)
                line[j] = *at(i, j);
            int s[4] = {0, 0, 0, 0};
            auto add = [&](QRgb c, int sign) {
                s[0] += sign * qRed(c); s[1] += sign * qGreen(c); s[2] += sign * qBlue(c); s[3] += sign * qAlpha(c);
            };
            for (int k = -r; k <= r; ++k)
                add(line[std::clamp(k, 0, len - 1)], 1);
            const int n = 2 * r + 1;
            for (int j = 0; j < len; ++j) {
                *at(i, j) = qRgba(s[0] / n, s[1] / n, s[2] / n, s[3] / n);
                add(line[std::clamp(j - r, 0, len - 1)], -1);
                add(line[std::clamp(j + r + 1, 0, len - 1)], 1);
            }
        }
    };
    pass(h, w, [&](int y, int x) { return reinterpret_cast<QRgb *>(img.scanLine(y)) + x; });
    pass(w, h, [&](int x, int y) { return reinterpret_cast<QRgb *>(img.scanLine(y)) + x; });
}
} // namespace

QImage HxGlassBackdrop::processed(const QString &source, qreal blur, qreal saturation, qreal grain, int width) {
    static QCache<QString, QImage> cache(8 * 1024); // cost in KiB
    const QString key = QStringLiteral("%1|%2|%3|%4|%5").arg(source).arg(blur).arg(saturation).arg(grain).arg(width);
    if (QImage *hit = cache.object(key))
        return *hit;
    QImageReader reader(localPath(source));
    const QSize full = reader.size();
    if (full.isValid() && full.width() > width * 2) // decode scaled where the format can (JPEG): fast
        reader.setScaledSize(QSize(width * 2, std::max(1, full.height() * width * 2 / full.width())));
    QImage img = reader.read();
    if (img.isNull())
        return {};
    img = img.scaledToWidth(width, Qt::SmoothTransformation).convertToFormat(QImage::Format_ARGB32);
    const int r = std::max(1, int(std::lround(blur * width)));
    for (int i = 0; i < 3; ++i) // three box passes ~ a gaussian
        boxBlur(img, r);
    const double sat = saturation;
    for (int y = 0; y < img.height(); ++y) {
        QRgb *px = reinterpret_cast<QRgb *>(img.scanLine(y));
        for (int x = 0; x < img.width(); ++x) {
            const double R = qRed(px[x]), G = qGreen(px[x]), B = qBlue(px[x]);
            const double L = 0.2126 * R + 0.7152 * G + 0.0722 * B;
            // cheap hash noise, fixed per pixel (no animation): +-grain*4 levels
            const double n = grain > 0 ? ((((x * 73856093) ^ (y * 19349663)) & 255) / 255.0 - 0.5) * grain * 8 : 0;
            auto ch = [&](double c) { return std::clamp(int(std::lround(L + (c - L) * sat + n)), 0, 255); };
            px[x] = qRgba(ch(R), ch(G), ch(B), 255);
        }
    }
    cache.insert(key, new QImage(img), std::max<qsizetype>(1, img.sizeInBytes() / 1024));
    return img;
}

HxGlassBackdrop::HxGlassBackdrop(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setAntialiasing(true);
    setFillColor(Qt::transparent);
    moveTimer_.setSingleShot(true);
    moveTimer_.setInterval(33);
    connect(&moveTimer_, &QTimer::timeout, this, [this] { update(); });
}

void HxGlassBackdrop::reprocess() {
    const bool was = ready();
    image_ = source_.isEmpty() ? QImage() : processed(source_, blur_, saturation_, grain_);
    if (was != ready())
        emit readyChanged();
    update();
}

#define HX_SETTER(T, name, member, after)                                                                          \
    void HxGlassBackdrop::name(T v) {                                                                              \
        if (member == v)                                                                                           \
            return;                                                                                                \
        member = v;                                                                                                \
        after;                                                                                                     \
        emit changed();                                                                                            \
    }
HX_SETTER(const QString &, setSource, source_, reprocess())
HX_SETTER(const QRectF &, setSceneRect, sceneRect_, update())
HX_SETTER(qreal, setRadius, radius_, update())
HX_SETTER(bool, setRoundLeft, roundLeft_, update())
HX_SETTER(bool, setRoundRight, roundRight_, update())
HX_SETTER(qreal, setBlur, blur_, reprocess())
HX_SETTER(qreal, setSaturation, saturation_, reprocess())
HX_SETTER(qreal, setGrain, grain_, reprocess())
#undef HX_SETTER

void HxGlassBackdrop::geometryChange(const QRectF &n, const QRectF &o) {
    QQuickPaintedItem::geometryChange(n, o);
    update();
}

void HxGlassBackdrop::itemChange(ItemChange change, const ItemChangeData &data) {
    QQuickPaintedItem::itemChange(change, data);
    if (change == ItemSceneChange)
        watchWindow(data.window);
}

void HxGlassBackdrop::watchWindow(QQuickWindow *w) {
    disconnect(cx_);
    disconnect(cy_);
    disconnect(frame_);
    if (!w)
        return;
    // a window move only shifts the sampled part: repaint, throttled
    auto moved = [this] { if (sceneRect_.isEmpty() && !moveTimer_.isActive()) moveTimer_.start(); };
    cx_ = connect(w, &QWindow::xChanged, this, moved);
    cy_ = connect(w, &QWindow::yChanged, this, moved);
    // an ancestor moved us inside the window (collapse, layout): checked only on frames that render anyway
    frame_ = connect(w, &QQuickWindow::afterAnimating, this, [this] {
        const QPointF p = mapToScene(QPointF(0, 0));
        if (p != lastScene_ && isVisible())
            update();
    });
}

QRectF HxGlassBackdrop::wallRect() const {
    QRectF r = sceneRect_;
    if (r.isEmpty() && window()) {
        const QWindow *w = window();
        const QRect s = w->screen() ? w->screen()->geometry() : QRect(0, 0, w->width(), w->height());
        r = QRectF(s.x() - w->x(), s.y() - w->y(), s.width(), s.height());
    }
    return r.translated(-mapToScene(QPointF(0, 0)));
}

void HxGlassBackdrop::paint(QPainter *painter) {
    lastScene_ = mapToScene(QPointF(0, 0));
    if (image_.isNull() || width() <= 0 || height() <= 0)
        return;
    const QRectF wall = wallRect();
    if (wall.isEmpty())
        return;
    // crop the image to the wall's aspect (fill), like a desktop's default wallpaper mode
    QRectF src(QPointF(0, 0), QSizeF(image_.size()));
    const qreal ia = src.width() / src.height(), wa = wall.width() / wall.height();
    if (ia > wa)
        src = QRectF((src.width() - src.height() * wa) / 2, 0, src.height() * wa, src.height());
    else
        src = QRectF(0, (src.height() - src.width() / wa) / 2, src.width(), src.width() / wa);
    QTransform t;
    t.translate(wall.x(), wall.y());
    t.scale(wall.width() / src.width(), wall.height() / src.height());
    t.translate(-src.x(), -src.y());
    QBrush brush(image_);
    brush.setTransform(t);

    const qreal w = width(), h = height(), rl = roundLeft_ ? radius_ : 0, rr = roundRight_ ? radius_ : 0;
    QPainterPath path;
    path.moveTo(rl, 0);
    path.lineTo(w - rr, 0);
    path.arcTo(w - 2 * rr, 0, 2 * rr, 2 * rr, 90, -90);
    path.lineTo(w, h - rr);
    path.arcTo(w - 2 * rr, h - 2 * rr, 2 * rr, 2 * rr, 0, -90);
    path.lineTo(rl, h);
    path.arcTo(0, h - 2 * rl, 2 * rl, 2 * rl, 270, -90);
    path.lineTo(0, rl);
    path.arcTo(0, 0, 2 * rl, 2 * rl, 180, -90);
    path.closeSubpath();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setRenderHint(QPainter::SmoothPixmapTransform);
    painter->fillPath(path, brush);
}
