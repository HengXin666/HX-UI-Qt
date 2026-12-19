// The generated Theme singleton, loaded through the real QML module: token values per mode, skins,
// host brand override and the ink picked for it, reduced motion zeroing durations, and the icon set.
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
        for (const QString mode : {QStringLiteral("dark"), QStringLiteral("light")}) {
            theme_->setProperty("mode", mode);
            QCOMPARE(theme_->property("dark").toBool(), mode == QLatin1String("dark"));
            const QJsonObject c = tokens_[QStringLiteral("colors")].toObject()[mode].toObject();
            QCOMPARE(color("background"), css(c[QStringLiteral("background")].toString()));
            QCOMPARE(color("mutedForeground"), css(c[QStringLiteral("muted-foreground")].toString()));
            QCOMPARE(color("border"), css(c[QStringLiteral("border")].toString()));
            QCOMPARE(color("brand"), css(c[QStringLiteral("brand")].toString()));
            QCOMPARE(theme_->property("radiusLg").toInt(), tokens_[QStringLiteral("radius")].toObject()[QStringLiteral("lg")].toInt());
        }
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
        QCOMPARE(theme_->property("durFast").toInt(), 150);
        theme_->setProperty("reducedMotion", true);
        QCOMPARE(theme_->property("durFast").toInt(), 0);
        QCOMPARE(theme_->property("durBase").toInt(), 0);
        theme_->setProperty("reducedMotion", false);
    }

    void componentsLoad() {
        // a few components instantiate with the theme (catches QML errors the compiler lets through)
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nItem { Button { text: \"x\"; iconName: \"check\" } Icon { name: \"close\" }"
                  " Avatar { name: \"🎵 miku\" } SelectableTile { title: \"a\"; value: 300 } }",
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
