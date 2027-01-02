#include "wavelayers.h"

#include <QPainter>
#include <QPainterPath>
#include <QPolygonF>
#include <QtMath>
#include <algorithm>

namespace hxui {

WaveLayers::WaveLayers(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setAntialiasing(true);
}

qreal WaveLayers::offsetAt(int layer, qreal x) const {
    if (layer < 0 || layer >= levels_.size())
        return 0;
    const qreal amp = std::clamp(levels_[layer], 0.0, 1.0) * height() / 2 * 0.92;
    const qreal taper = std::pow(std::sin(M_PI * std::clamp(x, 0.0, 1.0)), 2);
    const qreal f = frequency_ * (layer + 1), speed = 1.0 + 0.6 * layer, dir = layer % 2 ? -1 : 1;
    return amp * taper * std::sin(2 * M_PI * (f * x + dir * speed * phase_) + layer * 0.9);
}

void WaveLayers::paint(QPainter *p) {
    const qreal w = width(), h = height(), mid = h / 2;
    if (w < 2 || h < 2 || levels_.isEmpty())
        return;
    p->setRenderHint(QPainter::Antialiasing, true);
    const int steps = std::clamp(int(w / 3), 24, 400);
    // the quietest layer first, so the strongest (base) wave is drawn on top
    for (int layer = int(levels_.size()) - 1; layer >= 0; --layer) {
        QColor c = colors_.isEmpty() ? QColor(Qt::gray) : colors_[layer % colors_.size()].value<QColor>();
        QPainterPath line;
        for (int k = 0; k <= steps; ++k) {
            const qreal x = qreal(k) / steps;
            const QPointF pt(x * w, mid - offsetAt(layer, x));
            k ? line.lineTo(pt) : line.moveTo(pt);
        }
        // only the base wave is filled (stacked translucent fills read as a smudge along the mid line), one polygon
        // per lobe between its mid-line crossings
        if (fillOpacity_ > 0 && layer == 0) {
            QColor f = c;
            f.setAlphaF(c.alphaF() * fillOpacity_);
            p->setPen(Qt::NoPen);
            p->setBrush(f);
            QPolygonF lobe;
            qreal prev = 0, peak = 0;
            auto flush = [&](qreal xEnd) {
                if (lobe.size() > 1 && peak > 0.5) {
                    lobe << QPointF(xEnd, mid) << QPointF(lobe.first().x(), mid);
                    p->drawPolygon(lobe);
                }
                lobe.clear();
                peak = 0;
            };
            for (int k = 0; k <= steps; ++k) {
                const qreal x = qreal(k) / steps, o = offsetAt(layer, x);
                if (k > 0 && (o > 0) != (prev > 0) && o != prev) {
                    const qreal xc = (qreal(k - 1) + prev / (prev - o)) / steps * w; // where it crosses the mid line
                    flush(xc);
                    lobe << QPointF(xc, mid);
                }
                lobe << QPointF(x * w, mid - o);
                peak = std::max(peak, std::abs(o));
                prev = o;
            }
            flush(w);
        }
        QPen pen(c, lineWidth_ * (layer == 0 ? 1.0 : 0.8));
        pen.setCapStyle(Qt::RoundCap);
        pen.setJoinStyle(Qt::RoundJoin);
        p->strokePath(line, pen);
    }
}

void WaveLayers::setLevels(const QList<qreal> &v) {
    if (v == levels_)
        return;
    levels_ = v;
    emit changed();
    update();
}

void WaveLayers::setColors(const QVariantList &v) {
    colors_ = v;
    emit changed();
    update();
}

void WaveLayers::setPhase(qreal v) {
    if (qFuzzyCompare(v + 1, phase_ + 1))
        return;
    phase_ = v;
    emit changed();
    update();
}

void WaveLayers::setFrequency(qreal v) {
    if (qFuzzyCompare(v, frequency_))
        return;
    frequency_ = v;
    emit changed();
    update();
}

void WaveLayers::setLineWidth(qreal v) {
    if (qFuzzyCompare(v, lineWidth_))
        return;
    lineWidth_ = v;
    emit changed();
    update();
}

void WaveLayers::setFillOpacity(qreal v) {
    if (qFuzzyCompare(v + 1, fillOpacity_ + 1))
        return;
    fillOpacity_ = v;
    emit changed();
    update();
}

} // namespace hxui
