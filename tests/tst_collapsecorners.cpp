// Sidebar collapse / expand in a non-maximized AppWindow at a fractional scale (QT_SCALE_FACTOR 1.6): at every
// grabbed frame no pixel outside the window's rounded-corner arcs (top-left, bottom-left) is painted, in the
// opaque window and with vibrancy (mainFill); the blur region keeps the full corner radius however narrow the
// column is. HXUI_FRAMES_DIR=<dir> saves each grabbed frame there (evidence). seam(): with vibrancy the joint
// between the translucent sidebar and the content plane is opaque at every frame of a collapse (the content plane's
// left edge and the divider at alpha 255, the divider in Theme.sidebarDivider), grabbed with alpha (over black and
// over white); ctest runs it at QT_SCALE_FACTOR 1.6 and 1.7 (fractional seams).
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
                    footerBar: [ TitleBarButton { iconName: "settings"; variant: "ghost" } ]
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

    // the window's pixels with their alpha: the offscreen grab has no alpha channel, so grab over a black and over a
    // white clear colour; a pixel that changes lets the desktop through (alpha = 255 - the change), an opaque one
    // does not
    static QImage grabAlpha(QQuickWindow *win) {
        const QColor was = win->color();
        win->setColor(Qt::black);
        const QImage over0 = win->grabWindow().convertToFormat(QImage::Format_ARGB32);
        win->setColor(Qt::white);
        const QImage over1 = win->grabWindow().convertToFormat(QImage::Format_ARGB32);
        win->setColor(was);
        if (over0.size() != over1.size())
            return {};
        QImage out = over0;
        for (int y = 0; y < out.height(); ++y)
            for (int x = 0; x < out.width(); ++x) {
                const QRgb a = over0.pixel(x, y), b = over1.pixel(x, y);
                const int change = qMax(qMax(qRed(b) - qRed(a), qGreen(b) - qGreen(a)), qBlue(b) - qBlue(a));
                out.setPixel(x, y, qRgba(qRed(a), qGreen(a), qBlue(a), qBound(0, 255 - change, 255)));
            }
        return out;
    }
    // worst (lowest) alpha of the content plane's left edge and the divider, and of the divider's colour match,
    // on the rows clear of the corner arcs; seamX = the sidebar column's right edge in window coordinates
    struct Seam { int minAlpha = 255; int dividerOff = 0; int gapCols = 0; };
    static Seam measure(const QImage &img, double dpr, double seamX, double top, double bottom, QColor divider, bool hasDivider) {
        Seam s;
        const int sx = qRound(seamX * dpr);
        const int y0 = int(std::ceil(top * dpr)), y1 = int(bottom * dpr);
        for (int x = sx - 2; x < sx + 4; ++x) {
            if (x < 0 || x >= img.width())
                continue;
            bool gap = false;
            for (int y = y0; y < y1; y += 3) {
                const QRgb p = img.pixel(x, y);
                if (x >= sx) { // the content plane side of the joint
                    s.minAlpha = qMin(s.minAlpha, qAlpha(p));
                    gap = gap || qAlpha(p) < 255;
                }
            }
            s.gapCols += gap ? 1 : 0;
        }
        if (hasDivider) { // the device column just left of the seam is the divider: opaque and in its colour
            for (int y = y0; y < y1; y += 3) {
                const QRgb p = img.pixel(sx - 1, y);
                s.minAlpha = qMin(s.minAlpha, qAlpha(p));
                const int d = std::abs(qRed(p) - divider.red()) + std::abs(qGreen(p) - divider.green()) + std::abs(qBlue(p) - divider.blue());
                s.dividerOff = qMax(s.dividerOff, d);
            }
        }
        return s;
    }
    void seamRun(const char *mode) {
        QQmlEngine engine;
        QQmlComponent c(&engine);
        c.setData(QString::fromUtf8(R"(
            import QtQuick
            import HxUi
            AppWindow {
                width: 760; height: 520; visible: true; backdropBlur: true
                Component.onCompleted: { Theme.engine.applyPreset("Frosted"); Theme.mode = "MODE" }
                sidebar: Sidebar {
                    divider: true; wallpaper: ""
                    SidebarItem { text: "节点"; iconName: "globe"; selected: true }
                }
                Rectangle { anchors.fill: parent; color: Theme.background }
            })").replace(QStringLiteral("MODE"), QLatin1String(mode)).toUtf8(), QUrl());
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        auto *win = qobject_cast<QQuickWindow *>(o.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        QVERIFY(o->property("vibrancy").toBool());
        QTest::qWait(150);
        const double dpr = win->effectiveDevicePixelRatio();
        const double margin = o->property("frameMargin").toDouble();
        const double r = o->property("cornerRadius").toDouble();
        auto *side = o->property("sidebar").value<QQuickItem *>();
        QQmlComponent t(&engine);
        t.setData("import QtQuick\nimport HxUi\nQtObject { property color v: Theme.sidebarDivider }", QUrl());
        QScopedPointer<QObject> tok(t.create());
        const QColor divider = tok->property("v").value<QColor>();
        const QString dir = qEnvironmentVariable("HXUI_FRAMES_DIR");
        if (!dir.isEmpty())
            QDir().mkpath(dir);
        int worstAlpha = 255, worstDivider = 0, worstGap = 0, frame = 0;
        auto grab = [&](const char *phase) {
            const QImage img = grabAlpha(win);
            QVERIFY(!img.isNull() && img.hasAlphaChannel());
            const double seamX = side->mapToItem(nullptr, QPointF(side->width(), 0)).x();
            const bool shown = seamX - margin > r; // the divider column is clear of the arcs once past the radius
            if (seamX - margin < 1.5) // collapsed: no joint left
                return;
            const Seam s = measure(img, dpr, qMin(seamX, margin + o->property("width").toDouble()), margin + r + 2, win->height() - margin - r - 2, divider, shown);
            qInfo("seam %s %s frame %d @%.1f: seam x %.2f, min alpha %d, divider colour off %d, see-through columns %d",
                  mode, phase, frame, dpr, seamX, s.minAlpha, s.dividerOff, s.gapCols);
            if (!dir.isEmpty())
                img.save(QStringLiteral("%1/seam-%2-%3-%4.png").arg(dir, QLatin1String(mode), QLatin1String(phase)).arg(frame, 2, 10, QLatin1Char('0')));
            worstAlpha = qMin(worstAlpha, s.minAlpha);
            worstDivider = qMax(worstDivider, s.dividerOff);
            worstGap = qMax(worstGap, s.gapCols);
            ++frame;
        };
        grab("rest");
        QMetaObject::invokeMethod(o.get(), "toggleSidebar");
        for (int i = 0; i < 7; ++i) {
            QTest::qWait(45);
            grab("collapse");
        }
        QTest::qWait(300);
        grab("collapsed");
        QMetaObject::invokeMethod(o.get(), "toggleSidebar");
        QTest::qWait(400);
        grab("expanded");
        QQmlComponent reset(&engine); // the theme engine outlives this window: back to the default look
        reset.setData("import QtQuick\nimport HxUi\nQtObject { Component.onCompleted: { Theme.engine.applyPreset(\"HX\"); Theme.mode = \"dark\" } }", QUrl());
        QScopedPointer<QObject> resetDone(reset.create());
        QCOMPARE(worstGap, 0);
        QCOMPARE(worstAlpha, 255);
        QVERIFY2(worstDivider <= 6, qPrintable(QStringLiteral("divider colour off by %1").arg(worstDivider)));
    }

private slots:
    // vibrancy needs a compositor that blurs; offscreen has none, so the test stands in for one
    void initTestCase() { qputenv("HXUI_FORCE_BLUR", "1"); }
    void opaque() { run(false, QStringLiteral("opaque")); }
    void seamDark() { seamRun("dark"); }
    void seamLight() { seamRun("light"); }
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
