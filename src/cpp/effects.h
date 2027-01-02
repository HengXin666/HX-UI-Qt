// Painted helpers behind the interaction effects (they work on every scene graph backend, software included).
//   RippleWave: one ink disc at `center` of `rippleRadius`, clipped to the item's rounded rect (`cornerRadius`),
//     filled with `ink` at `alpha`. Ripple.qml spawns and animates these; use Ripple, not this, in components.
//   RevealImage: a still of a window (capture()) drawn outside a circle of `revealRadius` around `center`
//     (revealRadius < 0 draws the whole still). ThemeTransition.qml uses it; use ThemeTransition instead.
#pragma once

#include <QColor>
#include <QImage>
#include <QPointF>
#include <QQuickPaintedItem>
#include <QQuickWindow>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class RippleWave : public QQuickPaintedItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QPointF center MEMBER m_center WRITE setCenter NOTIFY changed)
    Q_PROPERTY(qreal rippleRadius MEMBER m_radius WRITE setRippleRadius NOTIFY changed)
    Q_PROPERTY(qreal cornerRadius MEMBER m_corner WRITE setCornerRadius NOTIFY changed)
    Q_PROPERTY(qreal alpha MEMBER m_alpha WRITE setAlpha NOTIFY changed)
    Q_PROPERTY(QColor ink MEMBER m_ink WRITE setInk NOTIFY changed)

public:
    explicit RippleWave(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;
    void setCenter(QPointF v);
    void setRippleRadius(qreal v);
    void setCornerRadius(qreal v);
    void setAlpha(qreal v);
    void setInk(const QColor &v);

signals:
    void changed();

private:
    QPointF m_center;
    qreal m_radius = 0, m_corner = 0, m_alpha = 0;
    QColor m_ink = Qt::black;
};

class RevealImage : public QQuickPaintedItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QPointF center MEMBER m_center WRITE setCenter NOTIFY changed)
    Q_PROPERTY(qreal revealRadius MEMBER m_radius WRITE setRevealRadius NOTIFY changed)
    Q_PROPERTY(bool hasImage READ hasImage NOTIFY changed)

public:
    explicit RevealImage(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;
    // grabs the window's current frame synchronously; false when it cannot (no window, not exposed)
    Q_INVOKABLE bool capture(QQuickWindow *window);
    Q_INVOKABLE void clear();
    bool hasImage() const { return !m_image.isNull(); }
    void setCenter(QPointF v);
    void setRevealRadius(qreal v);

signals:
    void changed();

private:
    QImage m_image;
    QPointF m_center;
    qreal m_radius = -1;
};

} // namespace hxui
