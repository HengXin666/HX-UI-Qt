#include "chartscale.h"

#include <QDateTime>
#include <QLocale>

#include <algorithm>
#include <cmath>

namespace hxui {

namespace {
// the step as d3 keeps it: a positive integer multiplier when >= 1, or a negative inverse when < 1, so
// 0.1 * 3 comes out as 3 / 10 = 0.3 exactly instead of 0.30000000000000004
double increment(double lo, double hi, int count) {
    const double step = (hi - lo) / std::max(1, count);
    const double power = std::floor(std::log10(step));
    const double error = step / std::pow(10, power);
    const double factor = error >= std::sqrt(50.0) ? 10 : error >= std::sqrt(10.0) ? 5 : error >= std::sqrt(2.0) ? 2 : 1;
    return power >= 0 ? factor * std::pow(10, power) : -std::pow(10, -power) / factor;
}

QString trimmed(double v, int decimals) {
    QString s = QLocale(QLocale::Chinese, QLocale::China).toString(v, 'f', decimals);
    if (s.contains(QLatin1Char('.'))) {
        while (s.endsWith(QLatin1Char('0')))
            s.chop(1);
        if (s.endsWith(QLatin1Char('.')))
            s.chop(1);
    }
    return s;
}

int autoDecimals(double v) {
    const double a = std::abs(v);
    return a >= 100 ? 0 : a >= 10 ? 1 : 2;
}

QString scaled(double v, const double *steps, const char *const *names, int n, double base, int decimals) {
    int i = 0;
    while (i + 1 < n && std::abs(v) >= steps[i + 1] * 0.9995)
        ++i;
    const double s = v / steps[i];
    Q_UNUSED(base)
    return trimmed(s, decimals >= 0 ? decimals : autoDecimals(s)) + QString::fromUtf8(names[i]);
}
} // namespace

double HxChartScale::tickStep(double lo, double hi, int count) {
    if (!std::isfinite(lo) || !std::isfinite(hi) || hi <= lo)
        return 0;
    const double inc = increment(lo, hi, count);
    return inc > 0 ? inc : -1 / inc;
}

namespace {
double powerOf(double lo, double hi, double base) {
    if (!(base > 1))
        return 1;
    const double m = std::max(std::abs(lo), std::abs(hi));
    double unit = 1;
    while (m / unit >= base)
        unit *= base;
    return unit;
}
QList<double> scaledBy(QList<double> v, double unit) {
    for (double &x : v)
        x *= unit;
    return v;
}
} // namespace

double HxChartScale::unitBase(const QString &unit) {
    return unit.startsWith(QLatin1String("bytes")) ? 1024 : 0;
}

QList<double> HxChartScale::linearTicks(double lo, double hi, int count, double base) {
    if (!std::isfinite(lo) || !std::isfinite(hi))
        return {};
    if (base > 1) {
        const double u = powerOf(lo, hi, base);
        return scaledBy(linearTicks(lo / u, hi / u, count, 0), u);
    }
    if (hi < lo)
        std::swap(lo, hi);
    if (hi == lo)
        return {lo};
    const double inc = increment(lo, hi, count);
    QList<double> out;
    if (inc > 0) {
        for (double i = std::ceil(lo / inc), e = std::floor(hi / inc); i <= e; ++i)
            out << i * inc;
    } else {
        const double inv = -inc;
        for (double i = std::ceil(lo * inv), e = std::floor(hi * inv); i <= e; ++i)
            out << i / inv;
    }
    return out;
}

QList<double> HxChartScale::niceDomain(double lo, double hi, int count, double base) {
    if (!std::isfinite(lo) || !std::isfinite(hi))
        return {0, 1};
    if (base > 1 && hi != lo) {
        const double u = powerOf(lo, hi, base);
        return scaledBy(niceDomain(lo / u, hi / u, count, 0), u);
    }
    if (hi < lo)
        std::swap(lo, hi);
    if (hi == lo) {
        const double d = lo == 0 ? 1 : std::abs(lo) * 0.1;
        lo -= d;
        hi += d;
    }
    double prev = 0;
    for (int k = 0; k < 10; ++k) {
        const double inc = increment(lo, hi, count);
        if (inc == prev)
            break;
        if (inc > 0) {
            lo = std::floor(lo / inc) * inc;
            hi = std::ceil(hi / inc) * inc;
        } else {
            lo = std::floor(lo * -inc) / -inc;
            hi = std::ceil(hi * -inc) / -inc;
        }
        prev = inc;
    }
    return {lo, hi};
}

QList<double> HxChartScale::logTicks(double lo, double hi, double base) {
    if (!(lo > 0) || !(hi > 0) || !std::isfinite(lo) || !std::isfinite(hi) || base <= 1)
        return {};
    if (hi < lo)
        std::swap(lo, hi);
    const double p0 = std::floor(std::log(lo) / std::log(base) + 1e-9), p1 = std::ceil(std::log(hi) / std::log(base) - 1e-9);
    QList<double> out;
    const bool dense = p1 - p0 < 3 && base == 10;
    for (double p = p0; p <= p1; ++p) {
        const double b = std::pow(base, p);
        for (double m : dense ? QList<double>{1, 2, 5} : QList<double>{1}) {
            const double t = b * m;
            if (t >= lo * (1 - 1e-9) && t <= hi * (1 + 1e-9))
                out << t;
        }
    }
    return out;
}

QList<double> HxChartScale::timeTicks(double loMs, double hiMs, int count) {
    if (!std::isfinite(loMs) || !std::isfinite(hiMs) || hiMs <= loMs)
        return {};
    static const double steps[] = {1e3, 2e3, 5e3, 10e3, 15e3, 30e3, 60e3, 120e3, 300e3, 600e3, 900e3, 1800e3,
                                   3600e3, 3 * 3600e3, 6 * 3600e3, 12 * 3600e3, 86400e3, 2 * 86400e3, 7 * 86400e3};
    const double target = (hiMs - loMs) / std::max(1, count);
    double step = steps[std::size(steps) - 1];
    for (double s : steps)
        if (s >= target) {
            step = s;
            break;
        }
    // align to local time: whole hours / days in the user's zone, not UTC
    const double offset = step >= 3600e3 ? QDateTime::fromMSecsSinceEpoch(qint64(loMs)).offsetFromUtc() * 1000.0 : 0;
    QList<double> out;
    for (double t = std::ceil((loMs + offset) / step) * step - offset; t <= hiMs; t += step)
        out << t;
    return out;
}

QString HxChartScale::formatTime(double ms, double stepMs) {
    const QDateTime t = QDateTime::fromMSecsSinceEpoch(qint64(ms));
    if (stepMs >= 86400e3)
        return t.toString(QStringLiteral("M月d日"));
    if (stepMs >= 60e3)
        return t.toString(QStringLiteral("hh:mm"));
    return t.toString(QStringLiteral("hh:mm:ss"));
}

double HxChartScale::linear(double v, double d0, double d1, double r0, double r1) {
    return d1 == d0 ? (r0 + r1) / 2 : r0 + (v - d0) / (d1 - d0) * (r1 - r0);
}

double HxChartScale::log(double v, double d0, double d1, double r0, double r1, double base) {
    if (!(v > 0) || !(d0 > 0) || !(d1 > 0))
        return r0;
    const double l = std::log(base);
    return linear(std::log(v) / l, std::log(d0) / l, std::log(d1) / l, r0, r1);
}

QString HxChartScale::format(double v, const QString &unit, int decimals) {
    if (!std::isfinite(v))
        return QStringLiteral("—");
    static const double si[] = {1, 1e3, 1e6, 1e9, 1e12};
    static const char *const siN[] = {"", "K", "M", "B", "T"};
    static const double zh[] = {1, 1e4, 1e8, 1e12};
    static const char *const zhN[] = {"", "万", "亿", "万亿"};
    static const double by[] = {1, 1024, 1048576, 1073741824.0, 1099511627776.0};
    static const char *const byN[] = {" B", " KB", " MB", " GB", " TB"};
    if (unit == QLatin1String("si"))
        return scaled(v, si, siN, 5, 1000, decimals);
    if (unit == QLatin1String("zh"))
        return scaled(v, zh, zhN, 4, 10000, decimals);
    if (unit == QLatin1String("bytes") || unit == QLatin1String("bytes/s")) {
        const QString s = std::abs(v) < 1024 ? trimmed(v, 0) + QStringLiteral(" B") : scaled(v, by, byN, 5, 1024, decimals);
        return unit == QLatin1String("bytes/s") ? s + QStringLiteral("/s") : s;
    }
    if (unit == QLatin1String("%"))
        return trimmed(v, decimals >= 0 ? decimals : std::abs(v) >= 100 ? 0 : 1) + QStringLiteral("%");
    if (unit == QLatin1String("ratio"))
        return format(v * 100, QStringLiteral("%"), decimals);
    if (unit == QLatin1String("ms")) {
        const double a = std::abs(v);
        if (a >= 60000)
            return trimmed(v / 60000, decimals >= 0 ? decimals : 1) + QStringLiteral(" min");
        if (a >= 1000)
            return trimmed(v / 1000, decimals >= 0 ? decimals : 2) + QStringLiteral(" s");
        return trimmed(v, decimals >= 0 ? decimals : a >= 10 ? 0 : 1) + QStringLiteral(" ms");
    }
    return trimmed(v, decimals >= 0 ? decimals : autoDecimals(v));
}

QList<double> HxChartScale::extent(const QList<double> &values) {
    double lo = INFINITY, hi = -INFINITY;
    for (double v : values)
        if (std::isfinite(v)) {
            lo = std::min(lo, v);
            hi = std::max(hi, v);
        }
    return lo > hi ? QList<double>{0, 0} : QList<double>{lo, hi};
}

} // namespace hxui
