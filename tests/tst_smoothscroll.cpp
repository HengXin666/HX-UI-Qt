// HxSmoothScroll: synthetic wheel events on a Page and on plain Flickables. A mouse notch eases to
// wheelScrollLines × lineHeight px (not there at once, exactly there after the animation), rapid notches
// accumulate, the target clamps at the bounds, a touchpad pixelDelta applies 1:1 at once, Shift scrolls sideways,
// an inner view at its edge hands the wheel to the outer one, code moving the view stops the animation, and
// duration 0 (reduced motion) jumps.
#include <HxUi/HxUi.h>

#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStyleHints>
#include <QTest>
#include <QWheelEvent>

class TestSmoothScroll : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;

    QQuickItem *load(const QByteArray &body) {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport QtQuick.Layouts\nimport HxUi\nWindow { width: 400; height: 300; visible: true\n" + body + "\n}",
                  QUrl());
        win_.reset(c.create());
        if (!win_) {
            qWarning() << c.errorString();
            return nullptr;
        }
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        if (!QTest::qWaitForWindowExposed(window_))
            return nullptr;
        return win_->findChild<QQuickItem *>(QStringLiteral("view"));
    }
    void wheel(QPointF at, QPoint angle, QPoint pixel = {}, Qt::KeyboardModifiers mods = Qt::NoModifier,
               Qt::ScrollPhase phase = Qt::NoScrollPhase) {
        QWheelEvent e(at, window_->mapToGlobal(at), pixel, angle, Qt::NoButton, mods, phase, false);
        QGuiApplication::sendEvent(window_, &e);
    }
    static qreal notch() { return QGuiApplication::styleHints()->wheelScrollLines() * 40.0; }
    static qreal y(QQuickItem *v) { return v->property("contentY").toReal(); }
    static qreal x(QQuickItem *v) { return v->property("contentX").toReal(); }

private slots:
    void cleanup() { win_.reset(); }

    // a Page (the library's scrolling page) 3000 px tall
    void pageNotchEasesToTarget() {
        QQuickItem *page = load(R"(Page { objectName: "view"; anchors.fill: parent; padding: 0
                                           Rectangle { Layout.preferredHeight: 3000; Layout.fillWidth: true } })");
        QVERIFY(page);
        QTRY_COMPARE(page->property("contentHeight").toReal(), 3000.0);
        QCOMPARE(page->property("flickDeceleration").toReal(), 4000.0);
        QCOMPARE(page->property("maximumFlickVelocity").toReal(), 7000.0);
        wheel({200, 150}, {0, -120});
        QVERIFY2(y(page) < notch(), "a notch eases, it does not jump");
        QTRY_COMPARE(y(page), notch());
        // three quick notches accumulate onto the moving target, never overshooting it
        wheel({200, 150}, {0, -120});
        QTest::qWait(30);
        wheel({200, 150}, {0, -120});
        wheel({200, 150}, {0, -120});
        qreal peak = 0;
        QTRY_VERIFY((peak = std::max(peak, y(page)), y(page) == 4 * notch()));
        QVERIFY(peak <= 4 * notch());
        // back up past the top: clamps at 0
        for (int i = 0; i < 10; ++i)
            wheel({200, 150}, {0, 120});
        QTRY_COMPARE(y(page), 0.0);
        // far past the bottom: clamps at contentHeight - height
        for (int i = 0; i < 40; ++i)
            wheel({200, 150}, {0, -120});
        QTRY_COMPARE(y(page), 3000.0 - 300.0);
        QTest::qWait(300);
        QCOMPARE(y(page), 2700.0);
    }

    void touchpadAppliesAtOnce() {
        QQuickItem *page = load(R"(Page { objectName: "view"; anchors.fill: parent; padding: 0
                                           Rectangle { Layout.preferredHeight: 3000; Layout.fillWidth: true } })");
        QVERIFY(page);
        QTRY_COMPARE(page->property("contentHeight").toReal(), 3000.0);
        wheel({200, 150}, {0, 0}, {0, 0}, Qt::NoModifier, Qt::ScrollBegin);
        wheel({200, 150}, {0, -45}, {0, -37}, Qt::NoModifier, Qt::ScrollUpdate);
        QCOMPARE(y(page), 37.0);
        wheel({200, 150}, {0, -12}, {0, -10}, Qt::NoModifier, Qt::ScrollUpdate);
        QCOMPARE(y(page), 47.0);
        wheel({200, 150}, {0, 12}, {0, 10}, Qt::NoModifier, Qt::ScrollMomentum);
        QCOMPARE(y(page), 37.0);
        wheel({200, 150}, {0, 0}, {0, 0}, Qt::NoModifier, Qt::ScrollEnd);
        QTest::qWait(100);
        QCOMPARE(y(page), 37.0);
    }

    void shiftScrollsSideways() {
        QQuickItem *v = load(R"(Flickable { objectName: "view"; anchors.fill: parent
                                            contentWidth: 2000; contentHeight: 2000
                                            HxSmoothScroll.duration: 120 })");
        QVERIFY(v);
        wheel({200, 150}, {0, -120}, {}, Qt::ShiftModifier);
        QTRY_COMPARE(x(v), notch());
        QCOMPARE(y(v), 0.0);
        wheel({200, 150}, {-120, 0}); // a tilt wheel / horizontal notch
        QTRY_COMPARE(x(v), 2 * notch());
    }

    void innerHandsWheelToOuterAtItsEdge() {
        QQuickItem *outer = load(R"(Flickable { objectName: "view"; anchors.fill: parent; contentHeight: 2000
                                                HxSmoothScroll.duration: 120
            Flickable { objectName: "inner"; width: 400; height: 200; contentHeight: 600
                        HxSmoothScroll.duration: 120 } })");
        QVERIFY(outer);
        auto *inner = win_->findChild<QQuickItem *>(QStringLiteral("inner"));
        QVERIFY(inner);
        for (int i = 0; i < 5; ++i) // 5 notches, more than the inner view's 400 px of room
            wheel({200, 100}, {0, -120});
        QTRY_COMPARE(y(inner), 400.0);
        QTest::qWait(250);
        QCOMPARE(y(outer), 0.0); // notches that arrived while the inner view eased into its edge stayed there
        wheel({200, 100}, {0, -120}); // resting at its edge: the outer view scrolls
        QTRY_COMPARE(y(outer), notch());
        QCOMPARE(y(inner), 400.0);
    }

    void codeMoveStopsAnimation() {
        QQuickItem *v = load(R"(Flickable { objectName: "view"; anchors.fill: parent; contentHeight: 3000
                                            HxSmoothScroll.duration: 400 })");
        QVERIFY(v);
        for (int i = 0; i < 5; ++i)
            wheel({200, 150}, {0, -120});
        QTest::qWait(30);
        v->setProperty("contentY", 50.0); // e.g. the scroll bar dragged
        QTest::qWait(450);
        QCOMPARE(y(v), 50.0);
    }

    void reducedMotionJumps() {
        QQuickItem *v = load(R"(Flickable { objectName: "view"; anchors.fill: parent; contentHeight: 3000
                                            HxSmoothScroll.duration: 0 })");
        QVERIFY(v);
        wheel({200, 150}, {0, -120});
        QCOMPARE(y(v), notch());
        wheel({200, 150}, {0, -60}); // a high-resolution wheel's half notch
        QCOMPARE(y(v), 1.5 * notch());
    }
};

QTEST_MAIN(TestSmoothScroll)
#include "tst_smoothscroll.moc"
