// Sidebar collapse / expand in a non-maximized AppWindow at a fractional scale (QT_SCALE_FACTOR 1.6): at every
// grabbed frame no pixel outside the window's rounded-corner arcs (top-left, bottom-left) is painted, in the
// opaque window and with vibrancy (mainFill); the blur region keeps the full corner radius however narrow the
// column is. HXUI_FRAMES_DIR=<dir> saves each grabbed frame there (evidence).
#include <HxUi/HxUi.h>

#include <QDir>
#include <QImage>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <cmath>

#include "../src/cpp/backdropblur.h"

class TestCollapseCorners : public QObject {
    Q_OBJECT

    // pixels outside the arcs of the frame's left corners (device pixels, 0.75 px antialias allowance)
    static int outside(const QImage &img, double dpr, double margin, double r, double winH) {
        int bad = 0;
        const QRgb bg = img.pixel(1, 1); // the window's background outside the frame (the grab carries no alpha)
        auto differs = [bg](QRgb p) { return std::abs(qRed(p) - qRed(bg)) + std::abs(qGreen(p) - qGreen(bg)) + std::abs(qBlue(p) - qBlue(bg)) > 24; };
        const double rd = r * dpr;
        for (int corner = 0; corner < 2; ++corner) {
            const double cx = (margin + r) * dpr;
            const double cy = corner == 0 ? (margin + r) * dpr : (winH - margin - r) * dpr;
            const int y0 = corner == 0 ? int(margin * dpr) : int(cy);
            const int y1 = corner == 0 ? int(std::ceil(cy)) : int(std::ceil((winH - margin) * dpr));
            for (int y = y0; y < y1 && y < img.height(); ++y)
                for (int x = int(margin * dpr); x < int(std::ceil(cx)); ++x) {
                    const double d = std::hypot(x + 0.5 - cx, y + 0.5 - cy);
                    if (d > rd + 0.75 && differs(img.pixel(x, y)))
                        ++bad;
                }
        }
        return bad;
    }

    void run(bool vibrancy, const QString &tag) {
        QQmlEngine engine;
        QQmlComponent c(&engine);
        c.setData(QByteArray(R"(
            import QtQuick
            import HxUi
            AppWindow {
                width: 760; height: 520; visible: true
                backdropBlur: )") + (vibrancy ? "true" : "false") + R"(
                titleText: "corners"
                sidebar: Sidebar {
                    divider: true
                    SidebarItem { text: "节点"; iconName: "globe"; selected: true }
                    SidebarItem { text: "会话"; iconName: "folder" }
                    footerBar: [ TitleBarButton { iconName: "settings"; kind: "ghost" } ]
                }
                Text { anchors.centerIn: parent; text: "content"; color: Theme.foreground }
            })",
                  QUrl());
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        auto *win = qobject_cast<QQuickWindow *>(o.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        QTest::qWait(100);
        const double dpr = win->effectiveDevicePixelRatio();
        const double margin = o->property("frameMargin").toDouble();
        const double r = o->property("cornerRadius").toDouble();
        QVERIFY(r > 0);
        const QString dir = qEnvironmentVariable("HXUI_FRAMES_DIR");
        if (!dir.isEmpty())
            QDir().mkpath(dir);
        int frame = 0, worst = 0;
        auto grab = [&](const char *phase) {
            const QImage img = win->grabWindow();
            const int bad = outside(img, dpr, margin, r, win->height());
            const double sw = o->property("sidebar").value<QQuickItem *>()->x();
            qInfo("%s %s frame %d: sidebar x %.1f, painted px outside the corner arcs: %d", qPrintable(tag), phase, frame, sw, bad);
            if (!dir.isEmpty())
                img.save(QStringLiteral("%1/%2-%3-%4.png").arg(dir, tag, QLatin1String(phase)).arg(frame, 2, 10, QLatin1Char('0')));
            worst = qMax(worst, bad);
            ++frame;
        };
        grab("rest");
        for (const char *phase : {"collapse", "expand"}) {
            QMetaObject::invokeMethod(o.get(), "toggleSidebar");
            for (int i = 0; i < 7; ++i) {
                QTest::qWait(45);
                grab(phase);
            }
            QTest::qWait(300);
            grab(phase);
        }
        QCOMPARE(worst, 0);
    }

private slots:
    void opaque() { run(false, QStringLiteral("opaque")); }
    void vibrancy() { run(true, QStringLiteral("vibrancy")); }
    // the blur region of a narrowing column keeps the full left radius (no pixel outside the window's arc)
    void blurRegion() {
        const qreal r = 14;
        for (qreal w : {3.0, 9.0, 20.0, 27.0, 120.0}) {
            const QRegion reg = HxBackdropBlur::region(QRectF(0, 0, w, 400), r, false);
            for (const QRect &rc : reg)
                for (int y = rc.top(); y <= rc.bottom(); ++y)
                    for (int x = rc.left(); x <= rc.right(); ++x)
                        if (y < r && x < r)
                            QVERIFY2(std::hypot(x + 0.5 - r, y + 0.5 - r) <= r + 1.0, qPrintable(QStringLiteral("w %1 px %2,%3").arg(w).arg(x).arg(y)));
            QVERIFY(reg.boundingRect().width() == int(std::ceil(w)));
        }
    }
};

QTEST_MAIN(TestCollapseCorners)
#include "tst_collapsecorners.moc"
