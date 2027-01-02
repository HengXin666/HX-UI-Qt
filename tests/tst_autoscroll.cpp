// HxSmoothScroll middle-button autoscroll: a middle click enters the mode and the view scrolls over time, faster
// the farther the pointer is from the origin, a click or Escape stops it, press-and-drag scrolls while held and
// stops on release, the cursor shows the direction and comes back, and an item that takes the middle button
// itself (a tab closing on middle-click) still gets it.
#include <HxUi/HxUi.h>

#include <QCursor>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <QWheelEvent>

class TestAutoScroll : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *view_ = nullptr;
    qreal y() const { return view_->property("contentY").toReal(); }
    int markers() const {
        return window_->findChildren<QQuickItem *>(QStringLiteral("hxAutoScrollMarker")).size();
    }
    bool idle() const { return markers() == 0 && !QGuiApplication::overrideCursor() && !hxui_current(); }
    static Qt::CursorShape override() {
        return QGuiApplication::overrideCursor() ? QGuiApplication::overrideCursor()->shape() : Qt::BitmapCursor;
    }

private slots:
    void init() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 400; height: 300; visible: true
                property int middles: 0
                Flickable {
                    objectName: "view"; anchors.fill: parent
                    contentWidth: width; contentHeight: 20000
                    HxSmoothScroll.duration: 0
                    MouseArea { x: 0; y: 0; width: 60; height: 40; acceptedButtons: Qt.MiddleButton
                                onClicked: middles += 1 }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        view_ = win_->findChild<QQuickItem *>(QStringLiteral("view"));
        QVERIFY(view_);
    }
    void cleanup() { win_.reset(); }

    void speedCurve() {
        QCOMPARE(hxui_speed(5), 0.0);
        QVERIFY(hxui_speed(40) > hxui_speed(20));
        QVERIFY(hxui_speed(-40) < 0);
        QVERIFY(hxui_speed(100000) <= 4000);
    }

    void clickModeProportionalThenClickStops() {
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QCOMPARE(override(), Qt::SizeVerCursor); // only vertical scrolls
        QTest::qWait(100);
        QCOMPARE(y(), 0.0); // at the origin: dead zone
        QTest::mouseMove(window_, QPoint(200, 140)); // 40 px below
        const qreal y0 = y();
        QTest::qWait(300);
        const qreal near = y() - y0;
        QVERIFY2(near > 0, "scrolls down over time");
        QTest::mouseMove(window_, QPoint(200, 240)); // 140 px below
        const qreal y1 = y();
        QTest::qWait(300);
        const qreal far = y() - y1;
        QVERIFY2(far > near * 2, qPrintable(QStringLiteral("farther is faster: %1 vs %2").arg(far).arg(near)));
        QTest::mouseClick(window_, Qt::LeftButton, {}, QPoint(200, 240));
        const qreal stopped = y();
        QTest::qWait(150);
        QCOMPARE(y(), stopped);
        QVERIFY(!QGuiApplication::overrideCursor()); // cursor back
    }

    void upwardsAndEscape() {
        view_->setProperty("contentY", 5000);
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 200));
        QTest::mouseMove(window_, QPoint(200, 120));
        QTest::qWait(200);
        QVERIFY(y() < 5000);
        QTest::keyClick(window_, Qt::Key_Escape);
        const qreal stopped = y();
        QTest::qWait(150);
        QCOMPARE(y(), stopped);
        QVERIFY(!QGuiApplication::overrideCursor());
    }

    void dragScrollsWhileHeld() {
        QTest::mousePress(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QTest::mouseMove(window_, QPoint(200, 180));
        QTest::qWait(200);
        QVERIFY(y() > 0);
        QTest::mouseRelease(window_, Qt::MiddleButton, {}, QPoint(200, 180));
        const qreal stopped = y();
        QTest::qWait(150);
        QCOMPARE(y(), stopped);
        QVERIFY(!QGuiApplication::overrideCursor());
    }

    void itemKeepsItsMiddleClick() {
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(20, 20));
        QCOMPARE(win_->property("middles").toInt(), 1);
        QVERIFY(!QGuiApplication::overrideCursor()); // not autoscrolling
    }

    // the owner's bug: a second middle click left the marker up and started a second one
    void secondMiddleClickEndsAndRemovesMarker() {
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QCOMPARE(markers(), 1);
        QVERIFY(hxui_current());
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 160));
        QVERIFY(idle());
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 120)); // a third starts exactly one again
        QCOMPARE(markers(), 1);
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 120));
        QVERIFY(idle());
    }

    void middleDoubleClickLeavesNothing() {
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QTest::mouseDClick(window_, Qt::MiddleButton, {}, QPoint(200, 100)); // press + dbl-click + release
        QVERIFY(idle());
    }

    void pressWhileHeldEnds() { // a release lost on the way: the next press still only ends the session
        QTest::mousePress(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QCOMPARE(markers(), 1);
        QTest::mousePress(window_, Qt::LeftButton, {}, QPoint(200, 100));
        QVERIFY(idle());
        QTest::mouseRelease(window_, Qt::LeftButton, {}, QPoint(200, 100));
        QTest::mouseRelease(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QVERIFY(idle());
    }

    void dragReleaseEscWheelRemoveMarker() {
        QTest::mousePress(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QTest::mouseMove(window_, QPoint(200, 180));
        QTest::mouseRelease(window_, Qt::MiddleButton, {}, QPoint(200, 180));
        QVERIFY(idle());
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QTest::keyClick(window_, Qt::Key_Escape);
        QVERIFY(idle());
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QWheelEvent wheel(QPointF(200, 100), QPointF(200, 100), {}, QPoint(0, -120), Qt::NoButton, {},
                          Qt::NoScrollPhase, false);
        QGuiApplication::sendEvent(window_, &wheel);
        QVERIFY(idle());
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        QEvent deact(QEvent::WindowDeactivate);
        QGuiApplication::sendEvent(window_, &deact);
        QVERIFY(idle());
        QTest::mouseClick(window_, Qt::MiddleButton, {}, QPoint(200, 100));
        view_->setVisible(false);
        QVERIFY(idle());
    }

    void oneSessionAcrossViews() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 400; height: 300; visible: true
                Flickable { objectName: "a"; x: 0; width: 200; height: 300; contentHeight: 9000
                            HxSmoothScroll.duration: 0 }
                Flickable { objectName: "b"; x: 200; width: 200; height: 300; contentHeight: 9000
                            HxSmoothScroll.duration: 0 }
            })",
                  QUrl());
        QScopedPointer<QObject> w(c.create());
        QVERIFY2(w, qPrintable(c.errorString()));
        auto *win = qobject_cast<QQuickWindow *>(w.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        auto count = [win] {
            return win->findChildren<QQuickItem *>(QStringLiteral("hxAutoScrollMarker")).size();
        };
        QTest::mouseClick(win, Qt::MiddleButton, {}, QPoint(300, 100)); // b
        QCOMPARE(count(), 1);
        QTest::mouseClick(win, Qt::MiddleButton, {}, QPoint(300, 100)); // ends b, starts nothing
        QCOMPARE(count(), 0);
        QVERIFY(!hxui_current());
        QTest::mouseClick(win, Qt::MiddleButton, {}, QPoint(300, 100));
        QTest::mouseClick(win, Qt::MiddleButton, {}, QPoint(100, 100)); // a press on a: only ends b
        QCOMPARE(count(), 0);
        QVERIFY(!hxui_current());
    }

private:
    static qreal hxui_speed(qreal d);
    static bool hxui_current();
};

#include "../src/cpp/autoscroll.h"
qreal TestAutoScroll::hxui_speed(qreal d) { return hxui::HxAutoScroll::speedFor(d); }
bool TestAutoScroll::hxui_current() { return hxui::HxAutoScroll::current(); }

QTEST_MAIN(TestAutoScroll)
#include "tst_autoscroll.moc"
