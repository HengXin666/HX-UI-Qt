// HxThemeEngine: derivation is deterministic and readable (background = surface, text and accent contrast, density /
// radius / motion tables), presets differ, the hxui-theme-v1 string and file round trip, import validation (bad hex
// rejected with a message and no change, missing fields fall back to the preset, unknown fields ignored, wrong
// prefix / JSON / variant), setPrimitive, and persistence through a QSettings ini file.
#include <theme/oklab.h>
#include <theme/themeengine.h>

#include <QJsonDocument>
#include <QJsonObject>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

using hxui::HxThemeEngine;
using hxui::ThemeVariant;

class TestThemeEngine : public QObject {
    Q_OBJECT

    static QColor col(const QVariantMap &p, const char *key) { return p.value(QLatin1String(key)).value<QColor>(); }
    static QJsonObject payload(const QString &s) {
        return QJsonDocument::fromJson(s.mid(int(qstrlen(HxThemeEngine::kPrefix))).toUtf8()).object();
    }

private slots:
    void deriveIsDeterministic() {
        for (const QString &name : HxThemeEngine::presetNames()) {
            for (const bool dark : {true, false}) {
                const ThemeVariant v = HxThemeEngine::preset(name, dark);
                const QVariantMap a = HxThemeEngine::derive(v), b = HxThemeEngine::derive(v);
                QCOMPARE(a, b);
                QCOMPARE(col(a, "background"), v.surface);
                QCOMPARE(col(a, "textPrimary"), v.ink);
                // readable text levels and a visible accent on the surface
                QVERIFY2(hxui::oklab::contrast(col(a, "textSecondary"), v.surface) >= 4.5, qPrintable(name));
                QVERIFY2(hxui::oklab::contrast(col(a, "accent"), v.surface) >= 3.0, qPrintable(name));
                QVERIFY2(hxui::oklab::contrast(col(a, "link"), v.surface) >= 4.5, qPrintable(name));
                // the sidebar is a different step from the main area, the card too
                QVERIFY(col(a, "sidebar") != v.surface);
                QVERIFY2(col(a, "card") != v.surface, qPrintable(name + (dark ? " dark " : " light ") + col(a, "card").name()));
                for (const char *key : {"hover", "pressed", "selected", "border", "divider", "elevated", "chart2", "chart5",
                                        "successSoft", "latencyFair"})
                    QVERIFY2(a.contains(QLatin1String(key)), key);
            }
        }
    }

    void primitivesDriveNumbers() {
        ThemeVariant v = HxThemeEngine::preset(QStringLiteral("HX"), true);
        QVariantMap p = HxThemeEngine::derive(v);
        QCOMPARE(p[QStringLiteral("controlHeight")].toInt(), 32);
        QCOMPARE(p[QStringLiteral("radiusSm")].toInt(), 6);
        QCOMPARE(p[QStringLiteral("durFast")].toInt(), 120);
        v.density = QStringLiteral("compact");
        v.radius = 0;
        v.motion = QStringLiteral("off");
        p = HxThemeEngine::derive(v);
        QCOMPARE(p[QStringLiteral("controlHeight")].toInt(), 28);
        QCOMPARE(p[QStringLiteral("radiusXl")].toInt(), 0);
        QCOMPARE(p[QStringLiteral("durSlow")].toInt(), 0);
        v.density = QStringLiteral("comfortable");
        v.radius = 100;
        v.motion = QStringLiteral("reduced");
        p = HxThemeEngine::derive(v);
        QCOMPARE(p[QStringLiteral("controlHeight")].toInt(), 36);
        QCOMPARE(p[QStringLiteral("radiusSm")].toInt(), 12);
        QVERIFY(p[QStringLiteral("durBase")].toInt() > 0 && p[QStringLiteral("durBase")].toInt() < 200);
        // more contrast pushes derived fills further from the surface
        ThemeVariant lo = HxThemeEngine::preset(QStringLiteral("HX"), false), hi = lo;
        lo.contrast = 10;
        hi.contrast = 90;
        const double dLo = hxui::oklab::contrast(col(HxThemeEngine::derive(lo), "sidebar"), lo.surface);
        const double dHi = hxui::oklab::contrast(col(HxThemeEngine::derive(hi), "sidebar"), hi.surface);
        QVERIFY(dHi > dLo);
    }

    void presetsDiffer() {
        HxThemeEngine e;
        QCOMPARE(e.presetName(), QStringLiteral("HX"));
        QVERIFY(e.presets().contains(QStringLiteral("High Contrast")));
        const QVariantMap hx = e.darkPalette();
        QSignalSpy changed(&e, &HxThemeEngine::changed);
        QVERIFY(e.applyPreset(QStringLiteral("Midnight")));
        QCOMPARE(changed.count(), 1);
        QVERIFY(e.darkPalette() != hx);
        QVERIFY(!e.modified());
        QVERIFY(!e.applyPreset(QStringLiteral("Nope")));
        QVERIFY(!e.lastError().isEmpty());
    }

    void exportImportRoundTrip() {
        HxThemeEngine a;
        QVERIFY(a.setPrimitive(QStringLiteral("dark"), QStringLiteral("accent"), QStringLiteral("#ff8800")));
        QVERIFY(a.setPrimitive(QStringLiteral("dark"), QStringLiteral("density"), QStringLiteral("compact")));
        QVERIFY(a.setPrimitive(QStringLiteral("dark"), QStringLiteral("semantic.success"), QColor(0x11, 0xaa, 0x55)));
        QVERIFY(a.setPrimitive(QStringLiteral("dark"), QStringLiteral("fonts.ui"), QStringLiteral("Inter")));
        QVERIFY(a.modified());
        a.setName(QStringLiteral("Orange"));
        const QString s = a.exportString(QStringLiteral("dark"));
        QVERIFY(s.startsWith(QLatin1String("hxui-theme-v1:{")));
        QCOMPARE(payload(s)[QStringLiteral("variant")].toString(), QStringLiteral("dark"));

        HxThemeEngine b;
        QVERIFY2(b.importString(s), qPrintable(b.lastError()));
        QCOMPARE(b.name(), QStringLiteral("Orange"));
        QCOMPARE(b.variant(true), a.variant(true));
        QCOMPARE(b.darkPalette(), a.darkPalette());
        QCOMPARE(b.variant(false), HxThemeEngine::preset(QStringLiteral("HX"), false)); // the other variant untouched
        QCOMPARE(b.exportString(QStringLiteral("dark")), s);

        // the chrome primitive travels with the export and is validated
        QVERIFY(s.contains(QLatin1String("\"chrome\":\"codex\"")));
        QVERIFY(a.setPrimitive(QStringLiteral("dark"), QStringLiteral("chrome"), QStringLiteral("vetta")));
        QVERIFY(!a.setPrimitive(QStringLiteral("dark"), QStringLiteral("chrome"), QStringLiteral("aqua")));
        const QString sv = a.exportString(QStringLiteral("dark"));
        QVERIFY(sv.contains(QLatin1String("\"chrome\":\"vetta\"")));
        HxThemeEngine bv;
        QVERIFY2(bv.importString(sv), qPrintable(bv.lastError()));
        QCOMPARE(bv.variant(true), a.variant(true));
        QCOMPARE(HxThemeEngine::preset(QStringLiteral("Vetta"), true).chrome, QStringLiteral("vetta"));

        // file: both variants
        QTemporaryDir dir;
        const QString path = dir.filePath(QStringLiteral("t.json"));
        QVERIFY(a.setPrimitive(QStringLiteral("light"), QStringLiteral("radius"), 80));
        QVERIFY(a.exportFile(path));
        HxThemeEngine c;
        QVERIFY2(c.importFile(QUrl::fromLocalFile(path).toString()), qPrintable(c.lastError()));
        QCOMPARE(c.variant(true), a.variant(true));
        QCOMPARE(c.variant(false), a.variant(false));
    }

    void importValidation() {
        HxThemeEngine e;
        const QVariantMap before = e.darkPalette();
        QSignalSpy changed(&e, &HxThemeEngine::changed);
        // bad hex: rejected whole, message names the field, nothing changes
        QVERIFY(!e.importString(QStringLiteral(R"(hxui-theme-v1:{"variant":"dark","theme":{"accent":"#12","ink":"#ffffff"}})")));
        QVERIFY2(e.lastError().contains(QLatin1String("accent")), qPrintable(e.lastError()));
        QVERIFY(!e.importString(QStringLiteral(R"(hxui-theme-v1:{"variant":"dark","theme":{"semantic":{"danger":"red"}}})")));
        QVERIFY2(e.lastError().contains(QLatin1String("semantic.danger")), qPrintable(e.lastError()));
        QVERIFY(!e.importString(QStringLiteral(R"(hxui-theme-v1:{"variant":"dark","theme":{"density":"huge"}})")));
        QVERIFY(!e.importString(QStringLiteral(R"(hxui-theme-v1:{"variant":"dusk","theme":{}})")));
        QVERIFY(!e.importString(QStringLiteral(R"(codex-theme-v1:{"variant":"dark","theme":{}})")));
        QVERIFY(!e.importString(QStringLiteral("hxui-theme-v1:{not json")));
        QVERIFY(!e.importString(QStringLiteral(R"(hxui-theme-v1:{"variant":"dark"})")));
        QCOMPARE(changed.count(), 0);
        QCOMPARE(e.darkPalette(), before);
        // missing fields fall back to the preset, unknown ones are ignored, out-of-range numbers clamp
        QVERIFY2(e.importString(QStringLiteral(R"(hxui-theme-v1:{"name":"Tiny","variant":"dark","future":1,)"
                                               R"("theme":{"accent":"#f80","contrast":140,"sparkle":true}})")),
                 qPrintable(e.lastError()));
        QVERIFY(e.lastError().isEmpty());
        const ThemeVariant hx = HxThemeEngine::preset(QStringLiteral("HX"), true);
        QCOMPARE(e.variant(true).accent, QColor(QStringLiteral("#ff8800")));
        QCOMPARE(e.variant(true).contrast, 100);
        QCOMPARE(e.variant(true).surface, hx.surface);
        QCOMPARE(e.variant(true).success, hx.success);
        QCOMPARE(e.name(), QStringLiteral("Tiny"));
        // setPrimitive runs the same checks
        QVERIFY(!e.setPrimitive(QStringLiteral("dark"), QStringLiteral("surface"), QStringLiteral("#zzzzzz")));
        QVERIFY(!e.setPrimitive(QStringLiteral("dim"), QStringLiteral("surface"), QStringLiteral("#000000")));
        QVERIFY(!e.setPrimitive(QStringLiteral("light"), QStringLiteral("motion"), QStringLiteral("fast")));
    }

    void persistence() {
        QTemporaryDir dir;
        const QString ini = dir.filePath(QStringLiteral("theme.ini"));
        {
            HxThemeEngine e;
            e.setSettingsFile(ini);
            e.setPersistent(true);
            QVERIFY(e.applyPreset(QStringLiteral("Paper")));
            QVERIFY(e.setPrimitive(QStringLiteral("light"), QStringLiteral("accent"), QStringLiteral("#2266aa")));
        }
        HxThemeEngine f;
        f.setSettingsFile(ini);
        f.setPersistent(true);
        QCOMPARE(f.presetName(), QStringLiteral("Paper"));
        QCOMPARE(f.variant(false).accent, QColor(QStringLiteral("#2266aa")));
        QVERIFY(f.modified());
        f.reset();
        QVERIFY(!f.modified());
    }
};

QTEST_GUILESS_MAIN(TestThemeEngine)
#include "tst_themeengine.moc"
