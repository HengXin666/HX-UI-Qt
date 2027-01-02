// HxParticleField: a fixed pool of particles that scatter from one shape and regroup into another (ChartEffects'
// data-change morph, X @UXzadriel). A shape is a list of marks, each { x, y, w, h, color } in item coordinates: a
// rect (bar, cell) gets particles spread inside it, a point (w = h = 0, a line vertex) gets them in a small disc.
// Particles are dealt out by area, so a tall bar holds more than a short one. morph(from, to) snapshots both shapes;
// `progress` 0 -> 1 (the caller animates it) moves each particle from its place in `from` to its place in `to`,
// each with its own small delay and an outward swing that peaks halfway (the scatter), colours blending.
// QQuickPaintedItem: paints only when progress or the shapes change, so it costs nothing while idle (hide it).
//   HxParticleField { id: pf; anchors.fill: parent; count: 420 }
//   pf.morph(oldMarks, newMarks); anim.restart()          // NumberAnimation on pf.progress 0 -> 1
#pragma once

#include <QColor>
#include <QPointF>
#include <QQuickPaintedItem>
#include <QVariantList>
#include <QVector>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class ParticleField : public QQuickPaintedItem {
    Q_OBJECT
    QML_NAMED_ELEMENT(HxParticleField)
    Q_PROPERTY(int count READ count WRITE setCount NOTIFY countChanged)
    Q_PROPERTY(qreal progress READ progress WRITE setProgress NOTIFY progressChanged)
    Q_PROPERTY(qreal pointSize READ pointSize WRITE setPointSize NOTIFY styleChanged)
    Q_PROPERTY(qreal spread READ spread WRITE setSpread NOTIFY styleChanged) // the scatter's reach, px
    Q_PROPERTY(qreal stagger READ stagger WRITE setStagger NOTIFY styleChanged) // share of the run spent on delays
public:
    struct Particle { QPointF from, to, swing; QColor cf, ct; qreal delay = 0; };

    explicit ParticleField(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;

    int count() const { return count_; }
    void setCount(int n);
    qreal progress() const { return progress_; }
    void setProgress(qreal t);
    qreal pointSize() const { return pointSize_; }
    void setPointSize(qreal v);
    qreal spread() const { return spread_; }
    void setSpread(qreal v);
    qreal stagger() const { return stagger_; }
    void setStagger(qreal v);

    // both shapes as mark lists; progress is set back to 0
    Q_INVOKABLE void morph(const QVariantList &from, const QVariantList &to);
    // where particle i is at the current progress (tests)
    Q_INVOKABLE QPointF positionAt(int i) const;
    // the points a shape deals its particles to (deterministic: the same marks give the same points)
    static QVector<QPair<QPointF, QColor>> sample(const QVariantList &marks, int n, quint32 seed);

signals:
    void countChanged();
    void progressChanged();
    void styleChanged();

private:
    QPointF at(const Particle &q, qreal *mix) const;
    QVector<Particle> particles_;
    int count_ = 420;
    qreal progress_ = 0;
    qreal pointSize_ = 2.2;
    qreal spread_ = 28;
    qreal stagger_ = 0.35;
};

} // namespace hxui
