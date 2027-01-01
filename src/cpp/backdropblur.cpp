#include "backdropblur.h"

#include <QPainterPath>
#include <QTimer>

#ifdef HXUI_HAS_KWINDOWEFFECTS
#include <KWindowEffects>
#endif

HxBackdropBlur::HxBackdropBlur(QObject *parent) : QObject(parent) {}

HxBackdropBlur::~HxBackdropBlur() {
#ifdef HXUI_HAS_KWINDOWEFFECTS
    if (applied_)
        KWindowEffects::enableBlurBehind(applied_, false);
#endif
}

bool HxBackdropBlur::compiledIn() {
#ifdef HXUI_HAS_KWINDOWEFFECTS
    return true;
#else
    return false;
#endif
}

bool HxBackdropBlur::available() const {
#ifdef HXUI_HAS_KWINDOWEFFECTS
    return KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind);
#else
    return false;
#endif
}

void HxBackdropBlur::setWindow(QWindow *w) {
    if (window_ == w)
        return;
    window_ = w;
    emit changed();
    schedule();
}

void HxBackdropBlur::setActive(bool a) {
    if (active_ == a)
        return;
    active_ = a;
    emit changed();
    schedule();
}

void HxBackdropBlur::setRect(const QRectF &r) {
    if (rect_ == r)
        return;
    rect_ = r;
    emit changed();
    if (active_)
        schedule();
}

void HxBackdropBlur::setRadius(qreal r) {
    if (qFuzzyCompare(radius_ + 1, r + 1))
        return;
    radius_ = r;
    emit changed();
    if (active_)
        schedule();
}

void HxBackdropBlur::setRoundRight(bool r) {
    if (roundRight_ == r)
        return;
    roundRight_ = r;
    emit changed();
    if (active_)
        schedule();
}

QRegion HxBackdropBlur::region(const QRectF &rect, qreal radius, bool roundRight) {
    const QRect r = rect.toAlignedRect();
    if (r.isEmpty())
        return {};
    const qreal rad = qBound<qreal>(0, radius, qMin(r.width(), r.height()) / 2.0);
    if (rad <= 0)
        return QRegion(r);
    QPainterPath path;
    path.addRoundedRect(QRectF(r), rad, rad);
    QRegion out(path.toFillPolygon().toPolygon());
    if (!roundRight) // square right edge: union with the right half
        out = out.united(QRect(r.x() + r.width() / 2, r.y(), r.width() - r.width() / 2, r.height()));
    return out;
}

void HxBackdropBlur::schedule() {
    if (!compiledIn() || pending_)
        return;
    pending_ = true;
    QTimer::singleShot(0, this, [this] { pending_ = false; apply(); });
}

void HxBackdropBlur::apply() {
#ifdef HXUI_HAS_KWINDOWEFFECTS
    if (applied_ && applied_ != window_) {
        KWindowEffects::enableBlurBehind(applied_, false);
        applied_ = nullptr;
    }
    if (!window_)
        return;
    const QRegion reg = region(rect_, radius_, roundRight_);
    const bool on = active_ && !reg.isEmpty() && available();
    if (!on && !applied_)
        return;
    KWindowEffects::enableBlurBehind(window_, on, reg);
    applied_ = on ? window_ : nullptr;
#endif
}
