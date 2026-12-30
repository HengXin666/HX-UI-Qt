// SplitPane: panes split the room by ratio within their minimums, a drag and the arrow keys move the divider,
// double-click and Enter reset, a ratio bound to the owner keeps its binding, and live: false resizes once.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestSplitPane : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *split_ = nullptr;
    QQuickItem *a_ = nullptr;
    QQuickItem *b_ = nullptr;

    QPoint divider() const {
        return split_->mapToScene(QPointF(split_->property("firstSize").toReal() + 0.5, 100)).toPoint();
    }

private slots:
    void init() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 601; height: 300; visible: true
                property real stored: 0.5
                SplitPane {
                    objectName: "split"
                    anchors.fill: parent
                    ratio: stored
                    defaultRatio: 0.25
                    firstMinimum: 100
                    secondMinimum: 200
                    onRatioEdited: r => stored = r
                    Item { objectName: "a" }
                    Item { objectName: "b" }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        split_ = win_->findChild<QQuickItem *>(QStringLiteral("split"));
        a_ = win_->findChild<QQuickItem *>(QStringLiteral("a"));
        b_ = win_->findChild<QQuickItem *>(QStringLiteral("b"));
        QVERIFY(split_ && a_ && b_);
    }
    void cleanup() { win_.reset(); }

    void layoutAndMinimums() {
        QCOMPARE(a_->width(), 300.0);
        QCOMPARE(b_->x(), 301.0);
        QCOMPARE(b_->width(), 300.0);
        QCOMPARE(a_->height(), 300.0);
        win_->setProperty("stored", 0.9); // the second pane keeps its 200 px
        QCOMPARE(b_->width(), 200.0);
        win_->setProperty("stored", 0.0);
        QCOMPARE(a_->width(), 100.0);
        window_->setWidth(201); // less room than both minimums: shrink in proportion 1 : 2
        QTRY_COMPARE(a_->width(), 67.0);
        QCOMPARE(a_->width() + 1 + b_->width(), 201.0);
        split_->setProperty("orientation", Qt::Vertical);
        QCOMPARE(a_->width(), 201.0);
        QCOMPARE(b_->y(), a_->height() + 1);
    }

    void dragKeepsBinding() {
        QSignalSpy edited(split_, SIGNAL(ratioEdited(qreal)));
        const QPoint p = divider();
        QTest::mousePress(window_, Qt::LeftButton, {}, p);
        for (int k = 1; k <= 6; ++k)
            QTest::mouseMove(window_, p + QPoint(10 * k, 0));
        QTest::mouseRelease(window_, Qt::LeftButton, {}, p + QPoint(60, 0));
        QVERIFY(edited.count() > 0);
        QVERIFY(qAbs(a_->width() - 360.0) <= 12.0); // the drag threshold eats a few px of the first move
        // the owner stored it; setting the store again still reaches the pane: the binding survived
        win_->setProperty("stored", 0.5);
        QCOMPARE(a_->width(), 300.0);
    }

    void keysAndReset() {
        QQuickItem *handle = nullptr;
        for (QQuickItem *child : split_->childItems())
            if (child->activeFocusOnTab())
                handle = child;
        QVERIFY(handle);
        handle->forceActiveFocus();
        QTRY_VERIFY(handle->hasActiveFocus());
        QTest::keyClick(window_, Qt::Key_Right);
        QCOMPARE(a_->width(), 316.0);
        QTest::keyClick(window_, Qt::Key_Left, Qt::ShiftModifier);
        QCOMPARE(a_->width(), 252.0);
        QTest::keyClick(window_, Qt::Key_End);
        QCOMPARE(b_->width(), 200.0);
        QTest::keyClick(window_, Qt::Key_Home);
        QCOMPARE(a_->width(), 100.0);
        QTest::keyClick(window_, Qt::Key_Return);
        QCOMPARE(a_->width(), 150.0); // defaultRatio 0.25 of 600
        win_->setProperty("stored", 0.5);
        QTest::mouseDClick(window_, Qt::LeftButton, {}, divider());
        QTRY_COMPARE(a_->width(), 150.0);
    }

    void notLiveResizesOnce() {
        split_->setProperty("live", false);
        QSignalSpy resized(a_, &QQuickItem::widthChanged);
        const QPoint p = divider();
        QTest::mousePress(window_, Qt::LeftButton, {}, p);
        for (int k = 1; k <= 6; ++k)
            QTest::mouseMove(window_, p - QPoint(10 * k, 0));
        QVERIFY(split_->property("guide").toReal() > 0);
        QCOMPARE(resized.count(), 0);
        QTest::mouseRelease(window_, Qt::LeftButton, {}, p - QPoint(60, 0));
        QCOMPARE(resized.count(), 1);
        QCOMPARE(split_->property("guide").toReal(), -1.0);
        QVERIFY(a_->width() < 300.0);
    }
};

QTEST_MAIN(TestSplitPane)
#include "tst_splitpane.moc"
