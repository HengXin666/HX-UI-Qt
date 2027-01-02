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
    qreal m = 0;
    for (qreal v : values_)
        if (std::isfinite(v))
            m = std::max(m, v);
    return m;
}

QList<QPair<qsizetype, qsizetype>> Sparkline::finiteRuns(const QList<qreal> &values) {
    QList<QPair<qsizetype, qsizetype>> runs;
    qsizetype start = -1;
    for (qsizetype i = 0; i <= values.size(); ++i) {
        const bool ok = i < values.size() && std::isfinite(values[i]);
        if (ok && start < 0)
            start = i;
        else if (!ok && start >= 0) {
            runs.append({start, i});
            start = -1;
        }
    }
    return runs;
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
        const qreal v = std::isfinite(values_[i]) ? std::clamp(values_[i], minValue_, top) : minValue_;
        xs[i] = x0 + dx * qreal(i);
        ys[i] = height() - pad - (height() - 2 * pad) * (v - minValue_) / (top - minValue_);
    }
    p->setRenderHint(QPainter::Antialiasing);
    QLinearGradient g(0, 0, 0, height());
    QColor c0 = color_, c1 = color_;
    c0.setAlphaF(float(fillOpacity_));
    c1.setAlphaF(float(fillOpacity_ * 0.15));
    g.setColorAt(0, c0);
    g.setColorAt(1, c1);
    const QPen pen(color_, lineWidth_, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin);
    // a NaN is a gap: each run of real values is its own line and area; a lone value is a dot
    for (const auto &[a, b] : finiteRuns(values_)) {
        if (b - a == 1) {
            p->setPen(Qt::NoPen);
            p->setBrush(color_);
            p->drawEllipse(QPointF(xs[a], ys[a]), lineWidth_ * 0.75, lineWidth_ * 0.75);
            p->setBrush(Qt::NoBrush);
            continue;
        }
        QPainterPath line;
        line.moveTo(xs[a], ys[a]);
        if (step_) {
            for (qsizetype i = a + 1; i < b; ++i) {
                line.lineTo(xs[i], ys[i - 1]);
                line.lineTo(xs[i], ys[i]);
            }
        } else if (smooth_) {
            const QList<qreal> rx = xs.mid(a, b - a), ry = ys.mid(a, b - a);
            const QList<qreal> m = monotoneTangents(rx, ry);
            for (qsizetype i = 0; i + 1 < rx.size(); ++i) {
                const qreal h = (rx[i + 1] - rx[i]) / 3;
                line.cubicTo(rx[i] + h, ry[i] + m[i] * h, rx[i + 1] - h, ry[i + 1] - m[i + 1] * h, rx[i + 1], ry[i + 1]);
            }
        } else {
            for (qsizetype i = a + 1; i < b; ++i)
                line.lineTo(xs[i], ys[i]);
        }
        if (fillOpacity_ > 0) {
            QPainterPath area = line;
            // close on the baseline (minValue's y), not the item's bottom: the charts outset the Sparkline by pad so
            // its line can reach the plot edges, and a fill down to height() would stain the pad below the axis
            const qreal base = height() - pad;
            area.lineTo(xs[b - 1], base);
            area.lineTo(xs[a], base);
            area.closeSubpath();
            if (fillBase_.alpha() > 0)
                p->fillPath(area, fillBase_);
            p->fillPath(area, g);
        }
        p->setPen(pen);
        p->drawPath(line);
    }
    if (showLastPoint_ && std::isfinite(values_[n - 1])) {
        p->setPen(Qt::NoPen);
        p->setBrush(color_);
        p->drawEllipse(QPointF(xs[n - 1], ys[n - 1]), lineWidth_ + 1.5, lineWidth_ + 1.5);
    }
}

} // namespace hxui
