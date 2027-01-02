#include "themeengine.h"

#include "oklab.h"
#include "seedtheme.h"
#include "theme_presets.h"

#include <QFile>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QRegularExpression>
#include <QSettings>
#include <QUrl>

#include <algorithm>
#include <cmath>
#include <memory>

namespace hxui {

namespace {

struct Tables {
    QJsonObject presets, radius, density, motion;
    QStringList order;
    QJsonObject chrome;
    QJsonObject seed; // HX-UI tokens.json `seed`: input, defaults, contrast, chart
    QJsonObject skins; // HX-UI material skins (quiet, multica): colour tokens per variant, CSS #rrggbb[aa]
    seed::ChartParams chart;
};

const Tables &tables() {
    static const Tables t = [] {
        Tables out;
        const QJsonObject root = QJsonDocument::fromJson(QByteArray(tokens::kThemeTables)).object();
        out.presets = root[QStringLiteral("presets")].toObject();
        out.radius = root[QStringLiteral("radius")].toObject();
        out.density = root[QStringLiteral("density")].toObject();
        out.motion = root[QStringLiteral("motion")].toObject();
        out.chrome = root[QStringLiteral("chrome")].toObject();
        out.seed = root[QStringLiteral("seed")].toObject();
        out.skins = root[QStringLiteral("skins")].toObject();
        const QJsonObject chart = out.seed[QStringLiteral("chart")].toObject();
        for (const QJsonValue &v : chart[QStringLiteral("palette")].toArray()) {
            const QJsonObject o = v.toObject();
            out.chart.palette.push_back({o[QStringLiteral("h")].toDouble(), o[QStringLiteral("c")].toDouble(),
                                         o[QStringLiteral("dark")].toDouble(), o[QStringLiteral("light")].toDouble()});
        }
        out.chart.chromaMin = chart[QStringLiteral("chromaMin")].toDouble(0.04);
        out.chart.hueGap = chart[QStringLiteral("hueGap")].toDouble(30);
        out.chart.lift = chart[QStringLiteral("lift")].toDouble(0.34);
        for (const QJsonValue &v : root[QStringLiteral("order")].toArray())
            out.order << v.toString();
        return out;
    }();
    return t;
}

const QStringList kDensities{QStringLiteral("compact"), QStringLiteral("standard"), QStringLiteral("comfortable")};
const QStringList kMotions{QStringLiteral("off"), QStringLiteral("reduced"), QStringLiteral("standard")};
const QStringList kMaterials{QStringLiteral("solid"), QStringLiteral("frosted"), QStringLiteral("liquid")};
const QStringList kChromes{QStringLiteral("codex"), QStringLiteral("vetta")};

QString hex(const QColor &c) { return c.name(QColor::HexRgb); }

// #rgb or #rrggbb only (primitives are opaque)
bool parseHex(const QJsonValue &v, QColor *out) {
    static const QRegularExpression re(QStringLiteral("^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$"));
    if (!v.isString() || !re.match(v.toString()).hasMatch())
        return false;
    *out = QColor(v.toString());
    return out->isValid();
}

QString variantName(bool dark) { return dark ? QStringLiteral("dark") : QStringLiteral("light"); }

QString localPath(const QString &pathOrUrl) {
    const QUrl url(pathOrUrl);
    return url.isLocalFile() ? url.toLocalFile() : pathOrUrl;
}

} // namespace

// ---- ThemeVariant ----

QJsonObject ThemeVariant::toJson() const {
    auto font = [](const QString &f) { return f.isEmpty() ? QJsonValue(QJsonValue::Null) : QJsonValue(f); };
    return {
        {QStringLiteral("surface"), hex(surface)},
        {QStringLiteral("ink"), hex(ink)},
        {QStringLiteral("accent"), hex(accent)},
        {QStringLiteral("contrast"), contrast},
        {QStringLiteral("radius"), radius},
        {QStringLiteral("density"), density},
        {QStringLiteral("motion"), motion},
        {QStringLiteral("translucentSidebar"), translucentSidebar},
        {QStringLiteral("sidebarTint"), sidebarTint.isValid() ? QJsonValue(hex(sidebarTint)) : QJsonValue(QJsonValue::Null)},
        {QStringLiteral("glassOpacity"), glassOpacity < 0 ? QJsonValue(QJsonValue::Null) : QJsonValue(glassOpacity)},
        {QStringLiteral("material"), material},
        {QStringLiteral("chrome"), chrome},
        {QStringLiteral("fonts"), QJsonObject{{QStringLiteral("ui"), font(fontUi)}, {QStringLiteral("mono"), font(fontMono)}}},
        {QStringLiteral("semantic"), QJsonObject{{QStringLiteral("success"), hex(success)},
                                                 {QStringLiteral("warning"), hex(warning)},
                                                 {QStringLiteral("danger"), hex(danger)},
                                                 {QStringLiteral("info"), hex(info)}}},
    };
}

bool ThemeVariant::fromJson(const QJsonObject &o, const ThemeVariant &fallback, ThemeVariant *out, QString *error) {
    ThemeVariant v = fallback;
    auto bad = [error](const QString &field, const QJsonValue &val, const char *want) {
        const QString shown = val.isString() ? QLatin1Char('"') + val.toString() + QLatin1Char('"')
                                             : QString::fromUtf8(QJsonDocument(QJsonArray{val}).toJson(QJsonDocument::Compact)).mid(1).chopped(1);
        *error = QStringLiteral("%1: %2 is not %3").arg(field, shown, QLatin1String(want));
        return false;
    };
    auto colour = [&](const QJsonObject &obj, const QString &key, const QString &field, QColor *dst) {
        if (!obj.contains(key))
            return true;
        if (!parseHex(obj[key], dst))
            return bad(field, obj[key], "a #rrggbb colour");
        return true;
    };
    auto level = [&](const QString &key, int *dst) {
        if (!o.contains(key))
            return true;
        if (!o[key].isDouble())
            return bad(key, o[key], "a number 0-100");
        *dst = std::clamp(int(std::lround(o[key].toDouble())), 0, 100);
        return true;
    };
    auto choice = [&](const QString &key, const QStringList &allowed, QString *dst) {
        if (!o.contains(key))
            return true;
        if (!allowed.contains(o[key].toString()))
            return bad(key, o[key], qPrintable(QStringLiteral("one of ") + allowed.join(QStringLiteral(", "))));
        *dst = o[key].toString();
        return true;
    };
    if (!colour(o, QStringLiteral("surface"), QStringLiteral("surface"), &v.surface)
        || !colour(o, QStringLiteral("ink"), QStringLiteral("ink"), &v.ink)
        || !colour(o, QStringLiteral("accent"), QStringLiteral("accent"), &v.accent)
        || !level(QStringLiteral("contrast"), &v.contrast) || !level(QStringLiteral("radius"), &v.radius)
        || !choice(QStringLiteral("density"), kDensities, &v.density)
        || !choice(QStringLiteral("motion"), kMotions, &v.motion)
        || !choice(QStringLiteral("material"), kMaterials, &v.material)
        || !choice(QStringLiteral("chrome"), kChromes, &v.chrome))
        return false;
    if (o.contains(QStringLiteral("translucentSidebar"))) {
        if (!o[QStringLiteral("translucentSidebar")].isBool())
            return bad(QStringLiteral("translucentSidebar"), o[QStringLiteral("translucentSidebar")], "true or false");
        v.translucentSidebar = o[QStringLiteral("translucentSidebar")].toBool();
    }
    if (o.contains(QStringLiteral("sidebarTint"))) {
        if (o[QStringLiteral("sidebarTint")].isNull())
            v.sidebarTint = QColor();
        else if (!colour(o, QStringLiteral("sidebarTint"), QStringLiteral("sidebarTint"), &v.sidebarTint))
            return false;
    }
    if (o.contains(QStringLiteral("glassOpacity"))) {
        if (o[QStringLiteral("glassOpacity")].isNull())
            v.glassOpacity = -1;
        else if (!level(QStringLiteral("glassOpacity"), &v.glassOpacity))
            return false;
    }
    const QJsonObject fonts = o[QStringLiteral("fonts")].toObject();
    for (const auto &[key, dst] : {std::pair{QStringLiteral("ui"), &v.fontUi}, std::pair{QStringLiteral("mono"), &v.fontMono}}) {
        if (!fonts.contains(key))
            continue;
        const QJsonValue f = fonts[key];
        if (!f.isNull() && !f.isString())
            return bad(QStringLiteral("fonts.") + key, f, "a family name or null");
        *dst = f.toString().trimmed();
    }
    const QJsonObject sem = o[QStringLiteral("semantic")].toObject();
    if (!colour(sem, QStringLiteral("success"), QStringLiteral("semantic.success"), &v.success)
        || !colour(sem, QStringLiteral("warning"), QStringLiteral("semantic.warning"), &v.warning)
        || !colour(sem, QStringLiteral("danger"), QStringLiteral("semantic.danger"), &v.danger)
        || !colour(sem, QStringLiteral("info"), QStringLiteral("semantic.info"), &v.info))
        return false;
    *out = v;
    return true;
}

// ---- derivation ----

QVariantMap HxThemeEngine::derive(const ThemeVariant &v) {
    using namespace oklab;
    const Tables &t = tables();
    const QColor S = v.surface.toRgb(), I = v.ink.toRgb();
    const double sL = fromColor(S).L;
    const bool D = sL < fromColor(I).L; // a dark variant: light ink on a dark surface
    const double c = v.contrast / 100.0;
    const double k = 0.4 + 1.2 * c; // contrast 50 -> 1
    auto step = [&](double x) { return mix(S, I, std::clamp(x * k, 0.0, 1.0)); };
    auto inkA = [&](double a) { return withAlpha(I, std::clamp(a * k, 0.0, 1.0)); };
    // text levels: a fixed share of the way from surface to ink, then up to a readable contrast
    auto text = [&](double share, double minRatio) {
        QColor col = mix(S, I, share);
        for (double s = share; contrast(col, S) < minRatio && s < 1.0; s += 0.02)
            col = mix(S, I, std::min(1.0, s));
        return col;
    };

    QVariantMap p;
    p[QStringLiteral("background")] = S;
    // the sidebar sits a step below the main area (darker on dark, greyer on light); lighter on a pure black
    QColor sidebar = D && sL < 0.08 ? step(0.045) : toColor({std::max(0.0, sL - 0.027 * k), fromColor(S).a, fromColor(S).b});
    if (!D)
        sidebar = step(0.032);
    const bool tinted = v.sidebarTint.isValid(); // a preset's own sidebar colour (e.g. Vetta's blue-grey)
    if (tinted)
        sidebar = v.sidebarTint.toRgb();
    p[QStringLiteral("sidebar")] = v.translucentSidebar ? withAlpha(sidebar, 0.8) : sidebar;
    // glass (the sidebar material): tint over a blurred, saturated backdrop; rim, top highlight, edge, vibrant labels
    p[QStringLiteral("sidebarSolid")] = sidebar;
    p[QStringLiteral("canvas")] = sidebar; // HX-UI --canvas: the window floor behind the sheets (= the sidebar's fill)
    const QColor whiteA(255, 255, 255), blackA(0, 0, 0);
    const double glassA = v.glassOpacity >= 0 ? v.glassOpacity / 100.0 : D ? 0.72 : 0.8;
    const QColor glassBase = tinted ? sidebar : D ? mix(sidebar, blackA, 0.25) : mix(sidebar, whiteA, 0.6);
    p[QStringLiteral("glassTint")] = withAlpha(glassBase, glassA);
    p[QStringLiteral("glassRim")] = withAlpha(whiteA, D ? 0.16 : 0.85);
    p[QStringLiteral("glassRimSoft")] = withAlpha(whiteA, D ? 0.06 : 0.4);
    p[QStringLiteral("glassHighlight")] = withAlpha(whiteA, D ? 0.05 : 0.3);
    p[QStringLiteral("glassEdge")] = withAlpha(blackA, D ? 0.55 : 0.1);
    // liquid material: a bright lit rim, and the lens tint that adapts to the backdrop's luminance
    p[QStringLiteral("glassSpecular")] = withAlpha(whiteA, D ? 0.55 : 0.9);
    // liquid: the luminous band along the top / leading edge, and the soft inner shadow at the rim (thickness)
    p[QStringLiteral("glassGlow")] = withAlpha(whiteA, D ? 0.13 : 0.55);
    p[QStringLiteral("glassInnerShadow")] = withAlpha(blackA, D ? 0.32 : 0.09);
    p[QStringLiteral("glassLensTint")] = withAlpha(mix(glassBase, whiteA, D ? 0.12 : 0.5), D ? 0.18 : 0.22);
    p[QStringLiteral("glassLensTintLight")] = withAlpha(mix(glassBase, blackA, D ? 0.2 : 0.04), D ? 0.24 : 0.12);
    p[QStringLiteral("glassShadow")] = withAlpha(blackA, D ? 0.5 : 0.16);
    p[QStringLiteral("glassLabel")] = withAlpha(I, 0.88);
    p[QStringLiteral("glassLabelSecondary")] = withAlpha(I, 0.5); // measured: Vetta muted labels
    p[QStringLiteral("glassLabelFaint")] = withAlpha(I, 0.4);
    p[QStringLiteral("glassHover")] = withAlpha(I, D ? 0.05 : 0.045);
    p[QStringLiteral("glassSelected")] = withAlpha(I, D ? 0.08 : 0.07); // measured: Vetta's selected row (ink ~8%)
    // the 1 px line between the sidebar and the content plane (opaque: it never doubles over the glass). Codex / Vetta
    // keep it visible on both sides of the seam: at 7 % ink the light glass ran into the white plane with no edge
    p[QStringLiteral("sidebarDivider")] = mix(mix(S, sidebar, 0.5), I, std::clamp((D ? 0.08 : 0.12) * k, 0.0, 1.0));
    // grouped panels: a tiny tonal step above the page (Codex: #181818 -> ~#212121, #ffffff -> ~#fafafa)
    p[QStringLiteral("card")] = step(D ? (sL < 0.08 ? 0.06 : 0.032) : 0.02); // near-black needs a bigger step
    const QColor elevated = D ? step(0.075) : S;
    p[QStringLiteral("elevated")] = elevated;
    // liquid floating panels (command palette, toasts): the glass keeps them readable over busy content
    p[QStringLiteral("glassPanel")] = withAlpha(elevated, D ? 0.78 : 0.8);
    p[QStringLiteral("muted")] = step(D ? 0.06 : 0.045);
    p[QStringLiteral("codeBg")] = p[QStringLiteral("muted")]; // HX-UI --code-bg (= --muted outside the seed skin)
    p[QStringLiteral("neutralAccent")] = step(D ? 0.09 : 0.07);
    p[QStringLiteral("hover")] = inkA(D ? 0.06 : 0.045);
    p[QStringLiteral("pressed")] = inkA(D ? 0.10 : 0.08);
    p[QStringLiteral("selected")] = inkA(D ? 0.085 : 0.065);
    p[QStringLiteral("popoverHover")] = mix(elevated, I, std::clamp((D ? 0.08 : 0.06) * k, 0.0, 1.0));
    p[QStringLiteral("border")] = inkA(D ? 0.075 : 0.085);
    p[QStringLiteral("borderStrong")] = inkA(D ? 0.18 : 0.20);
    p[QStringLiteral("divider")] = inkA(D ? 0.06 : 0.065);
    p[QStringLiteral("input")] = inkA(D ? 0.13 : 0.15);
    p[QStringLiteral("textPrimary")] = I;
    p[QStringLiteral("textSecondary")] = text(0.60 + 0.15 * c, 4.5);
    p[QStringLiteral("textFaint")] = text(0.40 + 0.15 * c, 2.6);
    p[QStringLiteral("primary")] = I;
    p[QStringLiteral("primaryInk")] = S;

    const QColor accent = ensureContrast(v.accent, S, 3.0);
    p[QStringLiteral("accent")] = accent;
    p[QStringLiteral("link")] = ensureContrast(accent, S, 4.5);
    p[QStringLiteral("accentSoft")] = withAlpha(accent, D ? 0.16 : 0.12);
    // solid accent badges and the accent outline of a chosen card (measured on Open Vetta: #5e61f6 fill, #8884fa line)
    const auto shifted = [&](double dL, double kC, double dh) {
        Lch l = toLch(fromColor(accent));
        l.L = std::clamp(l.L + dL, 0.0, 1.0);
        l.C *= kC;
        l.h += dh;
        return toColor(fromLch(l));
    };
    p[QStringLiteral("accentFill")] = D ? shifted(-0.074, 1.15, -3.5) : shifted(-0.03, 1.0, 0);
    p[QStringLiteral("accentLine")] = D ? shifted(0.02, 0.9, 2.5) : accent;
    const QColor white(0xfa, 0xfa, 0xfa), black(0x11, 0x11, 0x14);
    p[QStringLiteral("accentInk")] = contrast(white, accent) >= contrast(black, accent) ? white : black;
    p[QStringLiteral("focusRing")] = accent;
    p[QStringLiteral("scrim")] = withAlpha(QColor(0, 0, 0), D ? 0.6 : 0.32);
    p[QStringLiteral("shadow")] = withAlpha(QColor(0, 0, 0), D ? 0.40 : 0.10); // popups only, faint
    p[QStringLiteral("onSolid")] = white;

    const QColor success = ensureContrast(v.success, S, 3.0), warning = ensureContrast(v.warning, S, 2.2),
                 danger = ensureContrast(v.danger, S, 3.0), info = ensureContrast(v.info, S, 3.0);
    p[QStringLiteral("success")] = success;
    p[QStringLiteral("warning")] = warning;
    p[QStringLiteral("danger")] = danger;
    p[QStringLiteral("info")] = info;
    p[QStringLiteral("successSoft")] = withAlpha(success, 0.14);
    p[QStringLiteral("warningSoft")] = withAlpha(warning, 0.14);
    p[QStringLiteral("infoSoft")] = withAlpha(info, 0.14);
    p[QStringLiteral("dangerSoft")] = withAlpha(danger, 0.14);
    p[QStringLiteral("latencyFair")] = mix(success, warning, 0.5);
    p[QStringLiteral("latencySlow")] = mix(warning, danger, 0.5);
    // chart series after the accent: teal, amber, rose, green at one lightness / chroma
    const double hues[] = {190, 75, 350, 145};
    for (int i = 0; i < 4; ++i)
        p[QStringLiteral("chart%1").arg(i + 2)] = toColor(fromLch({D ? 0.74 : 0.62, 0.12, hues[i]}));

    // numbers
    const double f = v.radius / 50.0;
    for (auto it = t.radius.begin(); it != t.radius.end(); ++it)
        p[it.key()] = int(std::lround(it.value().toDouble() * f));
    const QJsonObject dens = t.density[v.density].toObject().isEmpty() ? t.density[QStringLiteral("standard")].toObject()
                                                                       : t.density[v.density].toObject();
    for (auto it = dens.begin(); it != dens.end(); ++it)
        p[it.key()] = it.value().toInt();
    const double scale = v.motion == QLatin1String("off") ? 0.0
                         : v.motion == QLatin1String("reduced") ? t.motion[QStringLiteral("reducedScale")].toDouble()
                                                               : 1.0;
    for (const char *key : {"durFast", "durBase", "durSlow", "durRipple", "durReveal", "durSettle"})
        p[QLatin1String(key)] = int(std::lround(t.motion[QLatin1String(key)].toDouble() * scale));
    p[QStringLiteral("contrast")] = v.contrast;
    p[QStringLiteral("density")] = v.density;
    p[QStringLiteral("motion")] = v.motion;
    // solid turns the see-through glass off whatever translucentSidebar says
    p[QStringLiteral("translucentSidebar")] = v.translucentSidebar && v.material != QLatin1String("solid");
    p[QStringLiteral("material")] = v.material;
    p[QStringLiteral("fontUi")] = v.fontUi;
    p[QStringLiteral("fontMono")] = v.fontMono;
    p[QStringLiteral("chrome")] = v.chrome;
    const QJsonObject chrome = t.chrome[v.chrome].toObject();
    for (auto it = chrome.begin(); it != chrome.end(); ++it)
        p[it.key()] = it.value().toVariant();
    return p;
}

ThemeVariant HxThemeEngine::preset(const QString &name, bool dark) {
    const Tables &t = tables();
    const QJsonObject hx = t.presets[QStringLiteral("HX")].toObject()[variantName(dark)].toObject();
    ThemeVariant base;
    QString err;
    ThemeVariant::fromJson(hx, ThemeVariant{}, &base, &err);
    if (name == QLatin1String("HX") || !t.presets.contains(name))
        return base;
    ThemeVariant out = base;
    ThemeVariant::fromJson(t.presets[name].toObject()[variantName(dark)].toObject(), base, &out, &err);
    return out;
}

QStringList HxThemeEngine::presetNames() { return tables().order; }

// ---- engine ----

HxThemeEngine::HxThemeEngine(QObject *parent) : QObject(parent) {
    preset_ = name_ = QStringLiteral("HX");
    dark_ = preset(preset_, true);
    light_ = preset(preset_, false);
    darkPalette_ = derive(dark_);
    lightPalette_ = derive(light_);
}

QStringList HxThemeEngine::presets() const { return presetNames(); }

bool HxThemeEngine::modified() const {
    return !(dark_ == preset(preset_, true) && light_ == preset(preset_, false));
}

void HxThemeEngine::setName(const QString &name) {
    if (name == name_ || name.trimmed().isEmpty())
        return;
    name_ = name.trimmed();
    commit();
}

void HxThemeEngine::commit() {
    darkPalette_ = derive(dark_);
    lightPalette_ = derive(light_);
    if (persistent_)
        save();
    emit changed();
}

void HxThemeEngine::fail(const QString &error) {
    lastError_ = error;
    emit lastErrorChanged();
}

bool HxThemeEngine::applyPreset(const QString &name) {
    if (!presetNames().contains(name)) {
        fail(QStringLiteral("unknown preset \"%1\"").arg(name));
        return false;
    }
    preset_ = name_ = name;
    dark_ = preset(name, true);
    light_ = preset(name, false);
    commit();
    return true;
}

void HxThemeEngine::reset() { applyPreset(preset_); }

bool HxThemeEngine::setPrimitive(const QString &variant, const QString &key, const QVariant &value) {
    if (variant != QLatin1String("dark") && variant != QLatin1String("light")) {
        fail(QStringLiteral("variant must be dark or light"));
        return false;
    }
    ThemeVariant &v = variant == QLatin1String("dark") ? dark_ : light_;
    // build a one-field patch and run it through the same validation as an import
    QJsonObject patch;
    QJsonValue val = QJsonValue::fromVariant(value);
    if (value.metaType().id() == QMetaType::QColor)
        val = hex(value.value<QColor>());
    const int dot = key.indexOf(QLatin1Char('.'));
    if (dot > 0)
        patch[key.left(dot)] = QJsonObject{{key.mid(dot + 1), val}};
    else
        patch[key] = val;
    ThemeVariant next;
    QString err;
    if (!ThemeVariant::fromJson(patch, v, &next, &err)) {
        fail(err);
        return false;
    }
    if (next == v)
        return true;
    v = next;
    commit();
    return true;
}

QVariant HxThemeEngine::primitive(const QString &variant, const QString &key) const {
    const QJsonObject o = (variant == QLatin1String("dark") ? dark_ : light_).toJson();
    const int dot = key.indexOf(QLatin1Char('.'));
    return dot > 0 ? o[key.left(dot)].toObject()[key.mid(dot + 1)].toVariant() : o[key].toVariant();
}

QVariantMap HxThemeEngine::presetPrimitives(const QString &name, const QString &variant) const {
    return preset(name, variant == QLatin1String("dark")).toJson().toVariantMap();
}

double HxThemeEngine::contrastRatio(const QColor &a, const QColor &b) { return oklab::contrast(a, b); }

QString HxThemeEngine::exportString(const QString &variant) const {
    const bool dark = variant != QLatin1String("light");
    const QJsonObject o{{QStringLiteral("name"), name_}, {QStringLiteral("variant"), variantName(dark)},
                        {QStringLiteral("theme"), variantName(dark) == QLatin1String("dark") ? dark_.toJson() : light_.toJson()}};
    return QLatin1String(kPrefix) + QString::fromUtf8(QJsonDocument(o).toJson(QJsonDocument::Compact));
}

// root is either {"name","variant","theme"} (one variant) or {"name","variants":{"dark","light"}} (a file)
bool HxThemeEngine::applyVariantJson(const QJsonObject &root, const QString &variantHint, ThemeVariant *dark,
                                     ThemeVariant *light) {
    QString err;
    if (root.contains(QStringLiteral("variants"))) {
        const QJsonObject vs = root[QStringLiteral("variants")].toObject();
        if (!vs.contains(QStringLiteral("dark")) && !vs.contains(QStringLiteral("light"))) {
            fail(QStringLiteral("variants: needs dark and / or light"));
            return false;
        }
        for (const bool d : {true, false}) {
            const QJsonValue val = vs[variantName(d)];
            if (val.isUndefined())
                continue;
            if (!val.isObject() || !ThemeVariant::fromJson(val.toObject(), preset(preset_, d), d ? dark : light, &err)) {
                fail(variantName(d) + QStringLiteral(".") + (err.isEmpty() ? QStringLiteral("theme: not an object") : err));
                return false;
            }
        }
        return true;
    }
    const QJsonValue theme = root[QStringLiteral("theme")];
    if (!theme.isObject()) {
        fail(QStringLiteral("theme: missing or not an object"));
        return false;
    }
    QString which = root.contains(QStringLiteral("variant")) ? root[QStringLiteral("variant")].toString() : variantHint;
    if (which.isEmpty()) { // infer from the colours: a dark surface under light ink is a dark theme
        QColor s, i;
        const QJsonObject th = theme.toObject();
        if (parseHex(th[QStringLiteral("surface")], &s))
            which = oklab::luminance(s) < 0.18 ? QStringLiteral("dark") : QStringLiteral("light");
        else
            which = QStringLiteral("dark");
    }
    if (which != QLatin1String("dark") && which != QLatin1String("light")) {
        fail(QStringLiteral("variant: \"%1\" is not dark or light").arg(which));
        return false;
    }
    const bool d = which == QLatin1String("dark");
    if (!ThemeVariant::fromJson(theme.toObject(), preset(preset_, d), d ? dark : light, &err)) {
        fail(QStringLiteral("theme.") + err);
        return false;
    }
    return true;
}

bool HxThemeEngine::importString(const QString &text) {
    const QString s = text.trimmed();
    if (!s.startsWith(QLatin1String(kPrefix))) {
        fail(QStringLiteral("not a theme string: it must start with %1").arg(QLatin1String(kPrefix)));
        return false;
    }
    QJsonParseError pe;
    const QJsonDocument doc = QJsonDocument::fromJson(s.mid(int(qstrlen(kPrefix))).toUtf8(), &pe);
    if (pe.error != QJsonParseError::NoError || !doc.isObject()) {
        fail(QStringLiteral("bad JSON: %1").arg(pe.error != QJsonParseError::NoError ? pe.errorString() : QStringLiteral("not an object")));
        return false;
    }
    ThemeVariant d = dark_, l = light_;
    if (!applyVariantJson(doc.object(), QString(), &d, &l))
        return false;
    const QString n = doc.object()[QStringLiteral("name")].toString().trimmed();
    if (!n.isEmpty())
        name_ = n;
    dark_ = d;
    light_ = l;
    if (!lastError_.isEmpty()) {
        lastError_.clear();
        emit lastErrorChanged();
    }
    commit();
    return true;
}

bool HxThemeEngine::exportFile(const QString &pathOrUrl) {
    QFile f(localPath(pathOrUrl));
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        fail(QStringLiteral("cannot write %1: %2").arg(f.fileName(), f.errorString()));
        return false;
    }
    const QJsonObject o{{QStringLiteral("$schema"), QStringLiteral("hxui-theme-v1")},
                        {QStringLiteral("name"), name_},
                        {QStringLiteral("variants"), QJsonObject{{QStringLiteral("dark"), dark_.toJson()},
                                                                 {QStringLiteral("light"), light_.toJson()}}}};
    f.write(QJsonDocument(o).toJson(QJsonDocument::Indented));
    return true;
}

bool HxThemeEngine::importFile(const QString &pathOrUrl) {
    QFile f(localPath(pathOrUrl));
    if (!f.open(QIODevice::ReadOnly)) {
        fail(QStringLiteral("cannot read %1: %2").arg(f.fileName(), f.errorString()));
        return false;
    }
    const QString text = QString::fromUtf8(f.readAll()).trimmed();
    if (text.startsWith(QLatin1String(kPrefix)))
        return importString(text);
    // a JSON file: the same checks as a string, the prefix is implied
    return importString(QLatin1String(kPrefix) + text);
}

// ---- persistence ----

void HxThemeEngine::setSettingsFile(const QString &path) {
    if (path == settingsFile_)
        return;
    settingsFile_ = path;
    if (persistent_)
        load();
    emit persistentChanged();
}

void HxThemeEngine::setPersistent(bool on) {
    if (on == persistent_)
        return;
    persistent_ = on;
    if (on)
        load();
    emit persistentChanged();
}

static std::unique_ptr<QSettings> openSettings(const QString &file) {
    return file.isEmpty() ? std::make_unique<QSettings>() : std::make_unique<QSettings>(file, QSettings::IniFormat);
}

void HxThemeEngine::load() {
    auto s = openSettings(settingsFile_);
    s->beginGroup(QStringLiteral("HxUiTheme"));
    const QString p = s->value(QStringLiteral("preset")).toString();
    if (!presetNames().contains(p)) // nothing saved yet: keep the current theme and save it
        return save();
    preset_ = p;
    name_ = s->value(QStringLiteral("name"), p).toString();
    QString err;
    for (const bool d : {true, false}) {
        const QJsonObject o = QJsonDocument::fromJson(s->value(variantName(d)).toByteArray()).object();
        ThemeVariant v;
        if (ThemeVariant::fromJson(o, preset(preset_, d), &v, &err))
            (d ? dark_ : light_) = v;
    }
    darkPalette_ = derive(dark_);
    lightPalette_ = derive(light_);
    emit changed();
}

void HxThemeEngine::save() const {
    auto s = openSettings(settingsFile_);
    s->beginGroup(QStringLiteral("HxUiTheme"));
    s->setValue(QStringLiteral("preset"), preset_);
    s->setValue(QStringLiteral("name"), name_);
    s->setValue(QStringLiteral("dark"), QJsonDocument(dark_.toJson()).toJson(QJsonDocument::Compact));
    s->setValue(QStringLiteral("light"), QJsonDocument(light_.toJson()).toJson(QJsonDocument::Compact));
}


// ---- HX-UI seed skin (seedtheme.cpp, a port of HX-UI src/hooks/seed-theme.ts) ----

namespace {

seed::Seeds seedDefaults(bool dark) {
    seed::Seeds s;
    const QJsonObject d = tables().seed[QStringLiteral("defaults")].toObject()[variantName(dark)].toObject();
    for (const QString &k : seed::keys())
        s[k] = d[k].toString();
    return s;
}

double seedContrastOr(double contrast) {
    return std::isfinite(contrast) && contrast >= 0 ? contrast : tables().seed[QStringLiteral("contrast")].toDouble(0.5);
}

// {bg, fg, accent} expands through seedsFrom3; a partial set of the 14 seeds fills up from the defaults
seed::Seeds seedsFor(bool dark, const QVariantMap &in, double contrast) {
    const QVariantMap m = in.contains(variantName(dark)) ? in[variantName(dark)].toMap() : in;
    if (m.contains(QStringLiteral("bg")) && m.contains(QStringLiteral("fg")) && m.contains(QStringLiteral("accent")))
        return seed::seedsFrom3(m[QStringLiteral("bg")].toString(), m[QStringLiteral("fg")].toString(),
                                m[QStringLiteral("accent")].toString(), contrast, variantName(dark));
    seed::Seeds s = seedDefaults(dark);
    for (const QString &k : seed::keys()) {
        const QString v = seed::normalize(m.value(k).toString());
        if (!v.isEmpty())
            s[k] = v;
    }
    return s;
}

// #rrggbbaa (CSS) -> QColor
QColor cssColor(const QString &hex) {
    const QString h = seed::normalize(hex);
    QColor c(h.left(7));
    if (h.size() == 9)
        c.setAlpha(h.mid(7, 2).toInt(nullptr, 16));
    return c;
}

} // namespace

QVariantMap HxThemeEngine::seedTokens(bool dark, const QVariantMap &seeds, double contrast) {
    const double k = seedContrastOr(contrast);
    const seed::Tokens t = seed::deriveTokens(seedsFor(dark, seeds, k), k, tables().chart);
    QVariantMap out;
    for (auto it = t.begin(); it != t.end(); ++it)
        out[it.key()] = it.value();
    return out;
}

QVariantMap HxThemeEngine::seedsFrom3(const QString &bg, const QString &fg, const QString &accent, double contrast) {
    const seed::Seeds s = seed::seedsFrom3(bg, fg, accent, seedContrastOr(contrast));
    QVariantMap out;
    for (auto it = s.begin(); it != s.end(); ++it)
        out[it.key()] = it.value();
    return out;
}

namespace {

// HX-UI colour tokens (CSS #rrggbb[aa] by token name) laid over a palette of this engine: the one mapping the seed
// skin and the material skins share. keepAccent: the theme's accent, link and charts stay (the material skins are
// orthogonal to the accent, HX-UI src/hooks/theme-script.ts:8; the seed skin derives its own).
QVariantMap tokenPalette(const QVariantMap &base, const QHash<QString, QString> &t, bool keepAccent) {
    using namespace oklab;
    auto c = [&](const char *token) { return cssColor(t.value(QLatin1String(token))); };
    QVariantMap p = base; // numbers, glass and chrome stay the theme's
    const QColor sheet = c("background"), ink = c("foreground"), popover = c("popover");
    p[QStringLiteral("background")] = sheet;
    p[QStringLiteral("card")] = c("card");
    p[QStringLiteral("elevated")] = popover;
    p[QStringLiteral("muted")] = c("muted");
    p[QStringLiteral("neutralAccent")] = c("secondary");
    p[QStringLiteral("hover")] = c("hx-hover");
    p[QStringLiteral("pressed")] = c("hx-selected");
    p[QStringLiteral("selected")] = c("hx-selected");
    p[QStringLiteral("popoverHover")] = cssColor(seed::over(t.value(QStringLiteral("hx-hover")), t.value(QStringLiteral("popover"))));
    p[QStringLiteral("border")] = c("border");
    p[QStringLiteral("borderStrong")] = c("hx-border-strong");
    p[QStringLiteral("divider")] = c("hx-border-subtle");
    p[QStringLiteral("input")] = c("input");
    p[QStringLiteral("textPrimary")] = ink;
    p[QStringLiteral("textSecondary")] = c("muted-foreground");
    p[QStringLiteral("textFaint")] = c("hx-text-faint");
    p[QStringLiteral("primary")] = c("primary");
    p[QStringLiteral("primaryInk")] = c("primary-foreground");
    if (!keepAccent) {
        const QColor accent = c("brand");
        p[QStringLiteral("accent")] = accent;
        p[QStringLiteral("link")] = c("info");
        p[QStringLiteral("accentSoft")] = c("brand-soft");
        p[QStringLiteral("accentFill")] = accent;
        p[QStringLiteral("accentLine")] = accent;
        p[QStringLiteral("accentInk")] = c("brand-foreground");
        for (int i = 1; i <= 5; ++i)
            p[QStringLiteral("chart%1").arg(i)] = cssColor(t.value(QStringLiteral("chart-%1").arg(i)));
    }
    p[QStringLiteral("focusRing")] = c("ring");
    for (const char *key : {"success", "warning", "info"})
        p[QLatin1String(key)] = c(key);
    p[QStringLiteral("danger")] = c("destructive");
    p[QStringLiteral("successSoft")] = withAlpha(c("success"), 0.14);
    p[QStringLiteral("warningSoft")] = withAlpha(c("warning"), 0.14);
    p[QStringLiteral("infoSoft")] = withAlpha(c("info"), 0.14);
    p[QStringLiteral("dangerSoft")] = withAlpha(c("destructive"), 0.14);
    p[QStringLiteral("latencyFair")] = mix(c("success"), c("warning"), 0.5);
    p[QStringLiteral("latencySlow")] = mix(c("warning"), c("destructive"), 0.5);
    const QColor sidebar = c("sidebar");
    p[QStringLiteral("sidebar")] = base.value(QStringLiteral("translucentSidebar")).toBool() ? withAlpha(sidebar, 0.8) : sidebar;
    p[QStringLiteral("sidebarSolid")] = sidebar;
    p[QStringLiteral("canvas")] = c("canvas");
    p[QStringLiteral("codeBg")] = c("code-bg");
    p[QStringLiteral("sidebarDivider")] = cssColor(seed::over(t.value(QStringLiteral("hx-border-subtle")), t.value(QStringLiteral("canvas"))));
    if (t.contains(QStringLiteral("hx-overlay-bg")))
        p[QStringLiteral("scrim")] = c("hx-overlay-bg");
    return p;
}

} // namespace

QVariantMap HxThemeEngine::seedPalette(const QVariantMap &base, bool dark, const QVariantMap &seeds, double contrast) {
    const double k = seedContrastOr(contrast);
    const seed::Tokens t = seed::deriveTokens(seedsFor(dark, seeds, k), k, tables().chart);
    QHash<QString, QString> h;
    for (auto it = t.begin(); it != t.end(); ++it)
        h.insert(it.key(), it.value());
    QVariantMap p = tokenPalette(base, h, false);
    p[QStringLiteral("scrim")] = base.value(QStringLiteral("scrim")); // the seed skin keeps the theme's scrim
    return p;
}

QStringList HxThemeEngine::materialSkins() {
    return tables().skins.keys();
}

QVariantMap HxThemeEngine::skinTokens(bool dark, const QString &skin) {
    QVariantMap out;
    const QJsonObject o = tables().skins[skin].toObject()[variantName(dark)].toObject();
    for (auto it = o.begin(); it != o.end(); ++it)
        out[it.key()] = it.value().toString();
    return out;
}

QVariantMap HxThemeEngine::skinPalette(const QVariantMap &base, bool dark, const QString &skin) {
    const QJsonObject o = tables().skins[skin].toObject()[variantName(dark)].toObject();
    if (o.isEmpty())
        return base; // not a material skin: the theme's palette unchanged
    QHash<QString, QString> h;
    for (auto it = o.begin(); it != o.end(); ++it)
        h.insert(it.key(), it.value().toString());
    return tokenPalette(base, h, true);
}

} // namespace hxui
