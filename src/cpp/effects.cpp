#include "effects.h"

#include <QPainter>
#include <QPainterPath>


namespace hxui {

RippleWave::RippleWave(QQuickItem *parent) : QQuickPaintedItem(parent) { setAntialiasing(true); }

void RippleWave::paint(QPainter *p) {
    if (m_alpha <= 0 || m_radius <= 0)
        return;
    const QRectF r = boundingRect();
    const qreal c = std::min({m_corner, r.width() / 2, r.height() / 2});
    p->setRenderHint(QPainter::Antialiasing);
    QPainterPath clip;
    clip.addRoundedRect(r, c, c);
    QPainterPath disc;
    disc.addEllipse(m_center, m_radius, m_radius);
    QColor ink = m_ink;
    ink.setAlphaF(float(std::clamp(m_alpha, 0.0, 1.0) * m_ink.alphaF()));
    p->fillPath(clip.intersected(disc), ink);
}

#define HXUI_SETTER(Cls, name, T, member)                                                                              \
    void Cls::name(T v) {                                                                                              \
        if (member == v)                                                                                               \
            return;                                                                                                    \
        member = v;                                                                                                    \
        emit changed();                                                                                                \
        update();                                                                                                      \
    }

HXUI_SETTER(RippleWave, setCenter, QPointF, m_center)
HXUI_SETTER(RippleWave, setRippleRadius, qreal, m_radius)
HXUI_SETTER(RippleWave, setCornerRadius, qreal, m_corner)
HXUI_SETTER(RippleWave, setAlpha, qreal, m_alpha)
HXUI_SETTER(RippleWave, setInk, const QColor &, m_ink)

RevealImage::RevealImage(QQuickItem *parent) : QQuickPaintedItem(parent) {}

bool RevealImage::capture(QQuickWindow *window) {
    if (!window || !window->isExposed())
        return false;
    m_image = window->grabWindow();
    emit changed();
    update();
    return !m_image.isNull();
}

void RevealImage::clear() {
    m_image = QImage();
    emit changed();
    update();
}

void RevealImage::paint(QPainter *p) {
    if (m_image.isNull())
        return;
    const QRectF r = boundingRect();
    if (m_radius >= 0) {
        QPainterPath keep;
        keep.addRect(r);
        QPainterPath hole;
        hole.addEllipse(m_center, m_radius, m_radius);
        p->setRenderHint(QPainter::Antialiasing);
        p->setClipPath(keep.subtracted(hole));
    }
    p->setRenderHint(QPainter::SmoothPixmapTransform);
    p->drawImage(r, m_image);
}

HXUI_SETTER(RevealImage, setCenter, QPointF, m_center)
HXUI_SETTER(RevealImage, setRevealRadius, qreal, m_radius)

#undef HXUI_SETTER

} // namespace hxui
