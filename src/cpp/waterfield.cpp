#include "waterfield.h"

#include <QPainter>
#include <algorithm>
#include <cmath>

namespace hxui {

WaterField::WaterField(QQuickItem *parent) : QQuickPaintedItem(parent) {
    connect(&ticker_, &QAbstractAnimation::stateChanged, this, &WaterField::runningChanged);
}

void WaterField::setCellSize(qreal v) {
    v = std::max<qreal>(2, v);
    if (v == cell_)
        return;
    cell_ = v;
    resize();
    emit configChanged();
}
void WaterField::setDamping(qreal v) {
    damping_ = std::clamp<qreal>(v, 0.5, 0.999);
    emit configChanged();
}
void WaterField::setOutput(const QString &v) {
    if (v == output_)
        return;
    output_ = v;
    dirty_ = true;
    update();
    emit configChanged();
}
void WaterField::setHighlight(const QColor &c) { highlight_ = c; dirty_ = true; update(); emit configChanged(); }
void WaterField::setShadow(const QColor &c) { shadow_ = c; dirty_ = true; update(); emit configChanged(); }

void WaterField::geometryChange(const QRectF &n, const QRectF &o) {
    QQuickPaintedItem::geometryChange(n, o);
    if (n.size() != o.size())
        resize();
}

void WaterField::resize() {
    const int c = std::clamp(int(std::ceil(width() / cell_)) + 1, 2, 256);
    const int r = std::clamp(int(std::ceil(height() / cell_)) + 1, 2, 256);
    if (c == cols_ && r == rows_)
        return;
    cols_ = c;
    rows_ = r;
    cur_.fill(0.f, c * r);
    prev_.fill(0.f, c * r);
    energy_ = 0;
    dirty_ = true;
    update();
    emit configChanged();
}

void WaterField::drop(qreal x, qreal y, qreal strength, qreal radius) {
    if (frozen_ || cols_ < 3 || rows_ < 3 || strength <= 0)
        return;
    const double gx = x / cell_, gy = y / cell_, gr = std::max(1.0, radius / cell_);
    const int x0 = std::max(1, int(gx - gr)), x1 = std::min(cols_ - 2, int(gx + gr) + 1);
    const int y0 = std::max(1, int(gy - gr)), y1 = std::min(rows_ - 2, int(gy + gr) + 1);
    for (int j = y0; j <= y1; ++j)
        for (int i = x0; i <= x1; ++i) {
            const double d = std::hypot(i - gx, j - gy) / gr;
            if (d < 1) // a smooth dimple: cos^2 falloff
                cur_[j * cols_ + i] -= float(strength * 0.5 * (1 + std::cos(M_PI * d)));
        }
    energy_ = std::max<qreal>(energy_, strength);
    wakeUp();
}

void WaterField::wake(qreal x, qreal y, qreal strength) {
    const QPointF p(x, y);
    if (hasWake_) { // drops along the segment since the last point, so a fast pointer leaves an unbroken trail
        const qreal len = std::hypot(p.x() - lastWake_.x(), p.y() - lastWake_.y());
        if (len < cell_ * 0.75)
            return;
        const int n = std::min(12, int(len / cell_));
        for (int k = 1; k <= n; ++k) {
            const QPointF q = lastWake_ + (p - lastWake_) * (qreal(k) / n);
            drop(q.x(), q.y(), strength / std::sqrt(qreal(n)), cell_ * 1.6);
        }
    } else {
        drop(x, y, strength, cell_ * 1.6);
    }
    lastWake_ = p;
    hasWake_ = true;
}

void WaterField::clear() {
    std::fill(cur_.begin(), cur_.end(), 0.f);
    std::fill(prev_.begin(), prev_.end(), 0.f);
    hasWake_ = false;
    energy_ = 0;
    ticker_.stop();
    dirty_ = true;
    update();
    emit stepped();
}

void WaterField::wakeUp() {
    dirty_ = true;
    update();
    if (!running()) {
        acc_ = 0;
        lastMs_ = 0;
        ticker_.start();
    }
}

void WaterField::tick(int ms) {
    acc_ += (ms - lastMs_) / (1000.0 / 60.0);
    lastMs_ = ms;
    const int n = std::min(4, int(acc_)); // at most 4 steps a frame: a stalled frame never explodes the field
    acc_ -= int(acc_);
    if (n > 0)
        step(n);
}

void WaterField::step(int n) {
    for (int k = 0; k < n; ++k)
        simulate();
    if (energy_ < restEnergy_) { // calm: flatten the last ripples and stop the clock
        std::fill(cur_.begin(), cur_.end(), 0.f);
        std::fill(prev_.begin(), prev_.end(), 0.f);
        energy_ = 0;
        hasWake_ = false;
        ticker_.stop();
    }
    dirty_ = true;
    update();
    emit stepped();
}

void WaterField::simulate() {
    float e = 0;
    const float damp = float(damping_);
    for (int j = 1; j < rows_ - 1; ++j)
        for (int i = 1; i < cols_ - 1; ++i) {
            const int k = j * cols_ + i;
            float v = (cur_[k - 1] + cur_[k + 1] + cur_[k - cols_] + cur_[k + cols_]) * 0.5f - prev_[k];
            v *= damp;
            prev_[k] = v;
            e = std::max(e, std::abs(v));
        }
    std::swap(cur_, prev_); // ping-pong: the new field becomes current, the old one the previous
    energy_ = e;
    ++steps_;
}

qreal WaterField::heightAt(qreal x, qreal y) const {
    const int i = std::clamp(int(std::lround(x / cell_)), 0, std::max(0, cols_ - 1));
    const int j = std::clamp(int(std::lround(y / cell_)), 0, std::max(0, rows_ - 1));
    return cur_.isEmpty() ? 0 : cur_[j * cols_ + i];
}

void WaterField::render() {
    image_ = QImage(cols_, rows_, QImage::Format_ARGB32_Premultiplied);
    const bool height = output_ == QLatin1String("height");
    for (int j = 0; j < rows_; ++j) {
        QRgb *line = reinterpret_cast<QRgb *>(image_.scanLine(j));
        for (int i = 0; i < cols_; ++i) {
            const int l = std::max(0, i - 1), r = std::min(cols_ - 1, i + 1);
            const int u = std::max(0, j - 1), d = std::min(rows_ - 1, j + 1);
            const float nx = cur_[j * cols_ + r] - cur_[j * cols_ + l];
            const float ny = cur_[d * cols_ + i] - cur_[u * cols_ + i];
            if (height) {
                auto enc = [](float v) { return std::clamp(int(128 + v * 127), 0, 255); };
                line[i] = qRgba(enc(cur_[j * cols_ + i]), enc(nx), enc(ny), 255);
                continue;
            }
            // light from the top left: a slope facing it shines, one facing away darkens
            const float lit = std::clamp(-(nx + ny) * 0.9f, -1.f, 1.f);
            const QColor &c = lit > 0 ? highlight_ : shadow_;
            const int a = std::clamp(int(c.alpha() * std::abs(lit)), 0, 255);
            line[i] = qPremultiply(qRgba(c.red(), c.green(), c.blue(), a));
        }
    }
    dirty_ = false;
}

void WaterField::paint(QPainter *p) {
    if (cols_ < 2 || rows_ < 2)
        return;
    if (dirty_)
        render();
    if (energy_ <= 0 && output_ != QLatin1String("height"))
        return; // calm water draws nothing
    p->setRenderHint(QPainter::SmoothPixmapTransform);
    p->drawImage(QRectF(-cell_ / 2, -cell_ / 2, cols_ * cell_, rows_ * cell_), image_);
}

} // namespace hxui
