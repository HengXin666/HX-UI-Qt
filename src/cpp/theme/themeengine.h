// HxThemeEngine: the runtime theme. A theme is a set of primitives per variant (dark / light):
//   surface, ink, accent (colours), contrast 0-100, radius 0-100, density compact|standard|comfortable,
//   motion off|reduced|standard, translucentSidebar, sidebarTint (null = derived), glassOpacity 0-100 (null =
//   default), fonts.ui / fonts.mono (null = system),
//   semantic.success / warning / danger / info
// Every semantic value components read (background, sidebar, card, hover, border, text levels, accent soft/ink,
// focus ring, chart palette, radii, spacing, control heights, durations) is derived from them in OKLab, so the
// same primitives always give the same palette. The Theme singleton (src/generated/Theme.qml) binds to
// darkPalette / lightPalette; components never see the engine.
//
// QML (singleton `HxThemeEngine`, also Theme.engine):
//   Theme.engine.applyPreset("Graphite")
//   Theme.engine.setPrimitive("dark", "accent", "#ff8800")      // keys: surface ink accent contrast radius density
//                                                              // motion translucentSidebar fonts.ui fonts.mono
//                                                              // semantic.success|warning|danger|info
//   const s = Theme.engine.exportString("dark")                 // "hxui-theme-v1:{...}"
//   if (!Theme.engine.importString(s)) console.log(Theme.engine.lastError)
//   Theme.engine.exportFile(url) / importFile(url)              // both variants in one JSON file
//   Theme.engine.persistent = true                              // load now, save every change (QSettings)
// Share string: hxui-theme-v1:{"name":..,"variant":"dark"|"light","theme":{primitives}}. On import, missing fields
// fall back to the current preset, unknown fields are ignored, a bad value (e.g. a malformed hex) rejects the whole
// import with a message in lastError and leaves the theme unchanged.
#pragma once

#include <QColor>
#include <QJsonObject>
#include <QObject>
#include <QStringList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace hxui {

struct ThemeVariant {
    QColor surface, ink, accent;
    int contrast = 50;
    int radius = 50;
    QString density = QStringLiteral("standard");
    QString motion = QStringLiteral("standard");
    bool translucentSidebar = false;
    QColor sidebarTint; // invalid (JSON null) = derived from the surface
    int glassOpacity = -1; // 0-100: how much the glass tint covers the backdrop; -1 (JSON null) = the default
    QString material = QStringLiteral("frosted"); // solid (no see-through glass) | frosted | liquid (Liquid Glass)
    QString fontUi, fontMono; // empty = system
    QString chrome = QStringLiteral("codex"); // window chrome: codex (44 px bar, plain switches) | vetta (52 px bar)
    QColor success, warning, danger, info;

    QJsonObject toJson() const;
    // fields missing in `o` come from `fallback`; unknown fields are ignored. Returns false with *error set
    // (naming the field) on a bad value.
    static bool fromJson(const QJsonObject &o, const ThemeVariant &fallback, ThemeVariant *out, QString *error);
    bool operator==(const ThemeVariant &) const = default;
};

class HxThemeEngine : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QVariantMap darkPalette READ darkPalette NOTIFY changed)
    Q_PROPERTY(QVariantMap lightPalette READ lightPalette NOTIFY changed)
    Q_PROPERTY(QVariantMap darkPrimitives READ darkPrimitives NOTIFY changed)
    Q_PROPERTY(QVariantMap lightPrimitives READ lightPrimitives NOTIFY changed)
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY changed)
    Q_PROPERTY(QString presetName READ presetName NOTIFY changed)
    Q_PROPERTY(bool modified READ modified NOTIFY changed)
    Q_PROPERTY(QStringList presets READ presets CONSTANT)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)
    Q_PROPERTY(bool persistent READ persistent WRITE setPersistent NOTIFY persistentChanged)
    // QSettings ini file used when persistent; empty = the application's default QSettings
    Q_PROPERTY(QString settingsFile READ settingsFile WRITE setSettingsFile NOTIFY persistentChanged)
public:
    static constexpr const char *kPrefix = "hxui-theme-v1:";

    explicit HxThemeEngine(QObject *parent = nullptr);

    QVariantMap darkPalette() const { return darkPalette_; }
    QVariantMap lightPalette() const { return lightPalette_; }
    QVariantMap darkPrimitives() const { return dark_.toJson().toVariantMap(); }
    QVariantMap lightPrimitives() const { return light_.toJson().toVariantMap(); }
    QString name() const { return name_; }
    void setName(const QString &name);
    QString presetName() const { return preset_; }
    bool modified() const;
    QStringList presets() const;
    QString lastError() const { return lastError_; }
    bool persistent() const { return persistent_; }
    void setPersistent(bool on);
    QString settingsFile() const { return settingsFile_; }
    void setSettingsFile(const QString &path);

    const ThemeVariant &variant(bool dark) const { return dark ? dark_ : light_; }

    Q_INVOKABLE bool applyPreset(const QString &name);
    Q_INVOKABLE void reset(); // back to the current preset's values
    Q_INVOKABLE bool setPrimitive(const QString &variant, const QString &key, const QVariant &value);
    Q_INVOKABLE QVariant primitive(const QString &variant, const QString &key) const;
    Q_INVOKABLE QVariantMap presetPrimitives(const QString &name, const QString &variant) const;
    Q_INVOKABLE QString exportString(const QString &variant) const;
    Q_INVOKABLE bool importString(const QString &text);
    Q_INVOKABLE bool exportFile(const QString &pathOrUrl);
    Q_INVOKABLE bool importFile(const QString &pathOrUrl);
    // WCAG contrast of two colours (the editor shows it next to the accent)
    Q_INVOKABLE static double contrastRatio(const QColor &a, const QColor &b);

    // HX-UI seed skin (Theme.skin "seed"). `seeds` is {dark: {...}, light: {...}} or one set for both; each set is the
    // three inputs {bg, fg, accent} or any of the 14 seeds (missing ones from HX-UI's defaults); empty = the defaults.
    // contrast 0..1 (-1 = HX-UI's default 0.5). seedTokens: the HX-UI colour tokens by name (as tokens.json);
    // seedPalette: `base` (a palette of this engine) with its colours replaced by the seed derivation.
    Q_INVOKABLE static QVariantMap seedTokens(bool dark, const QVariantMap &seeds, double contrast = -1);
    Q_INVOKABLE static QVariantMap seedsFrom3(const QString &bg, const QString &fg, const QString &accent, double contrast = -1);
    Q_INVOKABLE static QVariantMap seedPalette(const QVariantMap &base, bool dark, const QVariantMap &seeds, double contrast = -1);
    // HX-UI 2.33 material skins (quiet, multica; tokens.json skins): their colour tokens for a variant, and `base`
    // with its neutrals, borders, ink and semantic colours replaced by them; the accent, link and charts stay the
    // theme's (the skins are orthogonal to the accent). An unknown skin returns `base`.
    Q_INVOKABLE static QStringList materialSkins();
    Q_INVOKABLE static QVariantMap skinTokens(bool dark, const QString &skin);
    Q_INVOKABLE static QVariantMap skinPalette(const QVariantMap &base, bool dark, const QString &skin);

    // Pure derivation (deterministic): every palette key Theme.qml reads
    static QVariantMap derive(const ThemeVariant &v);
    // A built-in preset's primitives (HX when the name is unknown)
    static ThemeVariant preset(const QString &name, bool dark);
    static QStringList presetNames();

signals:
    void changed();
    void lastErrorChanged();
    void persistentChanged();

private:
    void commit(); // re-derive, save when persistent, notify
    void fail(const QString &error);
    void load();
    void save() const;
    bool applyVariantJson(const QJsonObject &root, const QString &variantHint, ThemeVariant *dark, ThemeVariant *light);

    ThemeVariant dark_, light_;
    QVariantMap darkPalette_, lightPalette_;
    QString name_, preset_;
    QString lastError_;
    bool persistent_ = false;
    QString settingsFile_;
};

} // namespace hxui
