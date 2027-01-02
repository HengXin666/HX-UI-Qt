#include "oklab.h"

#include <algorithm>
#include <cmath>

namespace hxui::oklab {

namespace {

double toLinear(double c) { return c <= 0.04045 ? c / 12.92 : std::pow((c + 0.055) / 1.055, 2.4); }
double toGamma(double c) { return c <= 0.0031308 ? 12.92 * c : 1.055 * std::pow(c, 1.0 / 2.4) - 0.055; }

struct Rgb {
    double r, g, b;
};

Rgb labToLinear(const Lab &lab) {
    const double l_ = lab.L + 0.3963377774 * lab.a + 0.2158037573 * lab.b;
    const double m_ = lab.L - 0.1055613458 * lab.a - 0.0638541728 * lab.b;
    const double s_ = lab.L - 0.0894841775 * lab.a - 1.2914855480 * lab.b;
    const double l = l_ * l_ * l_, m = m_ * m_ * m_, s = s_ * s_ * s_;
    return {4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s};
}

bool inGamut(const Rgb &c) {
    const double e = 1e-4;
    return c.r >= -e && c.r <= 1 + e && c.g >= -e && c.g <= 1 + e && c.b >= -e && c.b <= 1 + e;
}

// 8-bit quantisation so the same input always gives the same colour (and round trips through #rrggbb)
int q8(double v) { return std::clamp(int(std::lround(std::clamp(v, 0.0, 1.0) * 255.0)), 0, 255); }

} // namespace

Lab fromColor(const QColor &c) {
    const QColor s = c.toRgb();
    const double r = toLinear(s.redF()), g = toLinear(s.greenF()), b = toLinear(s.blueF());
    const double l = std::cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    const double m = std::cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    const double s2 = std::cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return {0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s2,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s2,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s2};
}

QColor toColor(const Lab &lab, double alpha) {
    const Rgb c = labToLinear(lab);
    return QColor(q8(toGamma(std::clamp(c.r, 0.0, 1.0))), q8(toGamma(std::clamp(c.g, 0.0, 1.0))),
                  q8(toGamma(std::clamp(c.b, 0.0, 1.0))), q8(alpha));
}

Lch toLch(const Lab &lab) {
    double h = std::atan2(lab.b, lab.a) * 180.0 / M_PI;
    if (h < 0)
        h += 360.0;
    return {lab.L, std::hypot(lab.a, lab.b), h};
}

Lab fromLch(const Lch &lch) {
    const double r = lch.h * M_PI / 180.0;
    return {lch.L, lch.C * std::cos(r), lch.C * std::sin(r)};
}

QColor mix(const QColor &a, const QColor &b, double t) {
    const Lab x = fromColor(a), y = fromColor(b);
    return toColor({x.L + (y.L - x.L) * t, x.a + (y.a - x.a) * t, x.b + (y.b - x.b) * t});
}

QColor withAlpha(const QColor &c, double alpha) {
    QColor out = c.toRgb();
    out.setAlpha(q8(alpha));
    return out;
}

double luminance(const QColor &c) {
    const QColor s = c.toRgb();
    return 0.2126 * toLinear(s.redF()) + 0.7152 * toLinear(s.greenF()) + 0.0722 * toLinear(s.blueF());
}

double contrast(const QColor &a, const QColor &b) {
    const double la = luminance(a), lb = luminance(b);
    return (std::max(la, lb) + 0.05) / (std::min(la, lb) + 0.05);
}

QColor ensureContrast(const QColor &c, const QColor &bg, double minRatio) {
    if (contrast(c, bg) >= minRatio)
        return c.toRgb();
    const bool lighter = luminance(bg) < 0.18;
    Lch lch = toLch(fromColor(c));
    QColor best = c.toRgb();
    for (int i = 0; i < 100; ++i) {
        lch.L = std::clamp(lch.L + (lighter ? 0.01 : -0.01), 0.0, 1.0);
        Lch g = lch;
        while (g.C > 0.001 && !inGamut(labToLinear(fromLch(g)))) // keep the hue, give up chroma at the edges
            g.C *= 0.95;
        best = toColor(fromLch(g));
        if (contrast(best, bg) >= minRatio || lch.L <= 0.0 || lch.L >= 1.0)
            break;
    }
    return best;
}

} // namespace hxui::oklab
