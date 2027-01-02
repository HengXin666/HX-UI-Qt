// HxBackdropBlur: asks the compositor to blur the desktop behind one rounded region of a translucent window
// (the sidebar of an AppWindow). With KF6::WindowSystem (HXUI_HAS_KWINDOWEFFECTS) it calls
// KWindowEffects::enableBlurBehind on KWin (X11 and Wayland); without it, or on a compositor without the blur
// effect, `available` is false and nothing happens, so the window keeps its opaque tinted look.
//   HxBackdropBlur { window: win; active: win.blurActive; rect: Qt.rect(x, y, w, h); radius: 16; roundRight: false }
// Changes are coalesced to one compositor call per event-loop turn (the region follows a collapse animation).
// `rect` is in window (device-independent, logical) coordinates: KWin takes blur regions in surface-local logical
// pixels on Wayland (KWindowEffects scales them itself on X11), so fractional scales (1.6, 1.7) need nothing here.
// `available` is re-read when the window is exposed and shortly after start: on Wayland the compositor's blur
// manager global is bound asynchronously, so the first answer (before the event loop ran) is false. The region is
// handed to KWindowEffects even before that; it installs it once the manager is active.
#pragma once

#include <QObject>
#include <QPointer>
#include <QRectF>
#include <QRegion>
#include <QWindow>
#include <QtQml/qqmlregistration.h>

class HxBackdropBlur : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(QWindow *window READ window WRITE setWindow NOTIFY changed)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY changed)
    Q_PROPERTY(QRectF rect READ rect WRITE setRect NOTIFY changed)
    Q_PROPERTY(qreal radius READ radius WRITE setRadius NOTIFY changed)
    Q_PROPERTY(bool roundRight READ roundRight WRITE setRoundRight NOTIFY changed)
    // true from a system move / resize the window started (AppWindow sets it) until the pointer is back in the
    // window: KWin drops the blur of a window it transforms (wobbly windows, translucency while moving), so the glass
    // turns opaque for the drag instead of showing the sharp desktop and popping back
    Q_PROPERTY(bool interacting READ interacting WRITE setInteracting NOTIFY interactingChanged)

public:
    explicit HxBackdropBlur(QObject *parent = nullptr);
    ~HxBackdropBlur() override;

    static bool compiledIn();         // built with KF6::WindowSystem
    bool available() const;           // compiled in and the compositor offers blur behind
    QWindow *window() const { return window_; }
    void setWindow(QWindow *w);
    bool active() const { return active_; }
    void setActive(bool a);
    QRectF rect() const { return rect_; }
    void setRect(const QRectF &r);
    qreal radius() const { return radius_; }
    void setRadius(qreal r);
    bool roundRight() const { return roundRight_; }
    void setRoundRight(bool r);
    bool interacting() const { return interacting_; }
    void setInteracting(bool on);

    // the region handed to the compositor: rect with its left corners (and right ones with roundRight) rounded
    static QRegion region(const QRectF &rect, qreal radius, bool roundRight);

signals:
    void changed();
    void availableChanged();
    void interactingChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void schedule();
    void apply();
    void recheck(); // re-reads available (cached_) and emits availableChanged when it flipped

    QPointer<QWindow> window_;
    QPointer<QWindow> applied_; // the window that currently has a blur region from us
    bool active_ = false;
    QRectF rect_;
    qreal radius_ = 0;
    bool roundRight_ = false;
    bool interacting_ = false;
    bool pending_ = false;
    bool cached_ = false; // last answer of available
    bool optimistic_ = false; // KDE start: assumed available until the blur manager answers
};
