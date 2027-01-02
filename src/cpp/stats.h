// HxStats: descriptive statistics for chart data, exposed to QML as the singleton `HxStats`; static so tests call
// them directly. Every function skips non-finite values (NaN = not recorded) and returns NaN when nothing is left.
//   text: HxStats.mean(cpu).toFixed(1) + "%"
//   readonly property var fit: HxStats.linearRegression(xs, ys)   // { slope, intercept, r2, n }
//   readonly property var bins: HxStats.histogram(values, 0)        // [{ x0, x1, count }], Freedman–Diaconis bins
// quantile(values, p) is type 7 (linear between order statistics; numpy / d3 default); variance / stddev are the
// sample ones (n - 1). movingAverage / ema keep the input length (NaN stays NaN; the average skips it).
#pragma once

#include <QList>
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class HxStats : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit HxStats(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE static QList<double> finite(const QList<double> &values);
    Q_INVOKABLE static int count(const QList<double> &values);
    Q_INVOKABLE static double sum(const QList<double> &values);
    Q_INVOKABLE static double mean(const QList<double> &values);
    Q_INVOKABLE static double median(const QList<double> &values);
    Q_INVOKABLE static double quantile(const QList<double> &values, double p);
    Q_INVOKABLE static double variance(const QList<double> &values);
    Q_INVOKABLE static double stddev(const QList<double> &values);
    Q_INVOKABLE static double min(const QList<double> &values);
    Q_INVOKABLE static double max(const QList<double> &values);
    // (b - a) / |a| * 100; NaN when a is 0
    Q_INVOKABLE static double percentChange(double from, double to);

    Q_INVOKABLE static QList<double> movingAverage(const QList<double> &values, int window);
    // exponential moving average with smoothing alpha in (0, 1]
    Q_INVOKABLE static QList<double> ema(const QList<double> &values, double alpha);
    // min-max onto [0, 1] (a flat series maps to 0.5); zScore: (v - mean) / stddev
    Q_INVOKABLE static QList<double> normalize(const QList<double> &values);
    Q_INVOKABLE static QList<double> zScore(const QList<double> &values);

    // Freedman–Diaconis bin count: width 2·IQR·n^(-1/3); Sturges when the IQR is 0; clamped to [1, 100]
    Q_INVOKABLE static int binCount(const QList<double> &values);
    // equal-width bins on nice edges; bins <= 0 = binCount(); each { x0, x1, count }, the last bin closed
    Q_INVOKABLE static QVariantList histogram(const QList<double> &values, int bins = 0);
    // least squares y = slope·x + intercept over pairs where both are finite: { slope, intercept, r2, n }
    Q_INVOKABLE static QVariantMap linearRegression(const QList<double> &xs, const QList<double> &ys);
    // Pearson r over pairs where both are finite; NaN when either is flat
    Q_INVOKABLE static double correlation(const QList<double> &xs, const QList<double> &ys);
    // box plot: { min, q1, median, q3, max, lo, hi, outliers } with Tukey whiskers at 1.5·IQR (lo / hi: the most
    // extreme values inside the fences)
    Q_INVOKABLE static QVariantMap boxStats(const QList<double> &values);
};

} // namespace hxui
