// HxSpectrumItem: draws spectrum bands or a waveform in one geometry node (one draw call), rebuilt only when the
// values change. Modes:
//   Bars        bars from the bottom (low frequencies left)
//   Mirror      bars grow up and down from the middle line
//   Center      frequencies mirrored left / right, the bass in the middle
//   Radial      bars pointing outwards from a circle of `innerRadius` (`symmetric` mirrors them so the ring is seamless)
//   Wave        `values` (-1..1) as a line
//   RadialWave  `values` (-1..1) as a closed loop around `innerRadius`
// Colours run from `color` (lowest band) to `color2` (highest); `peaks` draws a cap per bar in `peakColor`.
// Under the software scene graph (offscreen shots) the same triangles are painted into an image node.
#pragma once

#include <QColor>
#include <QList>
#include <QQuickItem>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class SpectrumItem : public QQuickItem {
    Q_OBJECT
    QML_NAMED_ELEMENT(HxSpectrumItem)
    Q_PROPERTY(QList<float> values READ values WRITE setValues NOTIFY valuesChanged)
    Q_PROPERTY(QList<float> peaks READ peaks WRITE setPeaks NOTIFY valuesChanged)
    Q_PROPERTY(Mode mode READ mode WRITE setMode NOTIFY styleChanged)
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY styleChanged)
    Q_PROPERTY(QColor color2 READ color2 WRITE setColor2 NOTIFY styleChanged)
    Q_PROPERTY(QColor peakColor READ peakColor WRITE setPeakColor NOTIFY styleChanged)
    Q_PROPERTY(qreal gap READ gap WRITE setGap NOTIFY styleChanged) // share of each slot left empty, 0..0.9
    Q_PROPERTY(bool rounded READ rounded WRITE setRounded NOTIFY styleChanged)
    Q_PROPERTY(qreal innerRadius READ innerRadius WRITE setInnerRadius NOTIFY styleChanged) // radial modes
    Q_PROPERTY(qreal barLength READ barLength WRITE setBarLength NOTIFY styleChanged) // radial: longest bar, px
    Q_PROPERTY(bool symmetric READ symmetric WRITE setSymmetric NOTIFY styleChanged)
    Q_PROPERTY(qreal lineWidth READ lineWidth WRITE setLineWidth NOTIFY styleChanged)
    Q_PROPERTY(qreal minLength READ minLength WRITE setMinLength NOTIFY styleChanged) // a silent bar's length, px
public:
    enum Mode { Bars, Mirror, Center, Radial, Wave, RadialWave };
    Q_ENUM(Mode)
    explicit SpectrumItem(QQuickItem *parent = nullptr);

    QList<float> values() const { return values_; }
    void setValues(const QList<float> &v);
    QList<float> peaks() const { return peaks_; }
    void setPeaks(const QList<float> &v);
    Mode mode() const { return mode_; }
    void setMode(Mode m) { set(mode_, m); }
    QColor color() const { return color_; }
    void setColor(const QColor &c) { set(color_, c); }
    QColor color2() const { return color2_; }
    void setColor2(const QColor &c) { set(color2_, c); }
    QColor peakColor() const { return peakColor_; }
    void setPeakColor(const QColor &c) { set(peakColor_, c); }
    qreal gap() const { return gap_; }
    void setGap(qreal g) { set(gap_, qBound(0.0, g, 0.9)); }
    bool rounded() const { return rounded_; }
    void setRounded(bool r) { set(rounded_, r); }
    qreal innerRadius() const { return innerRadius_; }
    void setInnerRadius(qreal r) { set(innerRadius_, r); }
    qreal barLength() const { return barLength_; }
    void setBarLength(qreal l) { set(barLength_, l); }
    bool symmetric() const { return symmetric_; }
    void setSymmetric(bool s) { set(symmetric_, s); }
    qreal lineWidth() const { return lineWidth_; }
    void setLineWidth(qreal w) { set(lineWidth_, w); }
    qreal minLength() const { return minLength_; }
    void setMinLength(qreal l) { set(minLength_, l); }

    struct Vertex {
        float x, y;
        QColor c;
    };
    // the triangles for the current state (3 vertices each); public for tests
    QList<Vertex> triangles() const;

signals:
    void valuesChanged();
    void styleChanged();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;
    void geometryChange(const QRectF &n, const QRectF &o) override;

private:
    template <typename T> void set(T &field, const T &v) {
        if (field == v)
            return;
        field = v;
        emit styleChanged();
        update();
    }
    QList<float> values_, peaks_;
    Mode mode_ = Bars;
    QColor color_{0x79, 0x89, 0xff}, color2_{0x79, 0x89, 0xff}, peakColor_{Qt::white};
    qreal gap_ = 0.3, innerRadius_ = 0, barLength_ = 0, lineWidth_ = 2, minLength_ = 2;
    bool rounded_ = true, symmetric_ = true;
};

} // namespace hxui
