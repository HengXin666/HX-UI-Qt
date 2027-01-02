#include "backdropblur.h"

#include <QEvent>
#include <QLoggingCategory>
#include <QPainterPath>
#include <QTimer>

#ifdef HXUI_HAS_KWINDOWEFFECTS
#include <KWindowEffects>
#endif

static bool queryAvailable();

// QT_LOGGING_RULES="hxui.blur.debug=true": what the compositor answered and which region went out
Q_LOGGING_CATEGORY(lcBlur, "hxui.blur", QtWarningMsg)

HxBackdropBlur::HxBackdropBlur(QObject *parent) : QObject(parent) {
    if (!compiledIn())
        return;
    cached_ = queryAvailable();
    qCDebug(lcBlur) << "blur behind available at start:" << cached_;
    // the Wayland blur manager global arrives after a roundtrip: ask again once the event loop runs
    for (int ms : {0, 300, 1500})
        QTimer::singleShot(ms, this, &HxBackdropBlur::recheck);
}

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

static bool queryAvailable() {
#ifdef HXUI_HAS_KWINDOWEFFECTS
    if (qEnvironmentVariableIsSet("HXUI_FORCE_BLUR")) // a compositor that blurs translucent windows anyway
        return true;
    return KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind);
#else
    return false;
#endif
}

bool HxBackdropBlur::available() const { return cached_; }

void HxBackdropBlur::recheck() {
    const bool now = queryAvailable();
    if (now == cached_)
        return;
    cached_ = now;
    qCDebug(lcBlur) << "blur behind available:" << now;
    emit availableChanged();
    schedule();
}

bool HxBackdropBlur::eventFilter(QObject *watched, QEvent *event) {
    if (watched == window_ && (event->type() == QEvent::Expose || event->type() == QEvent::Show)) {
        recheck();
        if (active_)
            schedule(); // a new wl_surface (hide/show) needs the region again
    }
    return QObject::eventFilter(watched, event);
}

void HxBackdropBlur::setWindow(QWindow *w) {
    if (window_ == w)
        return;
    if (window_)
        window_->removeEventFilter(this);
    window_ = w;
    if (window_ && compiledIn())
        window_->installEventFilter(this);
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
    // square right edge (a sidebar column): the left corners keep the full radius however narrow the column gets
    // while it collapses, so the region follows the window's own rounded corner instead of a smaller arc
    const qreal rad = qBound<qreal>(0, radius, qMin(roundRight ? r.width() / 2.0 : qreal(1e9), r.height() / 2.0));
    if (rad <= 0)
        return QRegion(r);
    QPainterPath path;
    path.addRoundedRect(QRectF(r.x(), r.y(), roundRight ? r.width() : r.width() + 2 * rad + 2, r.height()), rad, rad);
    return QRegion(path.toFillPolygon().toPolygon()).intersected(r);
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
    // not gated on available(): before the Wayland blur manager is bound KWindowEffects keeps the region and
    // installs it when the manager turns active; on a compositor without blur the call is a no-op
    const bool on = active_ && !reg.isEmpty();
    if (!on && !applied_)
        return;
    qCDebug(lcBlur) << "enableBlurBehind" << on << reg.boundingRect() << reg.rectCount() << "rects, available" << cached_;
    KWindowEffects::enableBlurBehind(window_, on, reg);
    applied_ = on ? window_ : nullptr;
#endif
}
