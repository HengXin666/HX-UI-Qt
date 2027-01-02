#include "particlefield.h"

#include <QPainter>
#include <QVariantMap>
#include <QtMath>
#include <algorithm>

namespace hxui {

namespace {

// small deterministic hash -> [0, 1)
qreal rnd(quint32 a, quint32 b) {
    quint32 h = a * 0x9E3779B1u ^ (b + 0x7F4A7C15u) * 0x85EBCA77u;
    h ^= h >> 15;
    h *= 0x2C1B3C6Du;
    h ^= h >> 12;
    h *= 0x297A2D39u;
    h ^= h >> 15;
    return (h & 0xFFFFFF) / qreal(0x1000000);
}

qreal easeInOut(qreal u) { return u < 0.5 ? 4 * u * u * u : 1 - std::pow(-2 * u + 2, 3) / 2; }

QColor mixColour(const QColor &a, const QColor &b, qreal t) {
    return QColor::fromRgbF(a.redF() + (b.redF() - a.redF()) * t, a.greenF() + (b.greenF() - a.greenF()) * t,
                            a.blueF() + (b.blueF() - a.blueF()) * t, a.alphaF() + (b.alphaF() - a.alphaF()) * t);
}

} // namespace

ParticleField::ParticleField(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setAntialiasing(true);
}

QVector<QPair<QPointF, QColor>> ParticleField::sample(const QVariantList &marks, int n, quint32 seed) {
    struct M { qreal x, y, w, h, weight; QColor c; };
    QVector<M> ms;
    ms.reserve(marks.size());
    qreal total = 0;
    for (const QVariant &v : marks) {
        const QVariantMap m = v.toMap();
        M k{m.value(QStringLiteral("x")).toReal(), m.value(QStringLiteral("y")).toReal(),
            std::max<qreal>(0, m.value(QStringLiteral("w")).toReal()), std::max<qreal>(0, m.value(QStringLiteral("h")).toReal()),
            0, m.value(QStringLiteral("color")).value<QColor>()};
        if (!std::isfinite(k.x) || !std::isfinite(k.y))
            continue;
        if (!k.c.isValid())
            k.c = QColor(Qt::gray);
        // area for a rect, a share of the length for a hairline (w or h 0), a ~4 px disc for a point
        k.weight = k.w * k.h + 0.35 * (k.w + k.h) + 14;
        total += k.weight;
        ms << k;
    }
    QVector<QPair<QPointF, QColor>> out;
    out.reserve(n);
    if (ms.isEmpty() || n <= 0)
        return out;
    QVector<qreal> cum(ms.size());
    qreal acc = 0;
    for (int i = 0; i < ms.size(); ++i)
        cum[i] = (acc += ms[i].weight) / total;
    for (int k = 0; k < n; ++k) {
        // stratified: particle k takes the k-th slice of the shape, so order along the marks is kept
        const qreal u = (k + rnd(seed, k)) / n;
        const int i = int(std::lower_bound(cum.begin(), cum.end(), u) - cum.begin());
        const M &m = ms[std::min<int>(i, int(ms.size()) - 1)];
        const qreal a = rnd(seed + 1, k), b = rnd(seed + 2, k);
        QPointF p;
        if (m.w * m.h > 1)
            p = QPointF(m.x + a * m.w, m.y + b * m.h);
        else { // a point: a small disc around it, or along a hairline
            const qreal r = 2.5 * std::sqrt(a), t = b * 2 * M_PI;
            p = QPointF(m.x + m.w * a + r * std::cos(t), m.y + m.h * a + r * std::sin(t));
        }
        out.append({p, m.c});
    }
    return out;
}

void ParticleField::morph(const QVariantList &from, const QVariantList &to) {
    const auto a = sample(from.isEmpty() ? to : from, count_, 17);
    const auto b = sample(to.isEmpty() ? from : to, count_, 29);
    particles_.clear();
    particles_.reserve(std::min(a.size(), b.size()));
    for (int i = 0; i < std::min(a.size(), b.size()); ++i) {
        Particle q;
        q.from = a[i].first;
        q.to = b[i].first;
        q.cf = a[i].second;
        q.ct = b[i].second;
        const qreal ang = rnd(41, i) * 2 * M_PI, reach = spread_ * (0.35 + 0.65 * rnd(43, i));
        q.swing = QPointF(std::cos(ang) * reach, std::sin(ang) * reach);
        q.delay = rnd(47, i) * stagger_;
        particles_ << q;
    }
    progress_ = 0;
    emit progressChanged();
    update();
}

QPointF ParticleField::at(const Particle &q, qreal *mix) const {
    const qreal span = std::max<qreal>(0.05, 1 - stagger_);
    const qreal u = std::clamp((progress_ - q.delay) / span, 0.0, 1.0);
    const qreal e = easeInOut(u), s = std::sin(u * M_PI);
    if (mix)
        *mix = e;
    return q.from + (q.to - q.from) * e + q.swing * s;
}

QPointF ParticleField::positionAt(int i) const {
    return i >= 0 && i < particles_.size() ? at(particles_[i], nullptr) : QPointF();
}

void ParticleField::paint(QPainter *p) {
    if (particles_.isEmpty())
        return;
    p->setRenderHint(QPainter::Antialiasing, true);
    p->setPen(Qt::NoPen);
    const qreal r = pointSize_ / 2;
    for (const Particle &q : std::as_const(particles_)) {
        qreal m = 0;
        const QPointF c = at(q, &m);
        p->setBrush(mixColour(q.cf, q.ct, m));
        p->drawEllipse(c, r, r);
    }
}

void ParticleField::setCount(int n) {
    n = std::clamp(n, 1, 4000);
    if (n == count_)
        return;
    count_ = n;
    emit countChanged();
}

void ParticleField::setProgress(qreal t) {
    t = std::clamp(t, 0.0, 1.0);
    if (qFuzzyCompare(t + 1, progress_ + 1))
        return;
    progress_ = t;
    emit progressChanged();
    update();
}

void ParticleField::setPointSize(qreal v) {
    if (qFuzzyCompare(v, pointSize_))
        return;
    pointSize_ = v;
    emit styleChanged();
    update();
}

void ParticleField::setSpread(qreal v) {
    if (qFuzzyCompare(v, spread_))
        return;
    spread_ = v;
    emit styleChanged();
}

void ParticleField::setStagger(qreal v) {
    v = std::clamp(v, 0.0, 0.9);
    if (qFuzzyCompare(v, stagger_))
        return;
    stagger_ = v;
    emit styleChanged();
}

} // namespace hxui
