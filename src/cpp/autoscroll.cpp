// HxAutoScroll: see autoscroll.h.
#include "autoscroll.h"

#include <QCursor>
#include <QGuiApplication>
#include <QKeyEvent>
#include <QPainter>
#include <QQmlEngine>
#include <QQuickPaintedItem>
#include <QQuickWindow>
#include <algorithm>
#include <cmath>

namespace hxui {

namespace {
QPointer<HxAutoScroll> g_current; // the running session (one per app)
}

// sits under the view's content and takes the middle button nobody above it wanted
class AutoScrollCatcher : public QQuickItem {
public:
    AutoScrollCatcher(QQuickItem *view, HxAutoScroll *owner) : QQuickItem(view), owner_(owner) {
        setZ(-1);
        setAcceptedMouseButtons(Qt::MiddleButton);
        auto fit = [this, view] { setSize(view->size()); };
        connect(view, &QQuickItem::widthChanged, this, fit);
        connect(view, &QQuickItem::heightChanged, this, fit);
        fit();
    }

protected:
    void mousePressEvent(QMouseEvent *e) override {
        if (e->button() == Qt::MiddleButton && owner_->press(mapToItem(parentItem(), e->position())))
            e->accept();
        else
            e->ignore();
    }
    void mouseReleaseEvent(QMouseEvent *e) override { e->accept(); }
    void mouseMoveEvent(QMouseEvent *e) override { e->accept(); }

private:
    HxAutoScroll *owner_;
};

// the origin marker: a small circle with an arrow for each way the view scrolls
class AutoScrollMarker : public QQuickPaintedItem {
public:
    AutoScrollMarker(QQuickItem *view, bool v, bool h) : QQuickPaintedItem(view), v_(v), h_(h) {
        setObjectName(QStringLiteral("hxAutoScrollMarker"));
        setSize({28, 28});
        setZ(1e6);
        setAntialiasing(true);
    }
    void paint(QPainter *p) override {
        QColor fill(Qt::white), edge(Qt::gray), ink(Qt::black);
        if (QQmlEngine *eng = qmlEngine(parentItem()))
            if (QObject *theme = eng->singletonInstance<QObject *>("HxUi", "Theme")) {
                fill = theme->property("elevated").value<QColor>();
                edge = theme->property("borderStrong").value<QColor>();
                ink = theme->property("textSecondary").value<QColor>();
            }
        p->setRenderHint(QPainter::Antialiasing);
        p->setPen(QPen(edge, 1));
        p->setBrush(fill);
        p->drawEllipse(QRectF(0.5, 0.5, width() - 1, height() - 1));
        p->setPen(Qt::NoPen);
        p->setBrush(ink);
        const QPointF c(width() / 2, height() / 2);
        p->drawEllipse(c, 2, 2);
        auto arrow = [&](qreal dx, qreal dy) { // a small triangle 8 px from the centre, pointing (dx, dy)
            const QPointF tip = c + QPointF(dx, dy) * 11, base = c + QPointF(dx, dy) * 7;
            const QPointF side(-dy * 3.5, dx * 3.5);
            p->drawPolygon(QPolygonF{tip, base + side, base - side});
        };
        if (v_) { arrow(0, -1); arrow(0, 1); }
        if (h_) { arrow(-1, 0); arrow(1, 0); }
    }

private:
    bool v_, h_;
};

HxAutoScroll::HxAutoScroll(QQuickItem *view, Hooks hooks, QObject *parent)
    : QObject(parent), view_(view), hooks_(std::move(hooks)) {
    catcher_ = new AutoScrollCatcher(view, this);
    connect(view, &QQuickItem::visibleChanged, this, [this] {
        if (view_ && !view_->isVisible())
            exit();
    });
    connect(view, &QQuickItem::windowChanged, this, [this] { exit(); });
}

HxAutoScroll::~HxAutoScroll() {
    exit();
    unhook();
}

HxAutoScroll *HxAutoScroll::current() { return g_current; }

bool HxAutoScroll::press(QPointF pos) {
    // A press that reaches the catcher while a session runs (this one or another view's) only ends it. Without
    // this, a press the window filter did not see (the release got lost, a nested view, another window) started a
    // second session over the first and its marker was never deleted.
    if (g_current) {
        g_current->endByClick();
        return true;
    }
    if (!view_ || !view_->window() || (hooks_.enabled && !hooks_.enabled()))
        return false;
    const bool v = hooks_.canScroll(Qt::Vertical), h = hooks_.canScroll(Qt::Horizontal);
    if (!v && !h)
        return false; // let an enclosing view have it
    origin_ = pointer_ = pos;
    mode_ = Mode::Pressed;
    g_current = this;
    swallowRelease_ = false;
    window_ = view_->window();
    if (!hooked_) { // app-wide: sees presses for every window (popups, child windows) before Qt Quick does
        qApp->installEventFilter(this);
        hooked_ = true;
    }
    delete marker_;
    marker_ = new AutoScrollMarker(view_, v, h);
    marker_->setPosition(pos - QPointF(marker_->width() / 2, marker_->height() / 2));
    lastMs_ = 0;
    ticker_.start();
    updateCursor();
    return true;
}

void HxAutoScroll::endByClick() {
    swallowRelease_ = hooked_; // keep the filter until this click's release went by
    exit();
}

void HxAutoScroll::unhook() {
    if (hooked_ && qApp)
        qApp->removeEventFilter(this);
    hooked_ = false;
}

void HxAutoScroll::exit() {
    if (g_current == this)
        g_current = nullptr;
    if (mode_ == Mode::Off)
        return;
    mode_ = Mode::Off;
    ticker_.stop();
    if (!swallowRelease_)
        unhook();
    delete marker_;
    marker_ = nullptr;
    if (cursorSet_) {
        QGuiApplication::restoreOverrideCursor();
        cursorSet_ = false;
    }
}

void HxAutoScroll::updateCursor() {
    const QPointF d = pointer_ - origin_;
    const bool v = hooks_.canScroll(Qt::Vertical), h = hooks_.canScroll(Qt::Horizontal);
    Qt::CursorShape shape = v && h ? Qt::SizeAllCursor : v ? Qt::SizeVerCursor : Qt::SizeHorCursor;
    if (speedFor(d.x()) == 0 && speedFor(d.y()) == 0)
        ; // resting at the origin: the all-directions shape for the axes it can take
    else if (v && std::abs(d.y()) >= std::abs(d.x()))
        shape = Qt::SizeVerCursor;
    else if (h && std::abs(d.x()) > std::abs(d.y()))
        shape = Qt::SizeHorCursor;
    if (cursorSet_ && shape == cursorShape_)
        return;
    cursorShape_ = shape;
    if (cursorSet_)
        QGuiApplication::changeOverrideCursor(QCursor(shape));
    else
        QGuiApplication::setOverrideCursor(QCursor(shape));
    cursorSet_ = true;
}

bool HxAutoScroll::eventFilter(QObject *watched, QEvent *event) {
    if (!watched->isWindowType()) // each input event once, at its window, before Qt Quick delivers it
        return false;
    const QEvent::Type t = event->type();
    if (mode_ == Mode::Off) { // ended by a click: eat the rest of it, then let go
        if (!swallowRelease_)
            return false;
        if (t == QEvent::MouseButtonDblClick || t == QEvent::MouseButtonPress)
            return true;
        if (t == QEvent::MouseButtonRelease) {
            swallowRelease_ = false;
            unhook(); // safe inside the filter: Qt skips a filter removed during dispatch
            return true;
        }
        return false;
    }
    if (!view_) {
        exit();
        return false;
    }
    switch (t) {
    case QEvent::MouseMove: {
        if (watched != window_)
            return false;
        pointer_ = view_->mapFromScene(static_cast<QMouseEvent *>(event)->scenePosition());
        const QPointF d = pointer_ - origin_;
        if (mode_ == Mode::Pressed && std::hypot(d.x(), d.y()) > kDeadZone)
            mode_ = Mode::Dragging;
        updateCursor();
        return mode_ == Mode::Sticky; // nothing under the pointer hovers meanwhile
    }
    case QEvent::MouseButtonRelease: {
        if (static_cast<QMouseEvent *>(event)->button() != Qt::MiddleButton)
            return false;
        if (mode_ == Mode::Pressed)
            mode_ = Mode::Sticky; // a click, not a drag: keep scrolling until the next click
        else if (mode_ == Mode::Dragging)
            exit();
        return false;
    }
    case QEvent::MouseButtonPress:
    case QEvent::MouseButtonDblClick:
        // any press while the mode runs only ends it (Sticky; or Pressed/Dragging whose release got lost), in
        // any window; the press that started the session reaches the catcher before the filter is installed
        endByClick();
        return true;
    case QEvent::Wheel:
        exit();
        return true;
    case QEvent::KeyPress:
        if (static_cast<QKeyEvent *>(event)->key() == Qt::Key_Escape) {
            exit();
            return true;
        }
        return false;
    case QEvent::FocusOut:
    case QEvent::WindowDeactivate:
    case QEvent::Hide:
        if (watched == window_)
            exit();
        return false;
    default:
        return false;
    }
}

void HxAutoScroll::tick(int ms) {
    if (!view_ || !view_->isVisible()) {
        exit();
        return;
    }
    const qreal dt = (ms - lastMs_) / 1000.0;
    lastMs_ = ms;
    if (dt <= 0)
        return;
    const QPointF d = pointer_ - origin_;
    if (hooks_.canScroll(Qt::Vertical))
        if (const qreal s = speedFor(d.y()))
            hooks_.scrollBy(Qt::Vertical, s * dt);
    if (hooks_.canScroll(Qt::Horizontal))
        if (const qreal s = speedFor(d.x()))
            hooks_.scrollBy(Qt::Horizontal, s * dt);
}

} // namespace hxui
