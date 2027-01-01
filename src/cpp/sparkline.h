// Sparkline: a smooth line + soft area fill for a short series (CPU, speed, frame time).
// QQuickPaintedItem: repaints only when values, size or colours change, never per frame. The curve is a
// monotone cubic (Fritsch-Carlson), so it never overshoots between samples. With `capacity` set the
// series is right-aligned in that many slots, so a growing history scrolls in from the right like Studio's.
// A NaN value is a gap (nothing was recorded): the line and the area break there, a lone value between gaps is a dot.
#pragma once

#include <QColor>
#include <QList>
#include <QPair>
#include <QQuickPaintedItem>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class Sparkline : public QQuickPaintedItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QList<qreal> values READ values WRITE setValues NOTIFY valuesChanged)
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY styleChanged)
    Q_PROPERTY(qreal fillOpacity READ fillOpacity WRITE setFillOpacity NOTIFY styleChanged)
    // opaque colour laid under the fill (stacked charts: a lower band hides the bands above it instead of
    // mixing with them); transparent = none
    Q_PROPERTY(QColor fillBase READ fillBase WRITE setFillBase NOTIFY styleChanged)
    Q_PROPERTY(qreal lineWidth READ lineWidth WRITE setLineWidth NOTIFY styleChanged)
    Q_PROPERTY(qreal maxValue READ maxValue WRITE setMaxValue NOTIFY styleChanged)
    Q_PROPERTY(qreal minValue READ minValue WRITE setMinValue NOTIFY styleChanged)
    // true: the top of the scale is maxValue exactly (charts with axes); false: max(maxValue, data max * 1.12)
    Q_PROPERTY(bool exactScale READ exactScale WRITE setExactScale NOTIFY styleChanged)
    Q_PROPERTY(int capacity READ capacity WRITE setCapacity NOTIFY styleChanged)
    Q_PROPERTY(bool smooth READ smoothCurve WRITE setSmoothCurve NOTIFY styleChanged)
    Q_PROPERTY(bool showLastPoint READ showLastPoint WRITE setShowLastPoint NOTIFY styleChanged)
    // step: hold each value flat until the next sample (overrides smooth)
    Q_PROPERTY(bool step READ step WRITE setStep NOTIFY styleChanged)
    Q_PROPERTY(qreal dataMax READ dataMax NOTIFY valuesChanged)
public:
    explicit Sparkline(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;

    QList<qreal> values() const { return values_; }
    void setValues(const QList<qreal> &v);
    QColor color() const { return color_; }
    void setColor(const QColor &c);
    qreal fillOpacity() const { return fillOpacity_; }
    void setFillOpacity(qreal v);
    QColor fillBase() const { return fillBase_; }
    void setFillBase(const QColor &c);
    qreal lineWidth() const { return lineWidth_; }
    void setLineWidth(qreal v);
    qreal maxValue() const { return maxValue_; }
    void setMaxValue(qreal v);
    qreal minValue() const { return minValue_; }
    void setMinValue(qreal v);
    bool exactScale() const { return exactScale_; }
    void setExactScale(bool v);
    int capacity() const { return capacity_; }
    void setCapacity(int v);
    bool smoothCurve() const { return smooth_; }
    void setSmoothCurve(bool v);
    bool showLastPoint() const { return showLastPoint_; }
    void setShowLastPoint(bool v);
    bool step() const { return step_; }
    void setStep(bool v) { set(step_, v); }
    qreal dataMax() const;

    // Tangents of the monotone cubic through (xs, ys); public for tests
    static QList<qreal> monotoneTangents(const QList<qreal> &xs, const QList<qreal> &ys);
    // [begin, end) index ranges of consecutive finite values; NaN (and inf) marks a gap; public for tests
    static QList<QPair<qsizetype, qsizetype>> finiteRuns(const QList<qreal> &values);

signals:
    void valuesChanged();
    void styleChanged();

private:
    template <typename T> void set(T &field, const T &v) {
        if (field == v)
            return;
        field = v;
        emit styleChanged();
        update();
    }
    QList<qreal> values_;
    QColor color_{0x79, 0x89, 0xff};
    qreal fillOpacity_ = 0.22;
    QColor fillBase_{Qt::transparent};
    qreal lineWidth_ = 2;
    qreal maxValue_ = 0;
    qreal minValue_ = 0;
    bool exactScale_ = false;
    int capacity_ = 0;
    bool smooth_ = true;
    bool showLastPoint_ = false;
    bool step_ = false;
};

} // namespace hxui
