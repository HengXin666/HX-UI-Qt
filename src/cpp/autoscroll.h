// HxAutoScroll: browser-style middle-button autoscroll for a Flickable, owned by HxSmoothScroll (no QML API;
// every view with HxSmoothScroll attached gets it). Middle press without a drag on a scrollable area enters the
// mode: an origin marker (circle with arrows for the axes that scroll, Theme colours) sits at the press point and
// the view scrolls continuously, faster the farther the pointer is from it (10 px dead zone, smooth curve,
// capped); any click, Escape, the wheel or losing the window exits. Middle press-and-drag scrolls while held and
// exits on release. One session per app: starting one ends any other, and a press while one runs only ends it. The cursor shows the scroll directions meanwhile and comes back after. Items that use the
// middle button themselves (a tab closing on middle-click) still get it first: the catcher sits under the content.
#pragma once

#include <QAbstractAnimation>
#include <QObject>
#include <QPointF>
#include <QPointer>
#include <QQuickItem>
#include <QWindow>
#include <functional>

namespace hxui {

class AutoScrollCatcher;

class HxAutoScroll : public QObject {
    Q_OBJECT
public:
    static constexpr qreal kDeadZone = 10;
    static constexpr qreal kMaxSpeed = 4000; // px/s
    // px/s for a pointer `d` px from the origin along one axis: 0 inside the dead zone, then a soft quadratic ramp
    static qreal speedFor(qreal d) {
        const qreal a = (d < 0 ? -d : d) - kDeadZone;
        if (a <= 0)
            return 0;
        const qreal s = qMin(kMaxSpeed, 6 * a + 0.04 * a * a);
        return d < 0 ? -s : s;
    }

    struct Hooks {
        std::function<bool(Qt::Orientation)> canScroll;      // the view scrolls along this axis
        std::function<void(Qt::Orientation, qreal)> scrollBy; // move the content now (clamped)
        std::function<bool()> enabled;
    };
    HxAutoScroll(QQuickItem *view, Hooks hooks, QObject *parent);
    ~HxAutoScroll() override;

    enum class Mode { Off, Pressed, Dragging, Sticky };
    Mode mode() const { return mode_; }
    bool active() const { return mode_ != Mode::Off; }

    bool press(QPointF pos); // a middle press on the catcher, in view coordinates; false: nothing to scroll
    void exit();
    static HxAutoScroll *current(); // the one session running in the app, if any

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    class Ticker : public QAbstractAnimation {
    public:
        explicit Ticker(HxAutoScroll *a) : QAbstractAnimation(a), owner_(a) {}
        int duration() const override { return -1; }

    protected:
        void updateCurrentTime(int ms) override { owner_->tick(ms); }

    private:
        HxAutoScroll *owner_;
    };
    void tick(int ms);
    void updateCursor();
    void endByClick(); // a click only ends the mode: swallow the rest of that click (dbl-click, release)
    void unhook();

    QPointer<QQuickItem> view_;
    QPointer<QWindow> window_;
    Hooks hooks_;
    AutoScrollCatcher *catcher_ = nullptr;
    QPointer<QQuickItem> marker_;
    bool hooked_ = false;
    Ticker ticker_{this};
    Mode mode_ = Mode::Off;
    QPointF origin_, pointer_;
    int lastMs_ = 0;
    bool swallowRelease_ = false;
    bool cursorSet_ = false;
    Qt::CursorShape cursorShape_ = Qt::ArrowCursor;
};

} // namespace hxui
