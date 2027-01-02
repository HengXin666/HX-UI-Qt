// HxWaveLayers: layered harmonic sound waves (X @Leviwoyun, "多频谐波声波"): one tapered sine per layer, layer i
// at (i + 1) × `frequency` cycles across the width, its height `levels[i]` (0..1 of half the height), drifting by
// `phase` (each layer at its own speed) and fading toward the ends; the base layer is filled by `fillOpacity`. HarmonicWaves feeds it the analyzer's bass /
// mid / treble. QQuickPaintedItem: paints only when levels, phase or style change (idle: nothing).
//   HxWaveLayers { anchors.fill: parent; levels: [0.8, 0.5, 0.3]; colors: [Theme.chart1, Theme.chart2, Theme.chart3] }
#pragma once

#include <QColor>
#include <QList>
#include <QQuickPaintedItem>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class WaveLayers : public QQuickPaintedItem {
    Q_OBJECT
    QML_NAMED_ELEMENT(HxWaveLayers)
    Q_PROPERTY(QList<qreal> levels READ levels WRITE setLevels NOTIFY changed)
    Q_PROPERTY(QVariantList colors READ colors WRITE setColors NOTIFY changed)
    Q_PROPERTY(qreal phase READ phase WRITE setPhase NOTIFY changed) // 0..1 = one full drift of the base layer
    Q_PROPERTY(qreal frequency READ frequency WRITE setFrequency NOTIFY changed)
    Q_PROPERTY(qreal lineWidth READ lineWidth WRITE setLineWidth NOTIFY changed)
    Q_PROPERTY(qreal fillOpacity READ fillOpacity WRITE setFillOpacity NOTIFY changed)
public:
    explicit WaveLayers(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;

    QList<qreal> levels() const { return levels_; }
    void setLevels(const QList<qreal> &v);
    QVariantList colors() const { return colors_; }
    void setColors(const QVariantList &v);
    qreal phase() const { return phase_; }
    void setPhase(qreal v);
    qreal frequency() const { return frequency_; }
    void setFrequency(qreal v);
    qreal lineWidth() const { return lineWidth_; }
    void setLineWidth(qreal v);
    qreal fillOpacity() const { return fillOpacity_; }
    void setFillOpacity(qreal v);
    // layer i's offset from the centre line at x (0..1), in px (tests)
    Q_INVOKABLE qreal offsetAt(int layer, qreal x) const;

signals:
    void changed();

private:
    QList<qreal> levels_;
    QVariantList colors_;
    qreal phase_ = 0, frequency_ = 1.5, lineWidth_ = 1.5, fillOpacity_ = 0.1;
};

} // namespace hxui
