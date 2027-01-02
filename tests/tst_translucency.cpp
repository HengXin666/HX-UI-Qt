// Vibrancy plumbing: hxui::prepareTranslucency() asks for an 8-bit alpha channel on every new window (and
// HXUI_TRANSLUCENCY=0 skips it) and AppWindow alone already does for its window; an AppWindow with vibrancy has an alpha surface, paints the content area fully
// opaque and leaves the sidebar translucent for the compositor's blur; the `material` primitive (solid / frosted /
// liquid) and the Frosted / Liquid Glass presets, with Vetta kept faithful (96 %); LiquidGlass builds.
#include <HxUi/HxUi.h>

#include <QImage>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSurfaceFormat>
#include <QTest>

class TestTranslucency : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QVariant eval(const QString &expr) {
        QQmlComponent c(&engine_);
        c.setData(("import QtQuick\nimport HxUi\nQtObject { property var v: " + expr + " }").toUtf8(), QUrl());
        QScopedPointer<QObject> o(c.create());
        return o ? o->property("v") : QVariant();
    }

private slots:
    // vibrancy needs a compositor that blurs; offscreen has none, so the test stands in for one
    void initTestCase() { qputenv("HXUI_FORCE_BLUR", "1"); }
    void helperOff() {
        qputenv("HXUI_TRANSLUCENCY", "0");
        QVERIFY(!hxui::prepareTranslucency());
        QVERIFY(QSurfaceFormat::defaultFormat().alphaBufferSize() <= 0);
        qunsetenv("HXUI_TRANSLUCENCY");
        // even without the helper, AppWindow's color "transparent" makes QQuickWindow::setColor ask for alpha 8
        // before the platform window exists (so a missing alpha buffer is not why KDE showed no blur)
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nAppWindow { width: 400; height: 300 }", QUrl());
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        QCOMPARE(qobject_cast<QWindow *>(o.get())->requestedFormat().alphaBufferSize(), 8);
    }
    void helperSetsAlpha() {
        QVERIFY(hxui::prepareTranslucency());
        QCOMPARE(QSurfaceFormat::defaultFormat().alphaBufferSize(), 8);
        QVERIFY(QQuickWindow::hasDefaultAlphaBuffer());
        QQuickWindow w; // a window created afterwards asks for alpha too
        QCOMPARE(w.requestedFormat().alphaBufferSize(), 8);
    }
    void materialPrimitive() {
        QVERIFY(eval("Theme.engine.presets.indexOf(\"Frosted\") >= 0 && Theme.engine.presets.indexOf(\"Liquid Glass\") >= 0").toBool());
        eval("Theme.engine.applyPreset(\"Vetta\")");
        QCOMPARE(eval("Theme.material").toString(), QStringLiteral("frosted"));
        QVERIFY(qAbs(eval("HxThemeEngine.darkPalette.glassTint").value<QColor>().alphaF() - 0.96) < 0.01); // faithful
        eval("Theme.engine.applyPreset(\"Frosted\")");
        QVERIFY(eval("HxThemeEngine.darkPalette.glassTint").value<QColor>().alphaF() < 0.75);
        eval("Theme.engine.applyPreset(\"Liquid Glass\")");
        QCOMPARE(eval("HxThemeEngine.darkPalette.material").toString(), QStringLiteral("liquid"));
        QVERIFY(eval("HxThemeEngine.darkPalette.translucentSidebar").toBool());
        eval("Theme.engine.setPrimitive(\"dark\", \"material\", \"solid\")");
        QVERIFY(!eval("HxThemeEngine.darkPalette.translucentSidebar").toBool()); // solid: no see-through glass
        eval("Theme.engine.setPrimitive(\"dark\", \"material\", \"chrome\")"); // refused
        QCOMPARE(eval("HxThemeEngine.darkPalette.material").toString(), QStringLiteral("solid"));
        eval("Theme.engine.applyPreset(\"HX\")");
    }
    void opaqueContentTranslucentSidebar() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            AppWindow {
                width: 800; height: 500; shadow: false; visible: true; backdropBlur: true
                Component.onCompleted: Theme.mode = "dark"
                sidebar: Sidebar { objectName: "sidebar"; width: 240; wallpaper: ""; SidebarItem { text: "a" } }
                LiquidGlass { objectName: "lens"; width: 120; height: 40 }
            })", QUrl());
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        auto *win = qobject_cast<QQuickWindow *>(o.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        QVERIFY(win->property("vibrancy").toBool());
        QCOMPARE(win->requestedFormat().alphaBufferSize(), 8);
        QVERIFY(win->findChild<QQuickItem *>(QStringLiteral("lens")));
        QTest::qWait(200);
        const QImage img = win->grabWindow();
        QVERIFY(!img.isNull());
        const qreal dpr = img.devicePixelRatio();
        auto alphaAt = [&](int x, int y) { return qAlpha(img.pixel(int(x * dpr), int(y * dpr))); };
        // the content plane: fully opaque, everywhere off the sidebar
        for (const QPoint p : {QPoint(400, 250), QPoint(780, 480), QPoint(260, 60), QPoint(600, 20)})
            QCOMPARE(alphaAt(p.x(), p.y()), 255);
        // the sidebar column, below its items: only the translucent tint, nothing opaque under it. The offscreen
        // grab has no alpha channel (RGB32, the clear colour reads black), so check the pixel is the premultiplied
        // tint over black rather than alpha: an opaque fill (sidebarSolid / background) would read brighter.
        const QColor tint = eval("HxThemeEngine.darkPalette.glassTint").value<QColor>();
        QVERIFY(tint.alphaF() < 0.99);
        const QRgb px = img.pixel(int(120 * dpr), int(450 * dpr));
        const int want = int(tint.red() * tint.alphaF() + 0.5);
        QVERIFY2(qAbs(qRed(px) - want) <= 3, qPrintable(QStringLiteral("%1 vs %2").arg(qRed(px)).arg(want)));
        if (img.hasAlphaChannel()) // a platform whose grab keeps alpha: the column is translucent
            QVERIFY(qAlpha(px) < 250);
    }
};

QTEST_MAIN(TestTranslucency)
#include "tst_translucency.moc"
