// Sidebar in an AppWindow: collapsing and expanding resize the content once (not every animation frame),
// the sidebar keeps its width and ends hidden when collapsed, and reduced motion lands at once.
#include <HxUi/HxUi.h>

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
                width: 900; height: 600; shadow: false; visible: true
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
};

QTEST_MAIN(TestSidebar)
#include "tst_sidebar.moc"
