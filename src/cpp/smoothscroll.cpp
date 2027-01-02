// HxSmoothScroll: see smoothscroll.h. Eases wheel notches on the critically damped spring of spring.h.
#include "smoothscroll.h"
#include "spring.h"
#include "autoscroll.h"

#include <QGuiApplication>
#include <QQuickItem>
#include <QStyleHints>
#include <QWheelEvent>
#include <algorithm>

namespace hxui {

HxSmoothScroll::HxSmoothScroll(QObject *parent) : QObject(parent), view_(qobject_cast<QQuickItem *>(parent)) {
    connect(&ticker_, &QAbstractAnimation::stateChanged, this, &HxSmoothScroll::animatingChanged);
    if (!view_ || view_->metaObject()->indexOfProperty("contentY") < 0) {
        view_ = nullptr; // not a Flickable: nothing to do
        return;
    }
    view_->installEventFilter(this);
    clock_.start();
    connect(view_, SIGNAL(contentYChanged()), this, SLOT(yMoved()));
    connect(view_, SIGNAL(contentXChanged()), this, SLOT(xMoved()));
    connect(view_, SIGNAL(draggingChanged()), this, SLOT(stop()));
    connect(view_, SIGNAL(flickStarted()), this, SLOT(stop()));
    applyFlickTuning();
    HxAutoScroll::Hooks hooks;
    hooks.canScroll = [this](Qt::Orientation o) {
        const Axis &a = o == Qt::Vertical ? y_ : x_;
        return view_ && maxPos(a) > minPos(a) + 0.5;
    };
    hooks.scrollBy = [this](Qt::Orientation o, qreal d) {
        Axis &a = o == Qt::Vertical ? y_ : x_;
        stop();
        a.value = pos(a);
        write(a, std::clamp(a.value + d, minPos(a), maxPos(a)));
    };
    hooks.enabled = [this] { return enabled_ && (wheelOnly_ || view_->property("interactive").toBool()); };
    auto_ = new HxAutoScroll(view_, hooks, this);
}

bool HxSmoothScroll::autoScrolling() const { return auto_ && auto_->active(); }

void HxSmoothScroll::setEnabled(bool e) {
    if (e == enabled_)
        return;
    enabled_ = e;
    if (!e)
        stop();
    emit enabledChanged();
}

void HxSmoothScroll::setDuration(int ms) {
    if (ms == duration_)
        return;
    duration_ = ms;
    if (ms <= 0 && animating()) { // reduced motion: land where the wheel was heading
        for (Axis *a : {&y_, &x_})
            if (a->moving)
                write(*a, a->target);
        stop();
    }
    emit durationChanged();
}

void HxSmoothScroll::setLineHeight(qreal h) {
    if (h == lineHeight_)
        return;
    lineHeight_ = h;
    emit lineHeightChanged();
}

void HxSmoothScroll::setTuneFlick(bool t) {
    if (t == tuneFlick_)
        return;
    tuneFlick_ = t;
    applyFlickTuning();
    emit tuneFlickChanged();
}

void HxSmoothScroll::applyFlickTuning() {
    if (view_ && tuneFlick_) {
        view_->setProperty("flickDeceleration", kFlickDeceleration);
        view_->setProperty("maximumFlickVelocity", kMaxFlickVelocity);
    }
}

qreal HxSmoothScroll::notchPixels() const {
    return std::max(1, QGuiApplication::styleHints()->wheelScrollLines()) * lineHeight_;
}

qreal HxSmoothScroll::minPos(const Axis &a) const {
    return view_->property(a.origin).toReal() - view_->property(a.lead).toReal();
}

qreal HxSmoothScroll::maxPos(const Axis &a) const {
    const qreal end = view_->property(a.origin).toReal() + view_->property(a.size).toReal() +
                      view_->property(a.trail).toReal() - view_->property(a.view).toReal();
    return std::max(minPos(a), end);
}

qreal HxSmoothScroll::pos(const Axis &a) const { return view_->property(a.pos).toReal(); }

void HxSmoothScroll::write(Axis &a, qreal v) {
    a.value = v;
    const qreal clamped = std::clamp(v, minPos(a), maxPos(a));
    if (clamped == pos(a))
        return;
    writing_ = true;
    view_->setProperty(a.pos, clamped);
    writing_ = false;
}

bool HxSmoothScroll::eventFilter(QObject *watched, QEvent *event) {
    if (watched == view_ && event->type() == QEvent::Wheel)
        return handleWheel(static_cast<QWheelEvent *>(event));
    return QObject::eventFilter(watched, event);
}

bool HxSmoothScroll::handleWheel(QWheelEvent *e) {
    if (!enabled_ || !(wheelOnly_ || view_->property("interactive").toBool()))
        return false; // Qt's own handling (which ignores a non-interactive view)
    if (e->modifiers() & Qt::ControlModifier)
        return false; // zoom belongs to whoever handles it; leave the event as it is
    const QPoint ad = e->angleDelta();
    const QPoint pd = e->pixelDelta();
    // some compositors attach pixel deltas to a real wheel: whole notches with no scroll phase are still a wheel
    const bool wholeNotches = ad.x() % 120 == 0 && ad.y() % 120 == 0;
    const bool touchpad = !pd.isNull() && !(e->phase() == Qt::NoScrollPhase && wholeNotches);
    qreal dx = touchpad ? pd.x() : ad.x() / 120.0 * notchPixels();
    qreal dy = touchpad ? pd.y() : ad.y() / 120.0 * notchPixels();
    if (!touchpad && acceleration_ && !ad.isNull()) {
        const qreal notches = std::abs((ad.y() != 0 ? ad.y() : ad.x()) / 120.0);
        const int dir = (ad.y() != 0 ? ad.y() : ad.x()) > 0 ? 1 : -1;
        const qint64 now = clock_.elapsed();
        if (lastNotchMs_ < 0 || now - lastNotchMs_ > kStreakMs || dir != lastDir_)
            streak_ = 0;
        const qreal boost = boostFor(streak_);
        streak_ += notches;
        lastNotchMs_ = now;
        lastDir_ = dir;
        dx *= boost;
        dy *= boost;
    }
    if ((e->modifiers() & Qt::ShiftModifier) && dx == 0)
        std::swap(dx, dy);
    const bool canX = maxPos(x_) > minPos(x_) + 0.5;
    const bool canY = maxPos(y_) > minPos(y_) + 0.5;
    if (dy != 0 && dx == 0 && !canY && canX) // a sideways-only view (a breadcrumb bar) takes the wheel sideways
        std::swap(dx, dy);
    if (view_->property("flicking").toBool())
        QMetaObject::invokeMethod(view_.data(), "cancelFlick");
    bool used = false;
    if (dy != 0 && canY)
        used |= scrollBy(y_, -dy, !touchpad);
    if (dx != 0 && canX)
        used |= scrollBy(x_, -dx, !touchpad);
    if (used || (touchpad && dx == 0 && dy == 0))
        e->accept();
    else
        e->ignore(); // at the edge (or nothing to scroll): let an enclosing view have it
    return true;     // never Qt's own impulse scrolling
}

bool HxSmoothScroll::scrollBy(Axis &a, qreal delta, bool animate) {
    const qreal lo = minPos(a), hi = maxPos(a);
    if (!a.moving) {
        a.value = pos(a);
        a.velocity = 0;
    }
    const qreal base = a.moving ? a.target : a.value;
    const qreal target = std::clamp(base + delta, lo, hi);
    if (std::abs(target - base) < 0.5)
        return a.moving; // resting at this edge: not used; still easing into it: keep the wheel here
    if (!animate || duration_ <= 0) {
        a.moving = false;
        a.velocity = 0;
        write(a, target);
        if (!y_.moving && !x_.moving)
            ticker_.stop();
        return true;
    }
    const bool running = animating();
    a.target = target;
    a.fromOffset = a.value - target; // carry on from here, at the current speed, towards the new target
    a.fromVelocity = a.velocity;
    a.segStart = running ? ticker_.currentTime() : 0;
    a.moving = true;
    if (running) { // keep the other axis's segment on the same clock
        Axis &o = &a == &y_ ? x_ : y_;
        if (o.moving) {
            o.fromOffset = o.value - o.target;
            o.fromVelocity = o.velocity;
            o.segStart = a.segStart;
        }
    } else {
        ticker_.start();
    }
    return true;
}

void HxSmoothScroll::tick(int ms) {
    if (!view_ || duration_ <= 0) {
        stop();
        return;
    }
    const double omega = spring::omegaFor(duration_);
    for (Axis *a : {&y_, &x_}) {
        if (!a->moving)
            continue;
        a->target = std::clamp(a->target, minPos(*a), maxPos(*a)); // the content may have shrunk meanwhile
        const spring::State s = spring::advance({a->fromOffset, a->fromVelocity}, omega, (ms - a->segStart) / 1000.0);
        if (spring::atRest(s)) {
            a->moving = false;
            a->velocity = 0;
            write(*a, a->target);
        } else {
            a->velocity = s.velocity;
            write(*a, a->target + s.offset);
        }
    }
    if (!y_.moving && !x_.moving)
        ticker_.stop();
}

void HxSmoothScroll::stop() {
    y_.moving = x_.moving = false;
    y_.velocity = x_.velocity = 0;
    ticker_.stop();
}

void HxSmoothScroll::onExternalMove(Axis &a) {
    if (writing_ || !a.moving)
        return;
    a.moving = false; // the scroll bar, a drag or code moved the view: it wins
    a.velocity = 0;
    if (!y_.moving && !x_.moving)
        ticker_.stop();
}

} // namespace hxui
