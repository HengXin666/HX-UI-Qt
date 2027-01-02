// OKLab / OKLCH helpers for the theme engine: conversions from and to sRGB, perceptual mixing, WCAG contrast and
// a lightness search that brings a colour to a minimum contrast against a background.
#pragma once

#include <QColor>

namespace hxui::oklab {

struct Lab {
    double L = 0, a = 0, b = 0;
};
struct Lch {
    double L = 0, C = 0, h = 0; // h in degrees
};

Lab fromColor(const QColor &c);
// alpha 1; out-of-gamut values are clipped per channel
QColor toColor(const Lab &lab, double alpha = 1.0);
Lch toLch(const Lab &lab);
Lab fromLch(const Lch &lch);

// a -> b by t in OKLab (t = 0 gives a, 1 gives b); the result is opaque
QColor mix(const QColor &a, const QColor &b, double t);
// c with alpha
QColor withAlpha(const QColor &c, double alpha);
// WCAG 2 relative luminance and contrast ratio (1..21) of two opaque colours
double luminance(const QColor &c);
double contrast(const QColor &a, const QColor &b);
// Moves c's OKLCH lightness away from bg (towards lighter on a dark bg, darker on a light one) until the contrast
// reaches minRatio or lightness runs out. Hue and chroma are kept (chroma is reduced only when out of gamut).
QColor ensureContrast(const QColor &c, const QColor &bg, double minRatio);

} // namespace hxui::oklab
