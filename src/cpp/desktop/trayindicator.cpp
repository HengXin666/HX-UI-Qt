#include "trayindicator.h"

#include <QPainter>
#include <QPainterPath>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <cmath>

namespace hxui {

int TrayIndicator::level(double bps) {
    if (!(bps >= 1024))
        return 0;
    if (bps < 64 * 1024)
        return 1;
    if (bps < 1024 * 1024)
        return 2;
    if (bps < 10 * 1024 * 1024)
        return 3;
    return 4;
}

namespace {

constexpr int kSegments = 4;

// One column, in device pixels (integers, so the 22 px icon stays crisp): arrow head (up or down) on top, four
// segments below it, lit bottom-up.
void column(QPainter &p, int x, int top, int w, int arrowH, int seg, int segGap, bool upward, int lit,
            const QColor &on, const QColor &off) {
    QPainterPath arrow;
    const qreal mid = x + w / 2.0;
    if (upward) {
        arrow.moveTo(mid, top);
        arrow.lineTo(x + w, top + arrowH);
        arrow.lineTo(x, top + arrowH);
    } else {
        arrow.moveTo(x, top);
        arrow.lineTo(x + w, top);
        arrow.lineTo(mid, top + arrowH);
    }
    arrow.closeSubpath();
    p.setRenderHint(QPainter::Antialiasing, true);
    p.fillPath(arrow, lit > 0 ? on : off);
    const int bottom = top + arrowH + segGap + kSegments * seg + (kSegments - 1) * segGap;
    const qreal radius = seg >= 4 ? 1.5 : 0;
    p.setRenderHint(QPainter::Antialiasing, radius > 0);
    for (int i = 0; i < kSegments; ++i) { // i = 0 is the bottom segment
        const int y = bottom - (i + 1) * seg - i * segGap;
        QPainterPath r;
        r.addRoundedRect(QRectF(x, y, w, seg), radius, radius);
        p.fillPath(r, i < lit ? on : off);
    }
}

} // namespace

QImage TrayIndicator::render(double up, double down, State state, int size, qreal dpr, const Style &style) {
    const int px = std::max(1, int(std::round(size * dpr)));
    QImage img(px, px, QImage::Format_ARGB32_Premultiplied);
    img.fill(Qt::transparent);
    QPainter p(&img);
    const QColor ink = style.darkPanel ? QColor(0xf4, 0xf4, 0xf5) : QColor(0x27, 0x27, 0x2a);
    QColor off = ink;
    off.setAlphaF(style.darkPanel ? 0.22 : 0.20);
    QColor upOn = style.up, downOn = style.down;
    if (!style.darkPanel) { // the light panel needs the darker shade of each hue to keep contrast
        upOn = upOn.darker(135);
        downOn = downOn.darker(150);
    }
    int upLit = level(up), downLit = level(down);
    switch (state) {
    case Idle:
        upLit = downLit = 0;
        break;
    case Slow:
        upOn = downOn = style.darkPanel ? style.slow : style.slow.darker(125);
        break;
    case Offline:
        upLit = downLit = 0;
        off.setAlphaF(0.16);
        break;
    case Busy:
        break;
    }
    // geometry in device pixels
    const int P = img.width();
    const int pad = std::max(1, int(std::lround(P * 0.05)));
    const int gap = std::max(2, int(std::lround(P * 0.12)));
    const int colW = (P - 2 * pad - gap) / 2;
    const int left = (P - 2 * colW - gap) / 2;
    const int H = P - 2 * pad;
    const int arrowH = std::max(3, int(std::lround(H * 0.30)));
    const int segGap = std::max(1, int(std::lround(H * 0.06)));
    const int seg = std::max(1, (H - arrowH - kSegments * segGap) / kSegments);
    const int used = arrowH + kSegments * segGap + kSegments * seg;
    const int top = pad + (H - used) / 2;
    img.setDevicePixelRatio(1.0);
    column(p, left, top, colW, arrowH, seg, segGap, true, upLit, upOn, off);
    column(p, left + colW + gap, top, colW, arrowH, seg, segGap, false, downLit, downOn, off);
    if (state == Offline) { // a slash across both columns
        QColor c = ink;
        c.setAlphaF(0.75);
        p.setRenderHint(QPainter::Antialiasing, true);
        p.setPen(QPen(c, std::max(1.5, P / 11.0), Qt::SolidLine, Qt::RoundCap));
        p.drawLine(QPointF(left + 1, P - pad - 1), QPointF(P - left - 1, pad + 1));
    }
    p.end();
    img.setDevicePixelRatio(dpr);
    return img;
}

QIcon TrayIndicator::icon(double up, double down, State state, const Style &style) {
    QIcon icon;
    for (int size : {16, 22, 24, 32, 48})
        for (qreal dpr : {1.0, 2.0})
            icon.addPixmap(QPixmap::fromImage(render(up, down, state, size, dpr, style)));
    return icon;
}

QString TrayIndicator::rateText(double bps) {
    static const char *units[] = {"B/s", "KB/s", "MB/s", "GB/s"};
    int u = 0;
    double v = std::max(0.0, bps);
    while (v >= 1024 && u < 3) {
        v /= 1024;
        ++u;
    }
    return u == 0 ? QStringLiteral("%1 %2").arg(qint64(v)).arg(QLatin1String(units[0]))
                  : QStringLiteral("%1 %2").arg(QString::number(v, 'f', v < 100 ? 1 : 0), QLatin1String(units[u]));
}

QString TrayIndicator::tooltip(double up, double down, State state) {
    if (state == Offline)
        return QStringLiteral("离线");
    return QStringLiteral("↑ %1   ↓ %2").arg(rateText(up), rateText(down));
}

TrayIndicator::State TrayIndicator::stateFromString(const QString &s) {
    if (s == QLatin1String("idle"))
        return Idle;
    if (s == QLatin1String("slow"))
        return Slow;
    if (s == QLatin1String("offline"))
        return Offline;
    return Busy;
}

namespace {

class TrayProvider : public QQuickImageProvider {
public:
    TrayProvider() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &) override {
        const QStringList p = id.split(QLatin1Char('/'));
        const QStringList sizeDpr = p.value(4).split(QLatin1Char('@'));
        const int s = std::clamp(sizeDpr.value(0).toInt(), 8, 256);
        const qreal dpr = std::clamp(sizeDpr.value(1, QStringLiteral("1")).toDouble(), 1.0, 4.0);
        TrayIndicator::Style style;
        style.darkPanel = p.value(3) != QLatin1String("light");
        QImage img = TrayIndicator::render(p.value(0).toDouble(), p.value(1).toDouble(),
                                           TrayIndicator::stateFromString(p.value(2)), s, dpr, style);
        img.setDevicePixelRatio(1.0); // QML scales it; the id's size is the logical size
        if (size)
            *size = img.size();
        return img;
    }
};

} // namespace

void TrayIndicator::registerProvider(QQmlEngine *engine) {
    if (engine && !engine->imageProvider(QStringLiteral("hxtray")))
        engine->addImageProvider(QStringLiteral("hxtray"), new TrayProvider);
}

} // namespace hxui
