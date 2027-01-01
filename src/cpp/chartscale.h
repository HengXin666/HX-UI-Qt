// HxChartScale: the scale and tick maths behind the chart components, d3-style. Exposed to QML as the singleton
// `HxChartScale`; the functions are static so tests call them directly.
//   readonly property var ticks: HxChartScale.linearTicks(0, dataMax, 5)       // [0, 20, 40, 60, 80, 100]
//   readonly property var dom: HxChartScale.niceDomain(3.2, 97.5, 5)           // [0, 100]
//   y: HxChartScale.linear(v, dom[0], dom[1], plot.height, 0)
//   text: HxChartScale.format(v, "bytes")                                      // "1.2 MB"
// Ticks are steps of 1, 2 or 5 x 10^k (d3.ticks); log ticks are the powers of the base (with 2 and 5 between
// when the range is short); time ticks are whole seconds, minutes, hours or days (ms since epoch, local time).
// format(v, unit): "" plain (locale-grouped), "si" (1.2K / 3.4M / 5.6B), "zh" (1.2万 / 3.4亿), "bytes"
// (1024 steps, KB / MB / GB), "bytes/s", "%" (v is already a percent), "ratio" (0.123 → 12.3%), "ms" (ms, s, min).
#pragma once

#include <QList>
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class HxChartScale : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit HxChartScale(QObject *parent = nullptr) : QObject(parent) {}

    // d3.tickIncrement: the step for about `count` ticks over [lo, hi] (1, 2 or 5 x 10^k)
    Q_INVOKABLE static double tickStep(double lo, double hi, int count = 5);
    // ticks covering [lo, hi] at tickStep, inside the range (d3.ticks); empty for a non-finite range
    Q_INVOKABLE static QList<double> linearTicks(double lo, double hi, int count = 5, double base = 0);
    // [lo, hi] widened outward to whole tick steps (d3 scale.nice); a flat range gets a unit around it
    Q_INVOKABLE static QList<double> niceDomain(double lo, double hi, int count = 5, double base = 0);
    // base: 1024 keeps byte steps nice in KB / MB / GB (ticks are nice multiples of the largest power of base below
    // the range); 0 = decimal. unitBase(unit) is 1024 for "bytes" / "bytes/s", else 0
    Q_INVOKABLE static double unitBase(const QString &unit);
    // powers of `base` in [lo, hi] (lo > 0), with 2 and 5 between them when fewer than 3 powers fit
    Q_INVOKABLE static QList<double> logTicks(double lo, double hi, double base = 10);
    // ms timestamps of whole seconds / minutes / hours / days in [loMs, hiMs], about `count` of them
    Q_INVOKABLE static QList<double> timeTicks(double loMs, double hiMs, int count = 5);
    // label for a time tick given the tick spacing: hh:mm:ss, hh:mm, or M月d日
    Q_INVOKABLE static QString formatTime(double ms, double stepMs);

    // value → pixel: linear and log interpolation of v from [d0, d1] onto [r0, r1]
    Q_INVOKABLE static double linear(double v, double d0, double d1, double r0, double r1);
    Q_INVOKABLE static double log(double v, double d0, double d1, double r0, double r1, double base = 10);

    Q_INVOKABLE static QString format(double v, const QString &unit = QString(), int decimals = -1);
    // data extent of finite values [min, max]; [0, 0] when there are none
    Q_INVOKABLE static QList<double> extent(const QList<double> &values);
};

} // namespace hxui
