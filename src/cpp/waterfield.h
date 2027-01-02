// HxWaterField: a small water surface simulated on the CPU (two height buffers, ping-pong, the classic
// 2D wave step: next = (n + s + e + w) / 2 - prev, then damped). drop() / wake() add impulses; the field ticks on
// Qt's animation timer (vsync) at a fixed 60 steps per second only while it moves, and stops once the surface is
// calm again (energy under `restEnergy`), so nothing runs while idle. It paints either shading (`output` "shade":
// a specular sheen where the surface faces the light, a shadow where it faces away; works on the software
// renderer) or a height map (`output` "height": r = height, g / b = normal; a texture a glass shader refracts by).
// Use WaterSurface.qml in components (it takes the colours and reduced motion from Theme); this is its engine.
//   HxWaterField { anchors.fill: parent; cellSize: 6; highlight: "#50ffffff" }
//   drop(x, y, strength, radius) in item px; wake(x, y) for a pointer trail; clear()
#pragma once

#include <QAbstractAnimation>
#include <QColor>
#include <QImage>
#include <QQuickPaintedItem>
#include <QVector>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class WaterField : public QQuickPaintedItem {
    Q_OBJECT
    QML_NAMED_ELEMENT(HxWaterField)
    Q_PROPERTY(qreal cellSize READ cellSize WRITE setCellSize NOTIFY configChanged)
    Q_PROPERTY(qreal damping READ damping WRITE setDamping NOTIFY configChanged)   // per step, 0.9 .. 0.999
    Q_PROPERTY(qreal restEnergy MEMBER restEnergy_ NOTIFY configChanged)
    Q_PROPERTY(QString output READ output WRITE setOutput NOTIFY configChanged)   // shade | height
    Q_PROPERTY(QColor highlight MEMBER highlight_ WRITE setHighlight NOTIFY configChanged)
    Q_PROPERTY(QColor shadow MEMBER shadow_ WRITE setShadow NOTIFY configChanged)
    Q_PROPERTY(bool frozen MEMBER frozen_ NOTIFY configChanged) // reduced motion: impulses are ignored
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(qreal energy READ energy NOTIFY stepped)
    Q_PROPERTY(int steps READ steps NOTIFY stepped)
    Q_PROPERTY(int columns READ columns NOTIFY configChanged)
    Q_PROPERTY(int rows READ rows NOTIFY configChanged)

public:
    explicit WaterField(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;

    Q_INVOKABLE void drop(qreal x, qreal y, qreal strength = 1.0, qreal radius = 10.0);
    Q_INVOKABLE void wake(qreal x, qreal y, qreal strength = 0.35);
    Q_INVOKABLE void clear();
    // end the pointer trail (the pointer left): the next wake() starts a new one
    Q_INVOKABLE void lift() { hasWake_ = false; }
    // advance n fixed steps now (tests, frame sequences); the timer does this on its own while running
    Q_INVOKABLE void step(int n = 1);
    Q_INVOKABLE qreal heightAt(qreal x, qreal y) const;

    qreal cellSize() const { return cell_; }
    void setCellSize(qreal v);
    qreal damping() const { return damping_; }
    void setDamping(qreal v);
    QString output() const { return output_; }
    void setOutput(const QString &v);
    void setHighlight(const QColor &c);
    void setShadow(const QColor &c);
    bool running() const { return ticker_.state() == QAbstractAnimation::Running; }
    qreal energy() const { return energy_; }
    int steps() const { return steps_; }
    int columns() const { return cols_; }
    int rows() const { return rows_; }

signals:
    void configChanged();
    void runningChanged();
    void stepped();

protected:
    void geometryChange(const QRectF &n, const QRectF &o) override;

private:
    class Ticker : public QAbstractAnimation {
    public:
        explicit Ticker(WaterField *w) : QAbstractAnimation(w), w_(w) {}
        int duration() const override { return -1; }

    protected:
        void updateCurrentTime(int ms) override { w_->tick(ms); }

    private:
        WaterField *w_;
    };
    void tick(int ms);
    void resize();
    void wakeUp();
    void simulate();
    void render();

    Ticker ticker_{this};
    QVector<float> cur_, prev_;
    QImage image_;
    int cols_ = 0, rows_ = 0, steps_ = 0, lastMs_ = 0;
    double acc_ = 0;
    qreal cell_ = 6, damping_ = 0.975, restEnergy_ = 0.004, energy_ = 0;
    QString output_ = QStringLiteral("shade");
    QColor highlight_ = QColor(255, 255, 255, 90), shadow_ = QColor(0, 0, 0, 60);
    bool frozen_ = false, dirty_ = true, hasWake_ = false;
    QPointF lastWake_;
};

} // namespace hxui
