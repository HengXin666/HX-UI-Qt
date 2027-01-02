// The generated Theme singleton, loaded through the real QML module: every value follows HxThemeEngine's derived
// palette per mode (and changes when a primitive or preset changes), skins, host brand override and the ink picked
// for it, reduced motion zeroing durations, and the icon set. HX-UI 2.30-2.33 tokens: the seed skin against
// tokens.json's `seed` section, the type scale / base size, window material, radius 3xl, settle, blur and shadows.
#include <HxUi/HxUi.h>

#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QSet>
#include <QTest>

class TestTheme : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QObject *theme_ = nullptr;
    QJsonObject tokens_;

    QColor color(const char *name) const { return theme_->property(name).value<QColor>(); }
    static QColor css(const QString &hex) { // CSS #rrggbbaa -> QColor
        QString h = hex.mid(1);
        if (h.size() == 8)
            h = h.right(2) + h.left(6);
        return QColor(QLatin1Char('#') + h);
    }

private slots:
    void initTestCase() {
        QFile f(QStringLiteral(HXUI_TOKENS_JSON));
        QVERIFY(f.open(QIODevice::ReadOnly));
        tokens_ = QJsonDocument::fromJson(f.readAll()).object();
        theme_ = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        QVERIFY2(theme_, "Theme singleton did not load");
    }

    void tokensPerMode() {
        QObject *engine = theme_->property("engine").value<QObject *>();
        QVERIFY(engine);
        for (const QString mode : {QStringLiteral("dark"), QStringLiteral("light")}) {
            theme_->setProperty("mode", mode);
            QCOMPARE(theme_->property("dark").toBool(), mode == QLatin1String("dark"));
            const QVariantMap p = engine->property(mode == QLatin1String("dark") ? "darkPalette" : "lightPalette").toMap();
            QCOMPARE(color("background"), p[QStringLiteral("background")].value<QColor>());
            QCOMPARE(color("mutedForeground"), p[QStringLiteral("textSecondary")].value<QColor>());
            QCOMPARE(color("border"), p[QStringLiteral("border")].value<QColor>());
            QCOMPARE(color("brand"), p[QStringLiteral("accent")].value<QColor>()); // default skin = the theme accent
            QCOMPARE(theme_->property("radiusLg").toInt(), p[QStringLiteral("radiusLg")].toInt());
            QCOMPARE(theme_->property("controlHeight").toInt(), 32);
        }
        // every HX-UI colour token still has its Theme property (the 2.32 shell tokens under the desktop's names)
        const QMap<QString, QString> aliases{{QStringLiteral("hxHover"), QStringLiteral("hover")},
                                             {QStringLiteral("hxSelected"), QStringLiteral("selected")},
                                             {QStringLiteral("hxBorderSubtle"), QStringLiteral("divider")},
                                             {QStringLiteral("hxBorderStrong"), QStringLiteral("borderStrong")},
                                             {QStringLiteral("hxTextFaint"), QStringLiteral("textFaint")},
                                             {QStringLiteral("hxOverlayBg"), QStringLiteral("scrim")}};
        const QJsonObject dark = tokens_[QStringLiteral("colors")].toObject()[QStringLiteral("dark")].toObject();
        for (auto it = dark.begin(); it != dark.end(); ++it) {
            QString name = it.key();
            for (qsizetype i; (i = name.indexOf(QLatin1Char('-'))) >= 0;)
                name = name.left(i) + name.mid(i + 1, 1).toUpper() + name.mid(i + 2);
            name = aliases.value(name, name);
            QVERIFY2(theme_->property(name.toUtf8().constData()).isValid(), qPrintable(name));
        }
    }

    void primitivesRestyle() {
        QObject *engine = theme_->property("engine").value<QObject *>();
        theme_->setProperty("mode", QStringLiteral("dark"));
        QVERIFY(QMetaObject::invokeMethod(engine, "setPrimitive", Q_ARG(QString, QStringLiteral("dark")),
                                          Q_ARG(QString, QStringLiteral("surface")), Q_ARG(QVariant, QStringLiteral("#202020"))));
        QCOMPARE(color("background"), QColor(QStringLiteral("#202020")));
        QVERIFY(QMetaObject::invokeMethod(engine, "setPrimitive", Q_ARG(QString, QStringLiteral("dark")),
                                          Q_ARG(QString, QStringLiteral("density")), Q_ARG(QVariant, QStringLiteral("comfortable"))));
        QCOMPARE(theme_->property("controlHeight").toInt(), 36);
        QVERIFY(QMetaObject::invokeMethod(engine, "applyPreset", Q_ARG(QString, QStringLiteral("HX"))));
        QCOMPARE(color("background"), QColor(QStringLiteral("#181818")));
        QCOMPARE(theme_->property("controlHeight").toInt(), 32);
    }

    void skinsAndOverride() {
        theme_->setProperty("mode", QStringLiteral("dark"));
        theme_->setProperty("skin", QStringLiteral("rose"));
        const QJsonObject rose = tokens_[QStringLiteral("skins")].toObject()[QStringLiteral("rose")].toObject();
        QCOMPARE(color("brand"), css(rose[QStringLiteral("dark")].toObject()[QStringLiteral("brand")].toString()));
        QCOMPARE(color("brandForeground"), QColor(QStringLiteral("#fafafa")));
        // host override (Studio pink) wins over the skin and gets dark ink
        theme_->setProperty("brandOverride", QColor(QStringLiteral("#ff88ff")));
        QCOMPARE(color("brand"), QColor(QStringLiteral("#ff88ff")));
        QCOMPARE(color("brandForeground"), QColor(QStringLiteral("#111114")));
        QCOMPARE(color("chart1"), QColor(QStringLiteral("#ff88ff")));
        theme_->setProperty("brandOverride", QColor(Qt::transparent));
        theme_->setProperty("skin", QStringLiteral("default"));
    }

    void seedPortMatchesHxUi() {
        // seedtheme.cpp is a port of HX-UI seed-theme.ts: the default seeds and every derived token equal tokens.json
        QObject *engine = theme_->property("engine").value<QObject *>();
        const QJsonObject seed = tokens_[QStringLiteral("seed")].toObject();
        QCOMPARE(seed[QStringLiteral("formula")].toString(), QStringLiteral("hx-ui-seed/2"));
        for (const QString mode : {QStringLiteral("dark"), QStringLiteral("light")}) {
            const QJsonObject in = seed[QStringLiteral("input")].toObject()[mode].toObject();
            QVariantMap seeds;
            QVERIFY(QMetaObject::invokeMethod(engine, "seedsFrom3", Q_RETURN_ARG(QVariantMap, seeds),
                                              Q_ARG(QString, in[QStringLiteral("bg")].toString()),
                                              Q_ARG(QString, in[QStringLiteral("fg")].toString()),
                                              Q_ARG(QString, in[QStringLiteral("accent")].toString()), Q_ARG(double, -1)));
            const QJsonObject defaults = seed[QStringLiteral("defaults")].toObject()[mode].toObject();
            QCOMPARE(seeds.size(), defaults.size());
            for (auto it = defaults.begin(); it != defaults.end(); ++it)
                QCOMPARE(seeds.value(it.key()).toString(), it.value().toString());
            QVariantMap derived;
            QVERIFY(QMetaObject::invokeMethod(engine, "seedTokens", Q_RETURN_ARG(QVariantMap, derived),
                                              Q_ARG(bool, mode == QLatin1String("dark")), Q_ARG(QVariantMap, QVariantMap{}),
                                              Q_ARG(double, -1)));
            const QJsonObject want = seed[QStringLiteral("derived")].toObject()[mode].toObject();
            for (auto it = want.begin(); it != want.end(); ++it)
                QCOMPARE(derived.value(it.key()).toString(), it.value().toString());
        }
    }

    void seedSkin() {
        const QJsonObject derived = tokens_[QStringLiteral("seed")].toObject()[QStringLiteral("derived")].toObject();
        QObject *engine = theme_->property("engine").value<QObject *>();
        for (const QString mode : {QStringLiteral("dark"), QStringLiteral("light")}) {
            theme_->setProperty("mode", mode);
            const QColor before = color("background");
            theme_->setProperty("skin", QStringLiteral("seed"));
            const QJsonObject t = derived[mode].toObject();
            auto tok = [&](const char *k) { return css(t[QLatin1String(k)].toString()); };
            QCOMPARE(color("background"), tok("background"));
            QCOMPARE(color("card"), tok("card"));
            QCOMPARE(color("mutedForeground"), tok("muted-foreground"));
            QCOMPARE(color("border"), tok("border"));
            QCOMPARE(color("hover"), tok("hx-hover"));
            QCOMPARE(color("canvas"), tok("canvas"));
            QCOMPARE(color("codeBg"), tok("code-bg"));
            QCOMPARE(color("brand"), tok("brand"));
            for (int i = 1; i <= 5; ++i)
                QCOMPARE(color(qPrintable(QStringLiteral("chart%1").arg(i))), css(t[QStringLiteral("chart-%1").arg(i)].toString()));
            theme_->setProperty("skin", QStringLiteral("default"));
            QCOMPARE(color("background"), before);
        }
        // three colours with a near-grey accent (HX-AIOA's default dark): five distinct series, chart-1 not the grey
        theme_->setProperty("mode", QStringLiteral("dark"));
        theme_->setProperty("seeds", QVariantMap{{QStringLiteral("bg"), QStringLiteral("#18181b")},
                                                 {QStringLiteral("fg"), QStringLiteral("#fafafa")},
                                                 {QStringLiteral("accent"), QStringLiteral("#e4e4e7")}});
        theme_->setProperty("skin", QStringLiteral("seed"));
        QSet<QRgb> series;
        for (int i = 1; i <= 5; ++i)
            series.insert(color(qPrintable(QStringLiteral("chart%1").arg(i))).rgb());
        QCOMPARE(series.size(), 5);
        QVERIFY(color("chart1") != css(QStringLiteral("#e4e4e7")));
        QVERIFY(color("brand") == css(QStringLiteral("#e4e4e7")));
        double ratio = 0;
        QMetaObject::invokeMethod(engine, "contrastRatio", Q_RETURN_ARG(double, ratio), Q_ARG(QColor, color("chart2")),
                                  Q_ARG(QColor, color("background")));
        QVERIFY2(ratio >= 3, qPrintable(QString::number(ratio)));
        theme_->setProperty("skin", QStringLiteral("default"));
        theme_->setProperty("seeds", QVariantMap{});
    }

    void materialSkins() {
        // HX-UI 2.33 quiet / multica: neutrals, ink, borders and semantic colours from tokens.json skins.<name>, the
        // theme's accent kept; component material through skinValue / controlPill; default skin changes nothing
        const QJsonObject skins = tokens_[QStringLiteral("skins")].toObject();
        QCOMPARE(theme_->property("materialSkins").toStringList(), (QStringList{QStringLiteral("quiet"), QStringLiteral("multica")}));
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nItem { property alias card: card; property alias button: button;"
                  " property alias sw: sw; property alias field: field\n"
                  " Card { id: card } Button { id: button; text: \"x\" } ToggleSwitch { id: sw } TextField { id: field } }",
                  QUrl(QStringLiteral("skins.qml")));
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        QObject *card = o->property("card").value<QObject *>();
        QObject *button = o->property("button").value<QObject *>();
        QObject *sw = o->property("sw").value<QObject *>();
        QObject *field = o->property("field").value<QObject *>();
        const int cardRadius = card->property("radius").toInt();
        QCOMPARE(sw->property("implicitWidth").toInt(), 36);
        QCOMPARE(theme_->property("controlPill").toBool(), false);
        for (const QString mode : {QStringLiteral("dark"), QStringLiteral("light")}) {
            theme_->setProperty("mode", mode);
            const QColor accent = color("brand"), before = color("background");
            for (const QString skin : {QStringLiteral("quiet"), QStringLiteral("multica")}) {
                theme_->setProperty("skin", skin);
                const QJsonObject t = skins[skin].toObject()[mode].toObject();
                auto tok = [&](const char *k) { return css(t[QLatin1String(k)].toString()); };
                QCOMPARE(color("background"), tok("background"));
                QCOMPARE(color("foreground"), tok("foreground"));
                QCOMPARE(color("card"), tok("card"));
                QCOMPARE(color("popover"), tok("popover"));
                QCOMPARE(color("mutedForeground"), tok("muted-foreground"));
                QCOMPARE(color("border"), tok("border"));
                QCOMPARE(color("input"), tok("input"));
                QCOMPARE(color("primary"), tok("primary"));
                QCOMPARE(color("canvas"), tok("canvas"));
                QCOMPARE(color("destructive"), tok("destructive"));
                QCOMPARE(color("success"), tok("success"));
                QCOMPARE(color("hover"), tok("hx-hover"));
                QCOMPARE(color("brand"), accent); // orthogonal to the accent
                const bool quiet = skin == QLatin1String("quiet");
                QCOMPARE(theme_->property("controlPill").toBool(), quiet);
                QCOMPARE(card->property("radius").toInt(), quiet ? 24 : cardRadius);
                QCOMPARE(card->property("border").value<QObject *>()->property("width").toDouble() > 0, true);
                QCOMPARE(sw->property("implicitWidth").toInt(), quiet ? 44 : 36);
                QObject *bg = button->property("background").value<QObject *>();
                QCOMPARE(bg->property("radius").toDouble(), quiet ? button->property("height").toDouble() / 2
                                                                    : theme_->property("radiusMd").toDouble());
                QCOMPARE(field->property("placeholderTextColor").value<QColor>(),
                         tok(quiet ? "quiet-faint" : "multica-faint"));
                QVERIFY(!theme_->property("shadowSoft").toList().isEmpty()); // the skin's own (tokens shadow.skins)
            }
            theme_->setProperty("skin", QStringLiteral("default"));
            QCOMPARE(color("background"), before);
            QCOMPARE(card->property("radius").toInt(), cardRadius);
            QCOMPARE(sw->property("implicitWidth").toInt(), 36);
            QCOMPARE(card->property("border").value<QObject *>()->property("width").toDouble(), 0.0);
        }
    }

    void hxUi233Tokens() {
        // unset: the desktop values stay as they were
        QCOMPARE(theme_->property("fontSize").toInt(), 0);
        QCOMPARE(theme_->property("fontBody").toInt(), 14);
        QCOMPARE(theme_->property("fontCaption").toInt(), 12);
        QCOMPARE(theme_->property("shellMaterial").toString(), QString());
        // base size moves every step of the desktop scale by the same difference (HX-UI --hx-font-size)
        theme_->setProperty("fontSize", 15);
        QCOMPARE(theme_->property("fontBody").toInt(), 15);
        QCOMPARE(theme_->property("fontCaption").toInt(), 13);
        QCOMPARE(theme_->property("fontTitle").toInt(), 21);
        QCOMPARE(theme_->property("textBody").toInt(), 15); // the 2.30 scale does not move
        theme_->setProperty("fontSize", 0);
        QCOMPARE(theme_->property("fontBody").toInt(), 14);
        // 2.30 type scale, tracking, glass blur; radius 3xl on the radius primitive; settle
        QCOMPARE(theme_->property("textDisplay").toInt(), 60);
        QCOMPARE(theme_->property("textTitle").toInt(), 34);
        QCOMPARE(theme_->property("textMicro").toInt(), 12);
        QCOMPARE(theme_->property("trackingDisplay").toDouble(), -0.04);
        QCOMPARE(theme_->property("blurGlass").toInt(), 18);
        QCOMPARE(theme_->property("radius3xl").toInt(), 20);
        QCOMPARE(theme_->property("durSettle").toInt(), 260);
        QCOMPARE(theme_->property("shadowFloat").toList().size(), 2);
        // window material: numbers per level from tokens.json material.levels
        theme_->setProperty("shellMaterial", QStringLiteral("glass"));
        const QVariantMap shell = theme_->property("shell").toMap();
        QCOMPARE(shell.value(QStringLiteral("sheetRadius")).toDouble(), 14.0);
        QCOMPARE(shell.value(QStringLiteral("blurSidebar")).toDouble(), 18.0);
        QCOMPARE(shell.value(QStringLiteral("radius")).toDouble(), 10.0);
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nCard {}", QUrl(QStringLiteral("card.qml")));
        QScopedPointer<QObject> card(c.create());
        QVERIFY2(card, qPrintable(c.errorString()));
        QCOMPARE(card->property("radius").toDouble(), 14.0); // HX-UI rounded-xl: 10 + 4
        theme_->setProperty("shellMaterial", QString());
        QCOMPARE(card->property("radius").toInt(), theme_->property("radiusLg").toInt());
    }

    void reducedMotionZeroesDurations() {
        theme_->setProperty("reducedMotion", false);
        QCOMPARE(theme_->property("durFast").toInt(), 120);
        theme_->setProperty("reducedMotion", true);
        QCOMPARE(theme_->property("durFast").toInt(), 0);
        QCOMPARE(theme_->property("durBase").toInt(), 0);
        theme_->setProperty("reducedMotion", false);
    }

    void componentsLoad() {
        // a few components instantiate with the theme (catches QML errors the compiler lets through)
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nItem { Button { text: \"x\"; iconName: \"check\" } Icon { name: \"close\" }"
                  " Avatar { name: \"🎵 miku\" } SelectableTile { title: \"a\"; value: 300 }"
                  " Section { title: \"s\"; Divider {} Inset { Text { text: \"i\" } } Stack { gap: 2 } } Workbench { title: \"w\" } }",
                  QUrl(QStringLiteral("inline.qml")));
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        QObject *icons = engine_.singletonInstance<QObject *>("HxUi", "Icons");
        QVERIFY(icons);
        QVariant path;
        QMetaObject::invokeMethod(icons, "path", Q_RETURN_ARG(QVariant, path), Q_ARG(QVariant, QStringLiteral("close")));
        QVERIFY(path.toString().startsWith(QLatin1Char('M')));
    }
};

QTEST_MAIN(TestTheme)
#include "tst_theme.moc"
