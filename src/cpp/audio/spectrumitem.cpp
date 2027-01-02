#include "spectrumitem.h"

#include <QImage>
#include <QPainter>
#include <QPolygonF>
#include <QQuickWindow>
#include <QSGGeometryNode>
#include <QSGImageNode>
#include <QSGRendererInterface>
#include <QSGTexture>
#include <QSGVertexColorMaterial>

#include <cmath>

namespace hxui {

namespace {
constexpr double kPi = 3.14159265358979;

QColor mix(const QColor &a, const QColor &b, double t) {
    return QColor::fromRgbF(float(a.redF() + (b.redF() - a.redF()) * t), float(a.greenF() + (b.greenF() - a.greenF()) * t),
                            float(a.blueF() + (b.blueF() - a.blueF()) * t), float(a.alphaF() + (b.alphaF() - a.alphaF()) * t));
}

// A capsule (or rectangle) from p0 to p1 of width w, as triangles.
void capsule(QList<SpectrumItem::Vertex> &out, QPointF p0, QPointF p1, double w, const QColor &c, bool round) {
    const double dx = p1.x() - p0.x(), dy = p1.y() - p0.y();
    const double len = std::hypot(dx, dy);
    const double ux = len > 1e-6 ? dx / len : 0, uy = len > 1e-6 ? dy / len : -1;
    const double nx = -uy * w / 2, ny = ux * w / 2;
    auto v = [&](double x, double y) { out.append({float(x), float(y), c}); };
    if (round && len > 1e-6) { // pull the ends in by the cap radius, the caps add it back
        const double r = std::min(w / 2, len / 2);
        p0 += QPointF(ux * r, uy * r);
        p1 -= QPointF(ux * r, uy * r);
    }
    v(p0.x() + nx, p0.y() + ny); v(p1.x() + nx, p1.y() + ny); v(p1.x() - nx, p1.y() - ny);
    v(p0.x() + nx, p0.y() + ny); v(p1.x() - nx, p1.y() - ny); v(p0.x() - nx, p0.y() - ny);
    if (!round)
        return;
    const double r = w / 2, base = std::atan2(ny, nx);
    const int seg = w >= 6 ? 6 : 4;
    for (int end = 0; end < 2; ++end) {
        const QPointF c0 = end ? p1 : p0;
        const double start = end ? base + kPi : base; // the half facing away from the bar
        for (int s = 0; s < seg; ++s) {
            const double a0 = start + kPi * s / seg, a1 = start + kPi * (s + 1) / seg;
            v(c0.x(), c0.y());
            v(c0.x() + r * std::cos(a0), c0.y() + r * std::sin(a0));
            v(c0.x() + r * std::cos(a1), c0.y() + r * std::sin(a1));
        }
    }
}

// A polyline of width w as triangles (per-segment quads plus round joins).
void polyline(QList<SpectrumItem::Vertex> &out, const QList<QPointF> &pts, double w, const QColor &c0, const QColor &c1) {
    for (qsizetype i = 0; i + 1 < pts.size(); ++i)
        capsule(out, pts[i], pts[i + 1], w, mix(c0, c1, double(i) / std::max<qsizetype>(1, pts.size() - 2)), true);
}
} // namespace

SpectrumItem::SpectrumItem(QQuickItem *parent) : QQuickItem(parent) { setFlag(ItemHasContents, true); }

void SpectrumItem::setValues(const QList<float> &v) {
    if (v == values_)
        return;
    values_ = v;
    emit valuesChanged();
    update();
}

void SpectrumItem::setPeaks(const QList<float> &v) {
    if (v == peaks_)
        return;
    peaks_ = v;
    emit valuesChanged();
    update();
}

void SpectrumItem::geometryChange(const QRectF &n, const QRectF &o) {
    QQuickItem::geometryChange(n, o);
    update();
}

QList<SpectrumItem::Vertex> SpectrumItem::triangles() const {
    QList<Vertex> out;
    const double w = width(), h = height();
    const qsizetype n = values_.size();
    if (n == 0 || w <= 0 || h <= 0)
        return out;
    auto val = [&](qsizetype i) { return double(qBound(0.f, values_[i], 1.f)); };
    auto sval = [&](qsizetype i) { return double(qBound(-1.f, values_[i], 1.f)); };
    const bool showPeaks = peaks_.size() == n;
    const double cx = w / 2, cy = h / 2;
    const double inner = innerRadius_ > 0 ? innerRadius_ : std::min(w, h) * 0.28;

    switch (mode_) {
    case Bars:
    case Mirror:
    case Center: {
        const qsizetype nSlots = mode_ == Center ? n * 2 : n;
        const double slotW = w / nSlots, bw = std::max(1.0, slotW * (1 - gap_));
        for (qsizetype s = 0; s < nSlots; ++s) {
            const qsizetype i = mode_ == Center ? (s < n ? n - 1 - s : s - n) : s;
            const double x = slotW * s + slotW / 2;
            const QColor c = mix(color_, color2_, double(i) / std::max<qsizetype>(1, n - 1));
            const double len = std::max(minLength_, val(i) * (mode_ == Mirror ? h : h));
            if (mode_ == Mirror)
                capsule(out, {x, cy + len / 2}, {x, cy - len / 2}, bw, c, rounded_);
            else
                capsule(out, {x, h}, {x, h - len}, bw, c, rounded_);
            if (showPeaks && mode_ != Mirror) {
                const double py = h - std::max(minLength_, double(qBound(0.f, peaks_[i], 1.f)) * h) - bw * 0.6;
                capsule(out, {x, py}, {x, py - std::max(2.0, bw * 0.35)}, bw, peakColor_, false);
            }
        }
        break;
    }
    case Radial: {
        const qsizetype nSlots = symmetric_ ? n * 2 : n;
        const double maxLen = barLength_ > 0 ? barLength_ : std::min(w, h) / 2 - inner;
        const double circ = 2 * kPi * inner, bw = std::max(1.0, circ / nSlots * (1 - gap_));
        for (qsizetype s = 0; s < nSlots; ++s) {
            // symmetric: the bass at the top, the treble meeting at the bottom on both sides
            const qsizetype i = symmetric_ ? (s < n ? s : nSlots - 1 - s) : s;
            const double a = -kPi / 2 + 2 * kPi * (s + 0.5) / nSlots;
            const double ca = std::cos(a), sa = std::sin(a);
            const double len = std::max(minLength_, val(i) * maxLen);
            const QColor c = mix(color_, color2_, double(i) / std::max<qsizetype>(1, n - 1));
            const double r0 = inner + bw / 2;
            capsule(out, {cx + ca * r0, cy + sa * r0}, {cx + ca * (r0 + len), cy + sa * (r0 + len)}, bw, c, rounded_);
            if (showPeaks) {
                const double pr = r0 + std::max(minLength_, double(qBound(0.f, peaks_[i], 1.f)) * maxLen) + bw * 0.8;
                capsule(out, {cx + ca * pr, cy + sa * pr}, {cx + ca * (pr + 0.01), cy + sa * (pr + 0.01)}, bw, peakColor_, true);
            }
        }
        break;
    }
    case Wave: {
        QList<QPointF> pts;
        for (qsizetype i = 0; i < n; ++i)
            pts.append({w * i / std::max<qsizetype>(1, n - 1), cy - sval(i) * (h / 2 - lineWidth_)});
        polyline(out, pts, lineWidth_, color_, color2_);
        break;
    }
    case RadialWave: {
        const double amp = barLength_ > 0 ? barLength_ : inner * 0.25;
        QList<QPointF> pts;
        const qsizetype nSlots = symmetric_ ? n * 2 : n;
        for (qsizetype s = 0; s <= nSlots; ++s) {
            const qsizetype k = s % nSlots;
            const qsizetype i = symmetric_ ? (k < n ? k : nSlots - 1 - k) : k;
            const double a = -kPi / 2 + 2 * kPi * s / nSlots;
            const double r = inner + sval(i) * amp;
            pts.append({cx + std::cos(a) * r, cy + std::sin(a) * r});
        }
        polyline(out, pts, lineWidth_, color_, color2_);
        break;
    }
    }
    return out;
}

QSGNode *SpectrumItem::updatePaintNode(QSGNode *old, UpdatePaintNodeData *) {
    const QList<Vertex> tris = triangles();
    QQuickWindow *win = window();
    const bool software = win && win->rendererInterface()->graphicsApi() == QSGRendererInterface::Software;
    if (software) { // no custom geometry there: paint the same triangles into an image
        auto *node = static_cast<QSGImageNode *>(old);
        if (!node)
            node = win->createImageNode();
        const qreal dpr = win->effectiveDevicePixelRatio();
        QImage img(QSize(std::max(1, int(std::ceil(width() * dpr))), std::max(1, int(std::ceil(height() * dpr)))),
                   QImage::Format_ARGB32_Premultiplied);
        img.fill(Qt::transparent);
        QPainter p(&img);
        p.scale(dpr, dpr);
        p.setPen(Qt::NoPen);
        p.setRenderHint(QPainter::Antialiasing, false);
        for (qsizetype i = 0; i + 2 < tris.size(); i += 3) {
            p.setBrush(tris[i].c);
            const QPointF poly[3] = {{tris[i].x, tris[i].y}, {tris[i + 1].x, tris[i + 1].y}, {tris[i + 2].x, tris[i + 2].y}};
            p.drawPolygon(poly, 3);
        }
        p.end();
        node->setTexture(win->createTextureFromImage(img));
        node->setOwnsTexture(true);
        node->setRect(QRectF(0, 0, width(), height()));
        return node;
    }
    auto *node = static_cast<QSGGeometryNode *>(old);
    if (!node) {
        node = new QSGGeometryNode;
        auto *g = new QSGGeometry(QSGGeometry::defaultAttributes_ColoredPoint2D(), 0);
        g->setDrawingMode(QSGGeometry::DrawTriangles);
        node->setGeometry(g);
        node->setFlag(QSGNode::OwnsGeometry);
        node->setMaterial(new QSGVertexColorMaterial);
        node->setFlag(QSGNode::OwnsMaterial);
    }
    QSGGeometry *g = node->geometry();
    g->allocate(int(tris.size()));
    auto *v = g->vertexDataAsColoredPoint2D();
    for (qsizetype i = 0; i < tris.size(); ++i) {
        const QColor &c = tris[i].c;
        const float a = float(c.alphaF()); // premultiplied
        v[i].set(tris[i].x, tris[i].y, uchar(c.red() * a), uchar(c.green() * a), uchar(c.blue() * a), uchar(c.alpha()));
    }
    node->markDirty(QSGNode::DirtyGeometry);
    return node;
}

} // namespace hxui
