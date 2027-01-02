// The generated Theme singleton, loaded through the real QML module: every value follows HxThemeEngine's derived
// palette per mode (and changes when a primitive or preset changes), skins, host brand override and the ink picked
// for it, reduced motion zeroing durations, and the icon set.
#include <HxUi/HxUi.h>

#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlComponent>
#include <QQmlEngine>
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
        // every HX-UI colour token still has its Theme property
        const QJsonObject dark = tokens_[QStringLiteral("colors")].toObject()[QStringLiteral("dark")].toObject();
        for (auto it = dark.begin(); it != dark.end(); ++it) {
            QString name = it.key();
            for (qsizetype i; (i = name.indexOf(QLatin1Char('-'))) >= 0;)
                name = name.left(i) + name.mid(i + 1, 1).toUpper() + name.mid(i + 2);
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
