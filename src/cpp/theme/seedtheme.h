// The seed skin of HX-UI (data-skin="seed"): 14 seed colours per mode derive every colour token, and three colours
// (background, foreground, accent) expand to the 14 seeds. A line-for-line port of HX-UI 2.33.0
// src/hooks/seed-theme.ts (the same formulas as src/styles/seed.css), so a Qt app and the web derive the same sRGB
// values; tst_seedtheme checks them against dist/tokens.json's `seed` section. Pure functions on #rrggbb(aa) strings.
#pragma once

#include <QMap>
#include <QString>
#include <QStringList>
#include <QVector>

namespace hxui::seed {

// canvas sidebar sheet card border text textMuted accent accentText link success warning danger codeBg
const QStringList &keys();

using Seeds = QMap<QString, QString>;  // seed key -> #rrggbb(aa)
using Tokens = QMap<QString, QString>; // HX-UI token name without "--" -> #rrggbb(aa)

struct ChartHue {
    double h = 0, c = 0, dark = 0, light = 0;
};
// the fixed categorical chart palette and its constants (tokens.json seed.chart; SEED_CHART_* in seed-theme.ts)
struct ChartParams {
    QVector<ChartHue> palette;
    double chromaMin = 0.04, hueGap = 30, lift = 0.34;
};

// seed-theme.ts seedModeOf: OKLab L < 0.5 is dark
bool isDark(const QString &bg);
// seed-theme.ts seedsFrom3; mode: "dark" | "light" | "" (from bg)
Seeds seedsFrom3(const QString &bg, const QString &fg, const QString &accent, double contrast, const QString &mode = {});
// seed-theme.ts seedChartColors: five series
QStringList chartColors(const QString &sheet, const QString &accent, const ChartParams &p);
// seed-theme.ts deriveSeedTokens
Tokens deriveTokens(const Seeds &seeds, double contrast, const ChartParams &p);

// helpers shared with the engine (seed-theme.ts mixOklab / over / contrastRatio / toHex)
QString mixOklab(const QString &a, double p, const QString &b);
QString over(const QString &fg, const QString &bg);
double contrastRatio(const QString &fg, const QString &bg);
QString normalize(const QString &hex); // #rrggbb or #rrggbbaa (alpha < 1), lowercase; "" when not a colour

} // namespace hxui::seed
