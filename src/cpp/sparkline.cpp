#include "sparkline.h"

#include <QLinearGradient>
#include <QPainter>
#include <QPainterPath>
#include <algorithm>
#include <cmath>

namespace hxui {

Sparkline::Sparkline(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setAntialiasing(true);
    setImplicitHeight(64);
}

void Sparkline::setValues(const QList<qreal> &v) {
    if (v == values_)
        return;
    values_ = v;
    emit valuesChanged();
    update();
}
void Sparkline::setColor(const QColor &c) { set(color_, c); }
void Sparkline::setFillOpacity(qreal v) { set(fillOpacity_, v); }
void Sparkline::setFillBase(const QColor &c) { set(fillBase_, c); }
void Sparkline::setLineWidth(qreal v) { set(lineWidth_, v); }
void Sparkline::setMaxValue(qreal v) { set(maxValue_, v); }
void Sparkline::setMinValue(qreal v) { set(minValue_, v); }
void Sparkline::setExactScale(bool v) { set(exactScale_, v); }
void Sparkline::setCapacity(int v) { set(capacity_, v); }
void Sparkline::setSmoothCurve(bool v) { set(smooth_, v); }
void Sparkline::setShowLastPoint(bool v) { set(showLastPoint_, v); }

qreal Sparkline::dataMax() const {
    return values_.isEmpty() ? 0 : *std::max_element(values_.cbegin(), values_.cend());
}

QList<qreal> Sparkline::monotoneTangents(const QList<qreal> &xs, const QList<qreal> &ys) {
    const qsizetype n = xs.size();
    QList<qreal> m(n, 0);
    if (n < 2)
        return m;
    QList<qreal> d(n - 1);
    for (qsizetype i = 0; i < n - 1; ++i)
        d[i] = (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]);
    m[0] = d[0];
    m[n - 1] = d[n - 2];
    for (qsizetype i = 1; i < n - 1; ++i)
        m[i] = (d[i - 1] * d[i] <= 0) ? 0 : (d[i - 1] + d[i]) / 2;
    for (qsizetype i = 0; i < n - 1; ++i) {
        if (d[i] == 0) {
            m[i] = m[i + 1] = 0;
            continue;
        }
        const qreal a = m[i] / d[i], b = m[i + 1] / d[i];
        const qreal s = a * a + b * b;
        if (s > 9) {
            const qreal t = 3 / std::sqrt(s);
            m[i] = t * a * d[i];
            m[i + 1] = t * b * d[i];
        }
    }
    return m;
}

void Sparkline::paint(QPainter *p) {
    const qsizetype n = values_.size();
    if (n < 2 || width() <= 0 || height() <= 0)
        return;
    const qreal pad = lineWidth_ + 1;
    qreal top = exactScale_ ? maxValue_ : std::max(maxValue_, dataMax() * 1.12);
    if (top <= minValue_)
        top = minValue_ + 1;
    const qsizetype slotCount = std::max<qsizetype>(capacity_, n);
    const qreal dx = width() / qreal(slotCount - 1);
    const qreal x0 = width() - dx * qreal(n - 1);
    QList<qreal> xs(n), ys(n);
    for (qsizetype i = 0; i < n; ++i) {
        const qreal v = std::clamp(values_[i], minValue_, top);
        xs[i] = x0 + dx * qreal(i);
        ys[i] = height() - pad - (height() - 2 * pad) * (v - minValue_) / (top - minValue_);
    }
    QPainterPath line;
    line.moveTo(xs[0], ys[0]);
    if (smooth_) {
        const QList<qreal> m = monotoneTangents(xs, ys);
        for (qsizetype i = 0; i < n - 1; ++i) {
            const qreal h = (xs[i + 1] - xs[i]) / 3;
            line.cubicTo(xs[i] + h, ys[i] + m[i] * h, xs[i + 1] - h, ys[i + 1] - m[i + 1] * h, xs[i + 1], ys[i + 1]);
        }
    } else {
        for (qsizetype i = 1; i < n; ++i)
            line.lineTo(xs[i], ys[i]);
    }
    p->setRenderHint(QPainter::Antialiasing);
    if (fillOpacity_ > 0) {
        QPainterPath area = line;
        area.lineTo(xs[n - 1], height());
        area.lineTo(xs[0], height());
        area.closeSubpath();
        if (fillBase_.alpha() > 0)
            p->fillPath(area, fillBase_);
        QLinearGradient g(0, 0, 0, height());
        QColor c0 = color_, c1 = color_;
        c0.setAlphaF(float(fillOpacity_));
        c1.setAlphaF(float(fillOpacity_ * 0.15));
        g.setColorAt(0, c0);
        g.setColorAt(1, c1);
        p->fillPath(area, g);
    }
    p->setPen(QPen(color_, lineWidth_, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p->drawPath(line);
    if (showLastPoint_) {
        p->setPen(Qt::NoPen);
        p->setBrush(color_);
        p->drawEllipse(QPointF(xs[n - 1], ys[n - 1]), lineWidth_ + 1.5, lineWidth_ + 1.5);
    }
}

} // namespace hxui
