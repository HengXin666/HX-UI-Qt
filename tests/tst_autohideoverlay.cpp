// AutoHideOverlay: hides after `timeout` without movement (cursor blanked, content not visible, timer stopped),
// a mouse move brings it back, the pointer over the content and `hold` keep it shown, reduced motion.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

class TestAutoHideOverlay : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *overlay_ = nullptr;
    QQuickItem *content_ = nullptr;
    QObject *timer_ = nullptr;
    QObject *hover_ = nullptr;

    bool shown() const { return overlay_->property("shown").toBool(); }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 400; height: 300; visible: true
                Item {
                    anchors.fill: parent
                    AutoHideOverlay {
                        objectName: "overlay"; timeout: 150
                        Rectangle { objectName: "content"; anchors.bottom: parent.bottom; width: parent.width; height: 60 }
                    }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        overlay_ = win_->findChild<QQuickItem *>(QStringLiteral("overlay"));
        content_ = win_->findChild<QQuickItem *>(QStringLiteral("content"));
        timer_ = overlay_->findChild<QObject *>(QStringLiteral("autoHideTimer"));
        for (QObject *o : overlay_->findChildren<QObject *>())
            if (o->inherits("QQuickHoverHandler"))
                hover_ = o;
        QVERIFY(overlay_ && content_ && timer_ && hover_);
        QCOMPARE(overlay_->width(), 400.0); // fills its parent
    }

    void hidesThenWakes() {
        QVERIFY(shown());
        QTest::mouseMove(window_, QPoint(200, 50));
        QTRY_VERIFY(!shown());
        QVERIFY(!timer_->property("running").toBool()); // nothing ticks while hidden
        QTRY_VERIFY(!content_->isVisible());             // faded out, then out of the way of input
        QCOMPARE(hover_->property("cursorShape").toInt(), int(Qt::BlankCursor));

        QTest::mouseMove(window_, QPoint(210, 60));
        QVERIFY(shown());
        QVERIFY(content_->isVisible());
        QVERIFY(timer_->property("running").toBool());
        QVERIFY(hover_->property("cursorShape").toInt() != int(Qt::BlankCursor));
        QTRY_VERIFY(!shown());
    }

    void contentHoverAndHoldKeepItShown() {
        QTest::mouseMove(window_, QPoint(200, 270)); // over the content
        QVERIFY(shown());
        QTRY_VERIFY(overlay_->property("contentHovered").toBool());
        QTest::qWait(400);
        QVERIFY(shown());
        QVERIFY(!timer_->property("running").toBool());

        QTest::mouseMove(window_, QPoint(200, 40));
        overlay_->setProperty("hold", true);
        QTest::qWait(400);
        QVERIFY(shown());
        overlay_->setProperty("hold", false);
        QTRY_VERIFY(!shown());
    }

    void reducedMotionAndWake() {
        QObject *theme = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        theme->setProperty("reducedMotion", true);
        QMetaObject::invokeMethod(overlay_, "wake");
        QVERIFY(shown());
        QVERIFY(content_->isVisible());
        QCOMPARE(content_->parentItem()->opacity(), 1.0);
        QMetaObject::invokeMethod(overlay_, "hide");
        QVERIFY(!shown());
        QVERIFY(!content_->isVisible()); // at once
        QCOMPARE(content_->parentItem()->opacity(), 0.0);
        theme->setProperty("reducedMotion", false);
    }
};

QTEST_MAIN(TestAutoHideOverlay)
#include "tst_autohideoverlay.moc"
