// HxSmoothScroll: smooth, native-feeling wheel scrolling for any Flickable / ListView / GridView / TableView.
// Attach it with one line; it takes over the view's wheel handling (Qt's own turns each notch into a flick impulse,
// which is jumpy and slow on Linux):
//   ListView { HxSmoothScroll.duration: Theme.durBase }       // Theme.durBase is 0 under reduced motion
// - a mouse wheel notch (angleDelta 120) moves wheelScrollLines × lineHeight px (3 × 40 = 120 px by default),
//   eased on a critically damped spring that settles in `duration` ms; notches arriving mid-move retarget it and
//   keep its speed, so fast spinning accumulates without stutter. Never past the bounds, no overshoot.
// - `acceleration` (default on): notches that follow each other within kStreakMs in one direction move farther,
//   each up to kMaxBoost × a notch, so a fast spin crosses a long list; a slow notch is always one notch.
// - a touchpad (pixelDelta, or a scroll phase) moves the content 1:1 at once; the system supplies the momentum.
// - Shift+wheel scrolls sideways; a view that only scrolls sideways takes the vertical wheel sideways too.
//   Ctrl+wheel is left alone (zoom), as is a view with interactive: false unless `wheelOnly` is set (a view
//   whose drag does something else, e.g. reorders tabs, but still scrolls by wheel).
// - at its edge a view lets the wheel through, so an enclosing Page scrolls on (no trapped wheel).
// - a drag, a flick, the scroll bar or code moving contentX / contentY stops the wheel animation.
// - the middle button autoscrolls like a browser (see autoscroll.h); `autoScrolling` is true meanwhile.
// It also tunes the flick for drag / touch (flickDeceleration, maximumFlickVelocity) unless `tuneFlick` is false.
#pragma once

#include <QAbstractAnimation>
#include <QElapsedTimer>
#include <QObject>
#include <QPointer>
#include <QtQml/qqmlregistration.h>
#include <algorithm>

class QQuickItem;
class QWheelEvent;

namespace hxui {

class HxAutoScroll;

class HxSmoothScroll : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("HxSmoothScroll is an attached property")
    QML_ATTACHED(HxSmoothScroll)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(int duration READ duration WRITE setDuration NOTIFY durationChanged)
    Q_PROPERTY(qreal lineHeight READ lineHeight WRITE setLineHeight NOTIFY lineHeightChanged)
    Q_PROPERTY(bool wheelOnly READ wheelOnly WRITE setWheelOnly NOTIFY wheelOnlyChanged)
    Q_PROPERTY(bool tuneFlick READ tuneFlick WRITE setTuneFlick NOTIFY tuneFlickChanged)
    Q_PROPERTY(bool acceleration READ acceleration WRITE setAcceleration NOTIFY accelerationChanged)
    Q_PROPERTY(bool animating READ animating NOTIFY animatingChanged)
    Q_PROPERTY(bool autoScrolling READ autoScrolling)
public:
    // natural drag / touch flick on a desktop: a firm fling travels far, and it comes to rest without drifting
    static constexpr qreal kFlickDeceleration = 4000;
    static constexpr qreal kMaxFlickVelocity = 7000;
    static constexpr qreal kDefaultLineHeight = 40;
    static constexpr int kDefaultDuration = 200;
    // wheel acceleration: a notch within kStreakMs of the last one (same direction) adds kBoostStep per notch of
    // the streak before it, capped at kMaxBoost
    static constexpr int kStreakMs = 90;
    static constexpr qreal kBoostStep = 0.5;
    static constexpr qreal kMaxBoost = 4;
    static qreal boostFor(qreal streakNotches) { return std::min(kMaxBoost, 1 + kBoostStep * streakNotches); }

    explicit HxSmoothScroll(QObject *parent = nullptr);
    static HxSmoothScroll *qmlAttachedProperties(QObject *object) { return new HxSmoothScroll(object); }

    bool enabled() const { return enabled_; }
    void setEnabled(bool e);
    int duration() const { return duration_; }
    void setDuration(int ms);
    qreal lineHeight() const { return lineHeight_; }
    void setLineHeight(qreal h);
    bool wheelOnly() const { return wheelOnly_; }
    void setWheelOnly(bool w) { if (w != wheelOnly_) { wheelOnly_ = w; emit wheelOnlyChanged(); } }
    bool tuneFlick() const { return tuneFlick_; }
    void setTuneFlick(bool t);
    bool acceleration() const { return acceleration_; }
    void setAcceleration(bool a) { if (a != acceleration_) { acceleration_ = a; streak_ = 0; emit accelerationChanged(); } }
    bool animating() const { return ticker_.state() == QAbstractAnimation::Running; }
    bool autoScrolling() const;

    // px one wheel notch moves: QStyleHints::wheelScrollLines() × lineHeight
    qreal notchPixels() const;

signals:
    void enabledChanged();
    void durationChanged();
    void lineHeightChanged();
    void wheelOnlyChanged();
    void tuneFlickChanged();
    void accelerationChanged();
    void animatingChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    class Ticker : public QAbstractAnimation {
    public:
        explicit Ticker(HxSmoothScroll *s) : QAbstractAnimation(s), owner_(s) {}
        int duration() const override { return -1; }

    protected:
        void updateCurrentTime(int ms) override { owner_->tick(ms); }

    private:
        HxSmoothScroll *owner_;
    };

    struct Axis {
        const char *pos;   // "contentY"
        const char *size;  // "contentHeight"
        const char *view;  // "height"
        const char *origin; // "originY"
        const char *lead;  // "topMargin"
        const char *trail; // "bottomMargin"
        qreal target = 0, value = 0, velocity = 0;
        qreal fromOffset = 0, fromVelocity = 0;
        int segStart = 0;
        bool moving = false;
    };

private slots:
    void stop();
    void yMoved() { onExternalMove(y_); }
    void xMoved() { onExternalMove(x_); }

private:
    bool handleWheel(QWheelEvent *e);
    bool scrollBy(Axis &a, qreal delta, bool animate); // false: already at that edge
    qreal minPos(const Axis &a) const;
    qreal maxPos(const Axis &a) const;
    qreal pos(const Axis &a) const;
    void write(Axis &a, qreal v);
    void tick(int ms);
    void applyFlickTuning();
    void onExternalMove(Axis &a);

    QPointer<QQuickItem> view_;
    Ticker ticker_{this};
    Axis y_{"contentY", "contentHeight", "height", "originY", "topMargin", "bottomMargin"};
    Axis x_{"contentX", "contentWidth", "width", "originX", "leftMargin", "rightMargin"};
    bool enabled_ = true;
    bool tuneFlick_ = true;
    bool wheelOnly_ = false;
    bool acceleration_ = true;
    QElapsedTimer clock_;
    qint64 lastNotchMs_ = -1;
    int lastDir_ = 0;
    qreal streak_ = 0; // notches in the current fast run, before this one
    bool writing_ = false;
    int duration_ = kDefaultDuration;
    qreal lineHeight_ = kDefaultLineHeight;
    HxAutoScroll *auto_ = nullptr;
};

} // namespace hxui
