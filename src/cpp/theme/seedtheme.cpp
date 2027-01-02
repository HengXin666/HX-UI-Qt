// Port of HX-UI 2.33.0 src/hooks/seed-theme.ts (HengXin666/HX-UI ce935fb). Each function names the lines it follows.
#include "seedtheme.h"

#include <QRegularExpression>

#include <algorithm>
#include <cmath>

namespace hxui::seed {

namespace {

struct Rgba {
    double r = 0, g = 0, b = 0, a = 1;
};
struct Lab {
    double L = 0, a = 0, b = 0, alpha = 1;
};
struct Lch {
    double l = 0, c = 0, h = 0, alpha = 1;
};

double clamp01(double x) { return std::min(1.0, std::max(0.0, x)); }
// seed-theme.ts:59 clampK
double clampK(double k) { return std::isfinite(k) ? clamp01(k) : 0.5; }

// seed-theme.ts:62-68 parseHex (#rgb #rgba #rrggbb #rrggbbaa)
bool parse(const QString &hex, Rgba *out) {
    static const QRegularExpression re(QStringLiteral("^(?:[0-9a-fA-F]{3,4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$"));
    QString s = hex.trimmed();
    if (s.startsWith(QLatin1Char('#')))
        s.remove(0, 1);
    if (!re.match(s).hasMatch())
        return false;
    QString full;
    if (s.size() <= 4) {
        for (QChar c : s)
            full += QString(2, c);
    } else {
        full = s;
    }
    auto n = [&](int i) { return full.mid(i, 2).toInt(nullptr, 16) / 255.0; };
    *out = {n(0), n(2), n(4), full.size() == 8 ? n(6) : 1.0};
    return true;
}

Rgba rgba(const QString &hex) {
    Rgba c;
    parse(hex, &c);
    return c;
}

// seed-theme.ts:75-81 toHex: lowercase #rrggbb, #rrggbbaa when alpha < 1, channels clipped to sRGB
QString toHex(const Rgba &c) {
    auto h2 = [](double x) { return QStringLiteral("%1").arg(int(std::lround(clamp01(x) * 255)), 2, 16, QLatin1Char('0')); };
    const int a = int(std::lround(clamp01(c.a) * 255));
    QString out = QLatin1Char('#') + h2(c.r) + h2(c.g) + h2(c.b);
    if (a < 255)
        out += QStringLiteral("%1").arg(a, 2, 16, QLatin1Char('0'));
    return out;
}

// seed-theme.ts:82-83
double toLin(double x) { return x <= 0.04045 ? x / 12.92 : std::pow((x + 0.055) / 1.055, 2.4); }
double fromLin(double x) {
    return x <= 0.0031308 ? 12.92 * x : 1.055 * (x < 0 ? -1.0 : 1.0) * std::pow(std::abs(x), 1 / 2.4) - 0.055;
}

// seed-theme.ts:85-96
Lab toLab(const Rgba &c) {
    const double r = toLin(c.r), g = toLin(c.g), b = toLin(c.b);
    const double l = std::cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    const double m = std::cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    const double s = std::cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return {0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s, c.a};
}

// seed-theme.ts:98-108
Rgba fromLab(const Lab &c) {
    const double l0 = c.L + 0.3963377774 * c.a + 0.2158037573 * c.b;
    const double m0 = c.L - 0.1055613458 * c.a - 0.0638541728 * c.b;
    const double s0 = c.L - 0.0894841775 * c.a - 1.291485548 * c.b;
    const double l = l0 * l0 * l0, m = m0 * m0 * m0, s = s0 * s0 * s0;
    return {fromLin(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
            fromLin(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
            fromLin(-0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s), c.alpha};
}

// seed-theme.ts:111-114 oklchHex
QString oklchHex(double L, double C, double H, double alpha = 1) {
    const double r = H * M_PI / 180;
    return toHex(fromLab({L, C * std::cos(r), C * std::sin(r), alpha}));
}

// seed-theme.ts:117-122 hexOklch
Lch hexOklch(const QString &hex) {
    const Lab lab = toLab(rgba(hex));
    const double c = std::hypot(lab.a, lab.b);
    const double h = c < 1e-6 ? 0 : std::fmod(std::atan2(lab.b, lab.a) * 180 / M_PI + 360, 360);
    return {lab.L, c, h, lab.alpha};
}

const QString kTransparent = QStringLiteral("#00000000"); // seed-theme.ts:125
const QString kWhite = QStringLiteral("#ffffff");

// seed-theme.ts:147-150
double luminance(const QString &hex) {
    const Rgba c = rgba(hex);
    return 0.2126 * toLin(c.r) + 0.7152 * toLin(c.g) + 0.0722 * toLin(c.b);
}

// seed-theme.ts:162-165 onAccent
QString onAccent(const QString &accent) {
    const Lch a = hexOklch(accent);
    return oklchHex(a.l < 0.68 ? 0.985 : 0.17, a.c * 0.12, a.h);
}

// seed-theme.ts:168-171 STATE: semantic colours at fixed hues, lightness by mode
QString state(bool dark, int i) {
    static const double d[3][3] = {{0.76, 0.14, 152}, {0.8, 0.13, 78}, {0.69, 0.17, 24}};
    static const double l[3][3] = {{0.55, 0.15, 152}, {0.62, 0.14, 70}, {0.56, 0.2, 25}};
    const double *v = dark ? d[i] : l[i];
    return oklchHex(v[0], v[1], v[2]);
}

// seed-theme.ts:217-226 readableMuted
QString readableMuted(const QString &fg, const QString &sheet, const QString &card, double p) {
    double q = p;
    QString c = mixOklab(fg, q, sheet);
    while (q < 1 && std::min(contrastRatio(c, sheet), contrastRatio(c, card)) < 4.6) {
        q = std::min(1.0, q + 0.01);
        c = mixOklab(fg, q, sheet);
    }
    return c;
}

// seed-theme.ts:246-255 STEP / step / hueDist / chartL
constexpr double kStep = 100000;
double step(double x) { return clamp01(x * kStep); }
double hueDist(double a, double b) { return std::min(std::abs(a - b), 360 - std::abs(a - b)); }
double chartL(double sL, double dark, double light, double lift) {
    const double dk = step(0.5 - sL);
    return dk * std::max(dark, sL + lift) + (1 - dk) * std::min(light, sL - lift);
}

} // namespace

const QStringList &keys() {
    static const QStringList k{QStringLiteral("canvas"),  QStringLiteral("sidebar"),    QStringLiteral("sheet"),
                               QStringLiteral("card"),    QStringLiteral("border"),     QStringLiteral("text"),
                               QStringLiteral("textMuted"), QStringLiteral("accent"),   QStringLiteral("accentText"),
                               QStringLiteral("link"),    QStringLiteral("success"),    QStringLiteral("warning"),
                               QStringLiteral("danger"),  QStringLiteral("codeBg")};
    return k;
}

QString normalize(const QString &hex) {
    Rgba c;
    return parse(hex, &c) ? toHex(c) : QString();
}

// seed-theme.ts:131-139 mixOklab: color-mix(in oklab, a p, b), premultiplied alpha as CSS Color 5
QString mixOklab(const QString &a, double p, const QString &b) {
    const Lab A = toLab(rgba(a)), B = toLab(rgba(b));
    const double q = clamp01(p), r = 1 - q;
    const double alpha = A.alpha * q + B.alpha * r;
    if (alpha <= 0)
        return kTransparent;
    auto pre = [&](double x, double y) { return (x * A.alpha * q + y * B.alpha * r) / alpha; };
    return toHex(fromLab({pre(A.L, B.L), pre(A.a, B.a), pre(A.b, B.b), alpha}));
}

// seed-theme.ts:141-145 over
QString over(const QString &fg, const QString &bg) {
    const Rgba f = rgba(fg), b = rgba(bg);
    auto k = [&](double x, double y) { return x * f.a + y * (1 - f.a); };
    return toHex({k(f.r, b.r), k(f.g, b.g), k(f.b, b.b), 1});
}

// seed-theme.ts:153-157 contrastRatio (WCAG 2; a translucent fg is laid over bg first)
double contrastRatio(const QString &fg, const QString &bg) {
    const QString solid = rgba(fg).a < 1 ? over(fg, bg) : fg;
    double x = luminance(solid), y = luminance(bg);
    if (x < y)
        std::swap(x, y);
    return (x + 0.05) / (y + 0.05);
}

// seed-theme.ts:176-179 seedModeOf
bool isDark(const QString &bg) { return toLab(rgba(bg)).L < 0.5; }

// seed-theme.ts:186-213 seedsFrom3
Seeds seedsFrom3(const QString &bgIn, const QString &fgIn, const QString &accentIn, double contrast, const QString &mode) {
    const double k = clampK(contrast);
    const QString bg = toHex(rgba(bgIn)), fg = toHex(rgba(fgIn)), accent = toHex(rgba(accentIn));
    const bool dark = mode.isEmpty() ? isDark(bg) : mode == QLatin1String("dark");
    auto fgMix = [&](double p, const QString &base) { return mixOklab(fg, p, base); };
    const Lch a = hexOklch(accent);
    const double linkL = dark ? std::max(a.l, 0.72) : std::min(a.l, 0.5);
    const QString canvas = dark ? bg : fgMix(0.03 + k * 0.02, bg);
    const QString sheet = dark ? fgMix(0.025 + k * 0.025, bg) : bg;
    const QString card = dark ? fgMix(0.05 + k * 0.035, bg) : mixOklab(kWhite, 0.6, bg);
    Seeds s;
    s[QStringLiteral("canvas")] = canvas;
    s[QStringLiteral("sidebar")] = canvas;
    s[QStringLiteral("sheet")] = sheet;
    s[QStringLiteral("card")] = card;
    s[QStringLiteral("border")] = fgMix(dark ? 0.06 + k * 0.06 : 0.08 + k * 0.06, kTransparent);
    s[QStringLiteral("text")] = fg;
    s[QStringLiteral("textMuted")] = readableMuted(fg, sheet, card, dark ? 0.62 + k * 0.14 : 0.66 + k * 0.14);
    s[QStringLiteral("accent")] = accent;
    s[QStringLiteral("accentText")] = onAccent(accent);
    s[QStringLiteral("link")] = oklchHex(linkL, std::max(a.c, 0.08), std::fmod(a.h + 30, 360));
    s[QStringLiteral("success")] = state(dark, 0);
    s[QStringLiteral("warning")] = state(dark, 1);
    s[QStringLiteral("danger")] = state(dark, 2);
    s[QStringLiteral("codeBg")] = dark ? fgMix(0.015 + k * 0.01, bg) : fgMix(0.04 + k * 0.02, bg);
    return s;
}

// seed-theme.ts:260-282 seedChartColors
QStringList chartColors(const QString &sheet, const QString &accent, const ChartParams &p) {
    if (p.palette.size() < 5)
        return {};
    const double sL = hexOklch(sheet).l;
    const Lch a = hexOklch(accent);
    const double s = step(a.c - p.chromaMin);
    const ChartHue &p1 = p.palette[0];
    QStringList out;
    out << oklchHex(chartL(sL, s * a.l + (1 - s) * p1.dark, s * a.l + (1 - s) * p1.light, p.lift), s * a.c + (1 - s) * p1.c,
                    s * a.h + (1 - s) * p1.h);
    auto near = [&](const ChartHue &q) { return step(p.hueGap - hueDist(a.h, q.h)); };
    const double dTeal = hueDist(a.h, p.palette[1].h), dGreen = hueDist(a.h, p.palette[4].h);
    const double tie[4] = {step(dGreen - dTeal), 1, 1, step(dTeal - dGreen + 1 / kStep)};
    for (int i = 0; i < 4; ++i) {
        const ChartHue &q = p.palette[i + 1];
        const double w = s * near(q) * tie[i];
        out << oklchHex(chartL(sL, q.dark, q.light, p.lift), q.c + w * (p1.c - q.c), q.h + w * (p1.h - q.h));
    }
    return out;
}

// seed-theme.ts:289-344 deriveSeedTokens
Tokens deriveTokens(const Seeds &seeds, double contrast, const ChartParams &p) {
    const double k = clampK(contrast);
    Seeds s;
    for (const QString &key : keys())
        s[key] = toHex(rgba(seeds.value(key)));
    auto text = [&](double q, const QString &base) { return mixOklab(s[QStringLiteral("text")], q, base); };
    const QString &T = s[QStringLiteral("text")], &sheet = s[QStringLiteral("sheet")], &card = s[QStringLiteral("card")],
                  &accent = s[QStringLiteral("accent")], &accentText = s[QStringLiteral("accentText")],
                  &sidebar = s[QStringLiteral("sidebar")], &border = s[QStringLiteral("border")];
    const QString muted = mixOklab(T, std::min(0.3, std::max(0.0, (k - 0.5) * 0.6)), s[QStringLiteral("textMuted")]);
    const QString hover = text(0.04 + k * 0.03, kTransparent);
    const QString selected = text(0.07 + k * 0.05, kTransparent);
    const QStringList chart = chartColors(sheet, accent, p);
    Tokens t;
    t[QStringLiteral("background")] = sheet;
    t[QStringLiteral("foreground")] = T;
    t[QStringLiteral("card")] = card;
    t[QStringLiteral("card-foreground")] = T;
    t[QStringLiteral("popover")] = text(0.02 + k * 0.02, card);
    t[QStringLiteral("popover-foreground")] = T;
    t[QStringLiteral("primary")] = accent;
    t[QStringLiteral("primary-foreground")] = accentText;
    t[QStringLiteral("secondary")] = text(0.05 + k * 0.035, sheet);
    t[QStringLiteral("secondary-foreground")] = T;
    t[QStringLiteral("muted")] = text(0.04 + k * 0.03, sheet);
    t[QStringLiteral("muted-foreground")] = muted;
    t[QStringLiteral("accent")] = hover;
    t[QStringLiteral("accent-foreground")] = T;
    t[QStringLiteral("destructive")] = s[QStringLiteral("danger")];
    t[QStringLiteral("success")] = s[QStringLiteral("success")];
    t[QStringLiteral("warning")] = s[QStringLiteral("warning")];
    t[QStringLiteral("info")] = s[QStringLiteral("link")];
    t[QStringLiteral("border")] = border;
    t[QStringLiteral("input")] = text(0.09 + k * 0.06, kTransparent);
    t[QStringLiteral("ring")] = accent;
    t[QStringLiteral("brand")] = accent;
    t[QStringLiteral("brand-foreground")] = accentText;
    t[QStringLiteral("brand-soft")] = mixOklab(accent, 0.13 + k * 0.06, kTransparent);
    for (int i = 0; i < chart.size(); ++i)
        t[QStringLiteral("chart-%1").arg(i + 1)] = chart[i];
    t[QStringLiteral("sidebar")] = sidebar;
    t[QStringLiteral("sidebar-foreground")] = text(0.82 + k * 0.12, sidebar);
    t[QStringLiteral("sidebar-primary")] = accent;
    t[QStringLiteral("sidebar-primary-foreground")] = accentText;
    t[QStringLiteral("sidebar-accent")] = selected;
    t[QStringLiteral("sidebar-accent-foreground")] = T;
    t[QStringLiteral("sidebar-border")] = border;
    t[QStringLiteral("sidebar-ring")] = accent;
    t[QStringLiteral("canvas")] = s[QStringLiteral("canvas")];
    t[QStringLiteral("code-bg")] = s[QStringLiteral("codeBg")];
    t[QStringLiteral("hx-hover")] = hover;
    t[QStringLiteral("hx-selected")] = selected;
    t[QStringLiteral("hx-border-subtle")] = text(0.05 + k * 0.04, kTransparent);
    t[QStringLiteral("hx-border-strong")] = text(0.15 + k * 0.1, kTransparent);
    t[QStringLiteral("hx-text-faint")] = text(0.32 + k * 0.12, sheet);
    return t;
}

} // namespace hxui::seed
