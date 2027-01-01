// HxBackdropBlur: asks the compositor to blur the desktop behind one rounded region of a translucent window
// (the sidebar of an AppWindow). With KF6::WindowSystem (HXUI_HAS_KWINDOWEFFECTS) it calls
// KWindowEffects::enableBlurBehind on KWin (X11 and Wayland); without it, or on a compositor without the blur
// effect, `available` is false and nothing happens, so the window keeps its opaque tinted look.
//   HxBackdropBlur { window: win; active: win.blurActive; rect: Qt.rect(x, y, w, h); radius: 16; roundRight: false }
// Changes are coalesced to one compositor call per event-loop turn (the region follows a collapse animation).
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
    Q_PROPERTY(bool available READ available CONSTANT)
    Q_PROPERTY(QWindow *window READ window WRITE setWindow NOTIFY changed)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY changed)
    Q_PROPERTY(QRectF rect READ rect WRITE setRect NOTIFY changed)
    Q_PROPERTY(qreal radius READ radius WRITE setRadius NOTIFY changed)
    Q_PROPERTY(bool roundRight READ roundRight WRITE setRoundRight NOTIFY changed)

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

    // the region handed to the compositor: rect with its left corners (and right ones with roundRight) rounded
    static QRegion region(const QRectF &rect, qreal radius, bool roundRight);

signals:
    void changed();

private:
    void schedule();
    void apply();

    QPointer<QWindow> window_;
    QPointer<QWindow> applied_; // the window that currently has a blur region from us
    bool active_ = false;
    QRectF rect_;
    qreal radius_ = 0;
    bool roundRight_ = false;
    bool pending_ = false;
};
