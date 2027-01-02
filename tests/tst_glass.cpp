// Glass material: HxWallpaper parsers (Plasma appletsrc, gsettings values, env override), HxGlassBackdrop's cached
// processing (blur smooths, saturation boosts), the Glass tiers (opaque without a wallpaper or with
// translucentSidebar off, wallpaper with one) and a floating Sidebar inset in an AppWindow.
#include <HxUi/HxUi.h>

#include "glassbackdrop.h"
#include "wallpaper.h"

#include <QImage>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTemporaryDir>
#include <QTest>

class TestGlass : public QObject {
    Q_OBJECT
    QTemporaryDir dir_;
    QString imagePath() {
        const QString p = dir_.filePath(QStringLiteral("w.png"));
        if (!QFile::exists(p)) {
            QImage img(400, 250, QImage::Format_RGB32);
            for (int y = 0; y < img.height(); ++y)
                for (int x = 0; x < img.width(); ++x)
                    img.setPixel(x, y, (x / 20 + y / 20) % 2 ? qRgb(200, 80, 60) : qRgb(60, 90, 200));
            img.save(p);
        }
        return p;
    }

private slots:
    void plasma() {
        const QString cfg = QStringLiteral(
            "[Containments][1]\nlastScreen=1\nwallpaperplugin=org.kde.image\n"
            "[Containments][1][Wallpaper][org.kde.image][General]\nImage=file:///one.png\n"
            "[Containments][7]\nlastScreen=0\nwallpaperplugin=org.kde.image\n"
            "[Containments][7][Wallpaper][org.kde.image][General]\nImage=file:///zero.png\n");
        QCOMPARE(HxWallpaper::fromPlasmaConfig(cfg, 0), QStringLiteral("file:///zero.png"));
        QCOMPARE(HxWallpaper::fromPlasmaConfig(cfg, 1), QStringLiteral("file:///one.png"));
        QCOMPARE(HxWallpaper::fromPlasmaConfig(cfg, 5), QStringLiteral("file:///one.png")); // first one
        QVERIFY(HxWallpaper::fromPlasmaConfig(QStringLiteral("[General]\nImage=x\n")).isEmpty());
    }
    void gsettings() {
        QCOMPARE(HxWallpaper::fromGSettingsValue(QStringLiteral("'file:///usr/share/a.jpg'\n")), QStringLiteral("file:///usr/share/a.jpg"));
    }
    void envOverride() {
        qputenv("HXUI_WALLPAPER", imagePath().toUtf8());
        HxWallpaper w;
        QCOMPARE(w.path(), imagePath());
        QCOMPARE(w.origin(), QStringLiteral("env"));
        qputenv("HXUI_WALLPAPER", dir_.filePath(QStringLiteral("missing.png")).toUtf8());
        w.reload();
        QVERIFY(w.origin() != QStringLiteral("env"));
        qunsetenv("HXUI_WALLPAPER");
    }
    void processing() {
        const QImage a = HxGlassBackdrop::processed(imagePath(), 0.04, 1.0, 0, 200);
        QCOMPARE(a.width(), 200);
        // heavy blur: neighbouring checker squares average out
        const QColor c1 = a.pixelColor(50, 50), c2 = a.pixelColor(57, 50);
        QVERIFY(qAbs(c1.red() - c2.red()) < 40);
        const QImage s = HxGlassBackdrop::processed(imagePath(), 0.04, 1.8, 0, 200);
        QVERIFY(s.pixelColor(50, 50).hsvSaturation() >= a.pixelColor(50, 50).hsvSaturation());
        QVERIFY(HxGlassBackdrop::processed(QStringLiteral("/nope.png"), 0.04, 1.0, 0).isNull());
    }
    void tiersAndFloating() {
        QQmlEngine engine;
        QQmlComponent c(&engine);
        c.setData(QStringLiteral(R"(
            import QtQuick
            import HxUi
            AppWindow {
                width: 900; height: 600; shadow: false; visible: true
                property alias glassA: ga
                property alias glassB: gb
                sidebar: Sidebar { objectName: "sidebar"; floating: true; wallpaper: ""; SidebarItem { text: "a" } }
                Glass { id: ga; width: 100; height: 100; wallpaper: "" }
                Glass { id: gb; width: 100; height: 100; wallpaper: "%1" }
            })").arg(imagePath()).toUtf8(), QUrl());
        QScopedPointer<QObject> win(c.create());
        QVERIFY2(win, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QWindow *>(win.get())));
        auto *ga = win->property("glassA").value<QQuickItem *>();
        auto *gb = win->property("glassB").value<QQuickItem *>();
        QCOMPARE(ga->property("tier").toString(), QStringLiteral("opaque"));
        QTRY_COMPARE(gb->property("tier").toString(), QStringLiteral("wallpaper"));
        auto *side = win->findChild<QQuickItem *>(QStringLiteral("sidebar"));
        const int inset = side->property("inset").toInt();
        QVERIFY(inset > 0);
        QTRY_COMPARE(int(side->y()), inset);
        QTRY_COMPARE(int(side->x()), inset);
        QVERIFY(side->height() < 600 - 2 * inset + 1);
    }
};

QTEST_MAIN(TestGlass)
#include "tst_glass.moc"
