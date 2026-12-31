// VerticalTabBar: keys switch and move tabs, Delete / middle click ask to close, a drag emits moved(from, to)
// once on drop, Ctrl+Tab wraps, and a currentIndex bound to the owner keeps its binding.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestVerticalTabBar : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *bar_ = nullptr;
    QObject *host_ = nullptr;

    QPoint rowCenter(int i) const {
        const qreal step = bar_->property("step").toReal();
        return bar_->mapToScene(QPointF(60, i * step + bar_->property("rowHeight").toReal() / 2)).toPoint();
    }

private slots:
    void init() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 300; height: 400; visible: true
                property int current: 1
                property alias tabs: tabs
                ListModel {
                    id: tabs
                    ListElement { title: "a"; icon: "folder" }
                    ListElement { title: "b"; icon: "folder" }
                    ListElement { title: "c"; icon: "folder" }
                    ListElement { title: "d"; icon: "folder" }
                }
                VerticalTabBar {
                    id: bar
                    objectName: "bar"
                    anchors.fill: parent
                    model: tabs
                    currentIndex: current
                    focus: true
                    onActivated: i => current = i
                    onCloseRequested: i => tabs.remove(i)
                    onMoved: (from, to) => { tabs.move(from, to, 1); current = indexAfterMove(current, from, to); }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        host_ = win_.get();
        bar_ = win_->findChild<QQuickItem *>(QStringLiteral("bar"));
        QVERIFY(bar_);
        bar_->forceActiveFocus();
        QTRY_VERIFY(bar_->hasActiveFocus());
    }
    void cleanup() { win_.reset(); }

    void keysSwitchAndKeepBinding() {
        QSignalSpy activated(bar_, SIGNAL(activated(int)));
        QTest::keyClick(window_, Qt::Key_Down);
        QCOMPARE(bar_->property("currentIndex").toInt(), 2);
        QCOMPARE(activated.count(), 1);
        QTest::keyClick(window_, Qt::Key_End);
        QCOMPARE(bar_->property("currentIndex").toInt(), 3);
        QTest::keyClick(window_, Qt::Key_Down); // past the end: nothing
        QCOMPARE(activated.count(), 2);
        // the owner changes its own value: the bar still follows, so the binding survived
        host_->setProperty("current", 0);
        QCOMPARE(bar_->property("currentIndex").toInt(), 0);
        QTest::keyClick(window_, Qt::Key_Tab, Qt::ControlModifier);
        QCOMPARE(host_->property("current").toInt(), 1);
        QTest::keyClick(window_, Qt::Key_Up);
        QTest::keyClick(window_, Qt::Key_Backtab, Qt::ControlModifier | Qt::ShiftModifier); // wraps to the last
        QCOMPARE(host_->property("current").toInt(), 3);
    }

    void closeByKeyAndMiddleClick() {
        QSignalSpy close(bar_, SIGNAL(closeRequested(int)));
        QTest::keyClick(window_, Qt::Key_Delete);
        QCOMPARE(close.count(), 1);
        QCOMPARE(close.at(0).at(0).toInt(), 1);
        QTRY_COMPARE(bar_->property("count").toInt(), 3); // ListView applies model changes on its next polish
        QTest::mouseClick(window_, Qt::MiddleButton, {}, rowCenter(2));
        QTRY_COMPARE(close.count(), 2);
        QCOMPARE(close.at(1).at(0).toInt(), 2);
        bar_->setProperty("closable", false);
        QTest::keyClick(window_, Qt::Key_Delete);
        QCOMPARE(close.count(), 2);
    }

    void ctrlArrowsMove() {
        QSignalSpy moved(bar_, SIGNAL(moved(int, int)));
        QTest::keyClick(window_, Qt::Key_Down, Qt::ControlModifier);
        QCOMPARE(moved.count(), 1);
        QCOMPARE(moved.at(0).at(0).toInt(), 1);
        QCOMPARE(moved.at(0).at(1).toInt(), 2);
        QCOMPARE(bar_->property("currentIndex").toInt(), 2); // the moved tab stays current
        QCOMPARE(host_->property("current").toInt(), 2);
        QTest::keyClick(window_, Qt::Key_Up, Qt::ControlModifier); // and back
        QCOMPARE(moved.count(), 2);
        QCOMPARE(host_->property("current").toInt(), 1);
    }

    void dragReorders() {
        QSignalSpy moved(bar_, SIGNAL(moved(int, int)));
        const QPoint from = rowCenter(0);
        const QPoint to = rowCenter(2);
        QTest::mousePress(window_, Qt::LeftButton, {}, from);
        for (int k = 1; k <= 10; ++k)
            QTest::mouseMove(window_, from + (to - from) * k / 10);
        QCOMPARE(bar_->property("dragFrom").toInt(), 0);
        QCOMPARE(bar_->property("dragTo").toInt(), 2);
        QCOMPARE(moved.count(), 0); // nothing moves before the drop
        QTest::mouseRelease(window_, Qt::LeftButton, {}, to);
        QCOMPARE(moved.count(), 1);
        QCOMPARE(moved.at(0).at(0).toInt(), 0);
        QCOMPARE(moved.at(0).at(1).toInt(), 2);
        QCOMPARE(bar_->property("dragFrom").toInt(), -1);
        QCOMPARE(host_->property("current").toInt(), 0); // b was current at 1; a moved past it
    }

    void clickActivatesNewRequests() {
        QSignalSpy activated(bar_, SIGNAL(activated(int)));
        QSignalSpy add(bar_, SIGNAL(newRequested()));
        QTest::mouseClick(window_, Qt::LeftButton, {}, rowCenter(3));
        QTRY_COMPARE(activated.count(), 1);
        QCOMPARE(host_->property("current").toInt(), 3);
        QTest::mouseClick(window_, Qt::LeftButton, {}, rowCenter(4)); // the + row after the last tab
        QTRY_COMPARE(add.count(), 1);
    }
};

QTEST_MAIN(TestVerticalTabBar)
#include "tst_verticaltabbar.moc"
