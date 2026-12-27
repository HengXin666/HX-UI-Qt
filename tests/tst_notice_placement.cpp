// Notice placement math: screen choice (active window, cursor, gaps, primary, removed screens), the usable area with
// panels on every edge, corner stacking and overflow, layer-shell margins. All in each screen's logical coordinates.
#include <notice/notice_placement.h>

#include <QTest>

using namespace hxui::notice;

namespace {
// The reference desktop: laptop eDP-1 2880x1800 at 1.5x on the left, 27" HDMI-A-3 3840x2160 at 1.7x on the right
// (primary), a 50 px panel at the top of each (KDE Plasma 6 Wayland, logical coordinates)
QList<ScreenDesc> twoScreens() {
    return {
        {QStringLiteral("eDP-1"), QRect(0, 0, 1920, 1200), QRect(0, 50, 1920, 1150), 1.5, false},
        {QStringLiteral("HDMI-A-3"), QRect(1920, 0, 2259, 1271), QRect(1920, 50, 2259, 1221), 1.7, true},
    };
}
Params topRight() { return Params{}; }
} // namespace

class TestNoticePlacement : public QObject {
    Q_OBJECT
private slots:
    void choosesCursorScreen() {
        ScreenHints h;
        h.cursor = QPoint(400, 600);
        QCOMPARE(chooseScreen(twoScreens(), ScreenPolicy::Active, h), 0);
        h.cursor = QPoint(3000, 20);
        QCOMPARE(chooseScreen(twoScreens(), ScreenPolicy::Active, h), 1);
    }
    void activeWindowBeatsCursor() {
        ScreenHints h;
        h.activeWindowScreen = QStringLiteral("eDP-1");
        h.cursor = QPoint(3000, 20);
        QCOMPARE(chooseScreen(twoScreens(), ScreenPolicy::Active, h), 0);
        QCOMPARE(chooseScreen(twoScreens(), ScreenPolicy::Cursor, h), 1); // cursor policy ignores the window
    }
    void fallsBackToPrimary() {
        QCOMPARE(chooseScreen(twoScreens(), ScreenPolicy::Active, {}), 1);
        ScreenHints h;
        h.cursor = QPoint(10, 10);
        QCOMPARE(chooseScreen(twoScreens(), ScreenPolicy::Primary, h), 1);
        QCOMPARE(chooseScreen({}, ScreenPolicy::Active, h), -1);
    }
    void removedScreens() {
        // the active window's screen is gone: its name no longer matches, the cursor (or primary) decides
        QList<ScreenDesc> s = twoScreens();
        s.removeAt(0);
        ScreenHints h;
        h.activeWindowScreen = QStringLiteral("eDP-1");
        QCOMPARE(chooseScreen(s, ScreenPolicy::Active, h), 0);
        // the primary is gone and nothing is primary: the first screen
        QList<ScreenDesc> t = twoScreens();
        t.removeAt(1);
        QCOMPARE(chooseScreen(t, ScreenPolicy::Primary, {}), 0);
        QCOMPARE(layout(t, 1, {QSize(100, 100)}, topRight()).screen, -1); // a stale index lays out nothing
    }
    void cursorInGapPicksNearest() {
        // X11 mixed scale: screens keep native origins, so logical layouts can have gaps
        QList<ScreenDesc> s = {
            {QStringLiteral("eDP-1"), QRect(0, 0, 1920, 1200), QRect(0, 0, 1920, 1200), 1.5, true},
            {QStringLiteral("HDMI-A-3"), QRect(2880, 0, 2259, 1271), QRect(2880, 0, 2259, 1271), 1.7, false},
        };
        ScreenHints h;
        h.cursor = QPoint(2500, 100);
        QCOMPARE(chooseScreen(s, ScreenPolicy::Cursor, h), 1);
        h.cursor = QPoint(2100, 100);
        QCOMPARE(chooseScreen(s, ScreenPolicy::Cursor, h), 0);
    }
    void topRightBelowThePanelOnEachScreen() {
        const QList<ScreenDesc> s = twoScreens();
        const Layout a = layout(s, 0, {QSize(404, 200)}, topRight());
        QCOMPARE(a.window, QRect(1920 - 12 - 404, 50 + 12, 404, 200));
        const Layout b = layout(s, 1, {QSize(404, 200)}, topRight());
        QCOMPARE(b.window, QRect(1920 + 2259 - 12 - 404, 62, 404, 200));
        QCOMPARE(b.maxHeight, 1221 - 24);
        QVERIFY(s.at(1).available.contains(b.window));
    }
    void panelsOnEveryEdge_data() {
        QTest::addColumn<QRect>("available");
        QTest::addColumn<QString>("corner");
        QTest::addColumn<QRect>("expected");
        const QRect g(0, 0, 1920, 1080);
        QTest::newRow("top panel, top-right") << QRect(0, 50, 1920, 1030) << "top-right" << QRect(1508, 62, 400, 100);
        QTest::newRow("bottom panel, bottom-right") << QRect(0, 0, 1920, 1036) << "bottom-right" << QRect(1508, 924, 400, 100);
        QTest::newRow("left panel, top-left") << QRect(60, 0, 1860, 1080) << "top-left" << QRect(72, 12, 400, 100);
        QTest::newRow("right panel, top-right") << QRect(0, 0, 1876, 1080) << "top-right" << QRect(1464, 12, 400, 100);
        QTest::newRow("left + bottom, bottom-left") << QRect(48, 0, 1872, 1040) << "bottom-left" << QRect(60, 928, 400, 100);
        QTest::newRow("no panels") << g << "top-right" << QRect(1508, 12, 400, 100);
        QTest::newRow("bogus empty available") << QRect() << "top-right" << QRect(1508, 12, 400, 100);
        QTest::newRow("bogus available off screen") << QRect(4000, 0, 1920, 1080) << "top-left" << QRect(12, 12, 400, 100);
    }
    void panelsOnEveryEdge() {
        QFETCH(QRect, available);
        QFETCH(QString, corner);
        QFETCH(QRect, expected);
        Params p;
        p.corner = cornerFromString(corner);
        const ScreenDesc d{QStringLiteral("S"), QRect(0, 0, 1920, 1080), available, 1.0, true};
        QCOMPARE(layout({d}, 0, {QSize(400, 100)}, p).window, expected);
    }
    void negativeOrigins() {
        // a screen left of / above the primary has negative coordinates
        const ScreenDesc d{QStringLiteral("L"), QRect(-1920, -200, 1920, 1080), QRect(-1920, -150, 1920, 1030), 1.25, false};
        QCOMPARE(layout({d}, 0, {QSize(300, 80)}, topRight()).window, QRect(-12 - 300, -150 + 12, 300, 80));
    }
    void panelInsetsPerEdge() {
        const ScreenDesc d{QStringLiteral("S"), QRect(100, 0, 1000, 800), QRect(140, 30, 900, 740), 1.0, false};
        QCOMPARE(panelInsets(d), QMargins(40, 30, 60, 30));
    }
    void stackGrowsAwayFromTheCorner() {
        const QList<QSize> sizes{QSize(380, 100), QSize(300, 150), QSize(380, 120)};
        const Layout l = layout(twoScreens(), 0, sizes, topRight());
        QCOMPARE(l.contentHeight, 100 + 150 + 120 + 16);
        QCOMPARE(l.window, QRect(1920 - 12 - 380, 62, 380, 386));
        QCOMPARE(l.cards.at(0), QRect(1528, 62, 380, 100));       // the oldest keeps the corner
        QCOMPARE(l.cards.at(1), QRect(1528 + 80, 170, 300, 150)); // narrower: aligned to the right edge
        QCOMPARE(l.cards.at(2), QRect(1528, 328, 380, 120));
        QVERIFY(!l.overflow);
        // a newer card leaves the older ones where they were
        const Layout more = layout(twoScreens(), 0, sizes + QList<QSize>{QSize(380, 90)}, topRight());
        for (int i = 0; i < sizes.size(); ++i)
            QCOMPARE(more.cards.at(i), l.cards.at(i));
    }
    void newestAtCornerAndBottomCorners() {
        Params p;
        p.newestAtCorner = true;
        const QList<QSize> sizes{QSize(380, 100), QSize(380, 50)};
        Layout l = layout(twoScreens(), 0, sizes, p);
        QCOMPARE(l.cards.at(1).top(), 62);
        QCOMPARE(l.cards.at(0).top(), 62 + 50 + 8);
        p.newestAtCorner = false;
        p.corner = Corner::BottomRight;
        l = layout(twoScreens(), 0, sizes, p);
        QCOMPARE(l.window.bottom(), 1199 - 12);
        QCOMPARE(l.cards.at(0).bottom(), 1199 - 12); // the oldest at the corner, the stack grows upwards
        QCOMPARE(l.cards.at(1).bottom(), 1199 - 12 - 100 - 8);
    }
    void overflowClampsTheWindow() {
        QList<QSize> sizes;
        for (int i = 0; i < 12; ++i)
            sizes << QSize(380, 120);
        const Layout l = layout(twoScreens(), 0, sizes, topRight());
        QVERIFY(l.overflow);
        QCOMPARE(l.window.height(), 1150 - 24);
        QCOMPARE(l.window.top(), 62);
        QVERIFY(twoScreens().at(0).available.contains(l.window));
    }
    void tooWideIsClamped() {
        const ScreenDesc d{QStringLiteral("S"), QRect(0, 0, 320, 480), QRect(0, 0, 320, 480), 1.0, true};
        const Layout l = layout({d}, 0, {QSize(400, 100)}, topRight());
        QCOMPARE(l.window, QRect(12, 12, 296, 100));
    }
    void layerShellMargins() {
        const ScreenDesc d = twoScreens().at(1);
        QCOMPARE(layerMargins(d, Corner::TopRight, 12, true), QMargins(0, 12, 12, 0));
        QCOMPARE(layerMargins(d, Corner::TopRight, 12, false), QMargins(0, 62, 12, 0));
        QCOMPARE(layerMargins(d, Corner::BottomLeft, 8, false), QMargins(8, 0, 0, 8));
    }
    void namesRoundTrip() {
        for (const char *n : {"top-right", "top-left", "bottom-right", "bottom-left"})
            QCOMPARE(cornerToString(cornerFromString(QLatin1String(n))), QLatin1String(n));
        QCOMPARE(cornerFromString(QStringLiteral("nonsense")), Corner::TopRight);
        QCOMPARE(policyFromString(QStringLiteral("cursor")), ScreenPolicy::Cursor);
        QCOMPARE(policyFromString(QString()), ScreenPolicy::Active);
    }
};

QTEST_GUILESS_MAIN(TestNoticePlacement)
#include "tst_notice_placement.moc"
