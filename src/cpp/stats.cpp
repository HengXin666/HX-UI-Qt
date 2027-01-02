#include "stats.h"
#include "chartscale.h"

#include <algorithm>
#include <cmath>

namespace hxui {

namespace {
QList<double> sorted(const QList<double> &values) {
    QList<double> v = HxStats::finite(values);
    std::sort(v.begin(), v.end());
    return v;
}
double quantileSorted(const QList<double> &v, double p) {
    if (v.isEmpty() || !std::isfinite(p))
        return NAN;
    p = std::clamp(p, 0.0, 1.0);
    const double h = (v.size() - 1) * p;
    const qsizetype i = qsizetype(std::floor(h));
    return i + 1 < v.size() ? v[i] + (h - i) * (v[i + 1] - v[i]) : v[i];
}
} // namespace

QList<double> HxStats::finite(const QList<double> &values) {
    QList<double> out;
    out.reserve(values.size());
    for (double v : values)
        if (std::isfinite(v))
            out << v;
    return out;
}

int HxStats::count(const QList<double> &values) { return int(finite(values).size()); }

double HxStats::sum(const QList<double> &values) {
    double s = 0;
    for (double v : values)
        if (std::isfinite(v))
            s += v;
    return s;
}

double HxStats::mean(const QList<double> &values) {
    const int n = count(values);
    return n ? sum(values) / n : NAN;
}

double HxStats::median(const QList<double> &values) { return quantileSorted(sorted(values), 0.5); }
double HxStats::quantile(const QList<double> &values, double p) { return quantileSorted(sorted(values), p); }

double HxStats::variance(const QList<double> &values) {
    const QList<double> v = finite(values);
    if (v.size() < 2)
        return NAN;
    // Welford: stable for large offsets
    double m = 0, s = 0;
    for (qsizetype i = 0; i < v.size(); ++i) {
        const double d = v[i] - m;
        m += d / double(i + 1);
        s += d * (v[i] - m);
    }
    return s / double(v.size() - 1);
}

double HxStats::stddev(const QList<double> &values) { return std::sqrt(variance(values)); }

double HxStats::min(const QList<double> &values) {
    const QList<double> v = finite(values);
    return v.isEmpty() ? NAN : *std::min_element(v.begin(), v.end());
}

double HxStats::max(const QList<double> &values) {
    const QList<double> v = finite(values);
    return v.isEmpty() ? NAN : *std::max_element(v.begin(), v.end());
}

double HxStats::percentChange(double from, double to) {
    if (!std::isfinite(from) || !std::isfinite(to) || from == 0)
        return NAN;
    return (to - from) / std::abs(from) * 100;
}

QList<double> HxStats::movingAverage(const QList<double> &values, int window) {
    window = std::max(1, window);
    QList<double> out(values.size(), NAN);
    for (qsizetype i = 0; i < values.size(); ++i) {
        if (!std::isfinite(values[i]))
            continue;
        double s = 0;
        int n = 0;
        for (qsizetype j = std::max<qsizetype>(0, i - window + 1); j <= i; ++j)
            if (std::isfinite(values[j])) {
                s += values[j];
                ++n;
            }
        out[i] = s / n;
    }
    return out;
}

QList<double> HxStats::ema(const QList<double> &values, double alpha) {
    alpha = std::clamp(alpha, 1e-6, 1.0);
    QList<double> out(values.size(), NAN);
    double e = NAN;
    for (qsizetype i = 0; i < values.size(); ++i) {
        if (!std::isfinite(values[i]))
            continue;
        e = std::isfinite(e) ? alpha * values[i] + (1 - alpha) * e : values[i];
        out[i] = e;
    }
    return out;
}

QList<double> HxStats::normalize(const QList<double> &values) {
    const double lo = min(values), hi = max(values);
    QList<double> out(values.size(), NAN);
    for (qsizetype i = 0; i < values.size(); ++i)
        if (std::isfinite(values[i]))
            out[i] = hi > lo ? (values[i] - lo) / (hi - lo) : 0.5;
    return out;
}

QList<double> HxStats::zScore(const QList<double> &values) {
    const double m = mean(values), s = stddev(values);
    QList<double> out(values.size(), NAN);
    for (qsizetype i = 0; i < values.size(); ++i)
        if (std::isfinite(values[i]))
            out[i] = s > 0 ? (values[i] - m) / s : 0;
    return out;
}

int HxStats::binCount(const QList<double> &values) {
    const QList<double> v = sorted(values);
    if (v.size() < 2)
        return 1;
    const double iqr = quantileSorted(v, 0.75) - quantileSorted(v, 0.25);
    const double range = v.last() - v.first();
    if (range <= 0)
        return 1;
    int n;
    if (iqr > 0)
        n = int(std::ceil(range / (2 * iqr * std::pow(double(v.size()), -1.0 / 3))));
    else
        n = int(std::ceil(std::log2(double(v.size())))) + 1;
    return std::clamp(n, 1, 100);
}

QVariantList HxStats::histogram(const QList<double> &values, int bins) {
    const QList<double> v = sorted(values);
    if (v.isEmpty())
        return {};
    if (bins <= 0)
        bins = binCount(v);
    double lo = v.first(), hi = v.last();
    double step;
    if (hi == lo) {
        step = 1;
        lo = std::floor(lo);
        bins = 1;
    } else {
        // nice edges (d3.bin with nice thresholds): a whole tick step, starting on a multiple of it
        const QList<double> dom = HxChartScale::niceDomain(lo, hi, bins);
        step = HxChartScale::tickStep(dom[0], dom[1], bins);
        lo = dom[0];
        bins = std::max(1, int(std::round((dom[1] - dom[0]) / step)));
    }
    QList<int> counts(bins, 0);
    for (double x : v)
        ++counts[std::clamp(int(std::floor((x - lo) / step)), 0, bins - 1)];
    QVariantList out;
    for (int i = 0; i < bins; ++i)
        out << QVariantMap{{QStringLiteral("x0"), lo + i * step}, {QStringLiteral("x1"), lo + (i + 1) * step},
                           {QStringLiteral("count"), counts[i]}};
    return out;
}

QVariantMap HxStats::linearRegression(const QList<double> &xs, const QList<double> &ys) {
    double sx = 0, sy = 0, sxx = 0, sxy = 0, syy = 0;
    int n = 0;
    for (qsizetype i = 0; i < std::min(xs.size(), ys.size()); ++i)
        if (std::isfinite(xs[i]) && std::isfinite(ys[i])) {
            sx += xs[i];
            sy += ys[i];
            ++n;
        }
    QVariantMap out{{QStringLiteral("n"), n}, {QStringLiteral("slope"), NAN}, {QStringLiteral("intercept"), NAN},
                    {QStringLiteral("r2"), NAN}};
    if (n < 2)
        return out;
    const double mx = sx / n, my = sy / n;
    for (qsizetype i = 0; i < std::min(xs.size(), ys.size()); ++i)
        if (std::isfinite(xs[i]) && std::isfinite(ys[i])) {
            sxx += (xs[i] - mx) * (xs[i] - mx);
            sxy += (xs[i] - mx) * (ys[i] - my);
            syy += (ys[i] - my) * (ys[i] - my);
        }
    if (sxx == 0)
        return out;
    const double slope = sxy / sxx;
    out[QStringLiteral("slope")] = slope;
    out[QStringLiteral("intercept")] = my - slope * mx;
    out[QStringLiteral("r2")] = syy == 0 ? 1.0 : sxy * sxy / (sxx * syy);
    return out;
}

double HxStats::correlation(const QList<double> &xs, const QList<double> &ys) {
    const QVariantMap f = linearRegression(xs, ys);
    const double r2 = f.value(QStringLiteral("r2")).toDouble(), slope = f.value(QStringLiteral("slope")).toDouble();
    // a flat y gives r2 = 1 above (a perfect horizontal fit) but no correlation
    double my = 0, syy = 0;
    const QList<double> y = finite(ys);
    for (double v : y)
        my += v / y.size();
    for (double v : y)
        syy += (v - my) * (v - my);
    if (!std::isfinite(r2) || syy == 0)
        return NAN;
    return std::copysign(std::sqrt(r2), slope);
}

QVariantMap HxStats::boxStats(const QList<double> &values) {
    const QList<double> v = sorted(values);
    if (v.isEmpty())
        return {};
    const double q1 = quantileSorted(v, 0.25), q3 = quantileSorted(v, 0.75), iqr = q3 - q1;
    const double f0 = q1 - 1.5 * iqr, f1 = q3 + 1.5 * iqr;
    double lo = q1, hi = q3;
    QVariantList outliers;
    for (double x : v) {
        if (x < f0 || x > f1)
            outliers << x;
        else {
            lo = std::min(lo, x);
            hi = std::max(hi, x);
        }
    }
    return {{QStringLiteral("min"), v.first()}, {QStringLiteral("q1"), q1}, {QStringLiteral("median"), quantileSorted(v, 0.5)},
            {QStringLiteral("q3"), q3}, {QStringLiteral("max"), v.last()}, {QStringLiteral("lo"), lo},
            {QStringLiteral("hi"), hi}, {QStringLiteral("outliers"), outliers}};
}

} // namespace hxui
