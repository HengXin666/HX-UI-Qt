// Sidebar in an AppWindow. overlay: collapsing and expanding resize the content once (not every animation frame),
// the sidebar keeps its width and ends hidden when collapsed, and reduced motion lands at once. reflow (default):
// the column animates, the sidebar moves with its edge and the content ends at full width; the Workbench slides
// in and out on the right the same way.
#include <HxUi/HxUi.h>

#include "backdropblur.h"

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestSidebar : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickItem *sidebar_ = nullptr;
    QQuickItem *content_ = nullptr;

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            AppWindow {
                width: 900; height: 600; shadow: false; visible: true; sidebarMotion: "overlay"
                sidebar: Sidebar { objectName: "sidebar"; SidebarItem { text: "a" } }
                Item { objectName: "content"; anchors.fill: parent }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QWindow *>(win_.get())));
        sidebar_ = win_->findChild<QQuickItem *>(QStringLiteral("sidebar"));
        content_ = win_->findChild<QQuickItem *>(QStringLiteral("content"));
        QVERIFY(sidebar_ && content_);
    }

    void collapseAndExpand() {
        const qreal expanded = content_->width();
        const qreal side = sidebar_->width();
        QCOMPARE(side, sidebar_->property("expandedWidth").toReal());
        QSignalSpy resized(content_, &QQuickItem::widthChanged);

        sidebar_->setProperty("collapsed", true);
        QTRY_COMPARE(content_->width(), expanded + side);
        QVERIFY(sidebar_->isVisible()); // still sliding out: the content took its full width at the start
        QTRY_VERIFY(!sidebar_->isVisible());
        QCOMPARE(resized.count(), 1);
        QCOMPARE(sidebar_->width(), side);

        resized.clear();
        sidebar_->setProperty("collapsed", false);
        QVERIFY(sidebar_->isVisible());
        QTRY_COMPARE(content_->width(), expanded);
        QVERIFY(sidebar_->opacity() < 1.0); // still sliding in over the gap the content already left
        QTRY_COMPARE(sidebar_->opacity(), 1.0);
        QTRY_COMPARE(sidebar_->x(), 0.0);
        QCOMPARE(resized.count(), 1);
    }

    // the blur region: left corners rounded, right edge square; without a compositor blur the window is never left
    // see-through (backdropBlur stays on and means the sampled-wallpaper or opaque tint instead)
    void backdropBlurRegion() {
        const QRegion r = HxBackdropBlur::region(QRectF(0, 0, 100, 200), 16, false);
        QVERIFY(!r.contains(QPoint(0, 0)));
        QVERIFY(!r.contains(QPoint(0, 199)));
        QVERIFY(r.contains(QPoint(99, 0)));
        QVERIFY(r.contains(QPoint(50, 100)));
        QVERIFY(!HxBackdropBlur::region(QRectF(0, 0, 100, 200), 16, true).contains(QPoint(99, 0)));
        QVERIFY(HxBackdropBlur::region(QRectF(), 16, false).isEmpty());
        if (!HxBackdropBlur::compiledIn() && !qEnvironmentVariableIsSet("HXUI_FORCE_BLUR"))
            QVERIFY(!win_->property("vibrancy").toBool());
    }

    void reducedMotionLandsAtOnce() {
        QObject *theme = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        QVERIFY(theme);
        theme->setProperty("reducedMotion", true);
        sidebar_->setProperty("collapsed", true);
        QVERIFY(!sidebar_->isVisible());
        QCOMPARE(sidebar_->x(), -sidebar_->width());
        sidebar_->setProperty("collapsed", false);
        QVERIFY(sidebar_->isVisible());
        QCOMPARE(sidebar_->opacity(), 1.0);
        QCOMPARE(sidebar_->x(), 0.0);
        theme->setProperty("reducedMotion", false);
    }

    void reflowAndWorkbench() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            AppWindow {
                width: 900; height: 600; shadow: false; visible: true
                sidebar: Sidebar { objectName: "side2"; SidebarItem { text: "a" } }
                workbench: Workbench { objectName: "bench"; title: "w"; panelWidth: 300 }
                Item { objectName: "content2"; anchors.fill: parent }
            })",
                  QUrl());
        QScopedPointer<QObject> win(c.create());
        QVERIFY2(win, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QWindow *>(win.get())));
        auto *side = win->findChild<QQuickItem *>(QStringLiteral("side2"));
        auto *content = win->findChild<QQuickItem *>(QStringLiteral("content2"));
        QVERIFY(side && content);
        QVERIFY(side->property("managed").toBool());
        const qreal expanded = content->width();
        QSignalSpy resized(content, &QQuickItem::widthChanged);
        side->setProperty("collapsed", true);
        QTRY_COMPARE(content->width(), expanded + side->width());
        QVERIFY(resized.count() > 1); // the content followed the column, frame by frame
        QCOMPARE(side->x(), -side->width());
        side->setProperty("collapsed", false);
        QTRY_COMPARE(content->width(), expanded);
        QTRY_COMPARE(side->x(), 0.0);

        win->setProperty("workbenchOpen", true);
        QTRY_COMPARE(content->width(), expanded - 300);
        QMetaObject::invokeMethod(win->findChild<QObject *>(QStringLiteral("bench")), "closeRequested");
        QVERIFY(!win->property("workbenchOpen").toBool());
        QTRY_COMPARE(content->width(), expanded);
    }

    void shellMaterialSheet() {
        // Theme.shellMaterial set: the content floats in a sheet with the material's gap (left gap 0 beside the
        // sidebar, HX-UI material.css inset sidebar), the window floor is the canvas; unset: the layout is back
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            AppWindow {
                width: 900; height: 600; shadow: false; visible: true; showTitleBar: false
                sidebar: Sidebar { objectName: "side3"; SidebarItem { text: "a" } }
                Item { objectName: "content3"; anchors.fill: parent }
            })",
                  QUrl());
        QScopedPointer<QObject> win(c.create());
        QVERIFY2(win, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QWindow *>(win.get())));
        auto *side = win->findChild<QQuickItem *>(QStringLiteral("side3"));
        auto *content = win->findChild<QQuickItem *>(QStringLiteral("content3"));
        QVERIFY(side && content);
        QObject *theme = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        auto rectIn = [&](QQuickItem *it) { return it->mapRectToScene(QRectF(0, 0, it->width(), it->height())); };
        const QRectF before = rectIn(content);
        QCOMPARE(win->property("sheeted").toBool(), false);
        QCOMPARE(win->property("sheetGap").toReal(), 0.0);

        theme->setProperty("shellMaterial", QStringLiteral("relief"));
        QCOMPARE(win->property("sheeted").toBool(), true);
        const qreal gap = theme->property("shell").toMap().value(QStringLiteral("sheetGap")).toReal();
        QCOMPARE(win->property("sheetGap").toReal(), gap);
        QTRY_COMPARE(rectIn(content).top(), before.top() + gap);
        QCOMPARE(rectIn(content).left(), before.left()); // beside the sidebar: no left gap
        QCOMPARE(rectIn(content).right(), before.right() - gap);
        QCOMPARE(rectIn(content).bottom(), before.bottom() - gap);
        QCOMPARE(side->property("divider").toBool(), false);

        win->setProperty("sheetGap", 0); // HX-UI 平面: the content on the floor itself
        QTRY_COMPARE(rectIn(content), before);
        win->setProperty("sheetGap", gap);

        theme->setProperty("shellMaterial", QString());
        // no material: the layout is back to the plain one whatever sheetGap holds (a C++ setProperty keeps the
        // default binding, so sheetGap itself follows `sheeted` back to 0 here; a host's QML value would stay)
        QTRY_COMPARE(rectIn(content), before);
    }
};

QTEST_MAIN(TestSidebar)
#include "tst_sidebar.moc"
