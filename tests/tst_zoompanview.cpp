// ZoomPanView: rest zoom per fitMode follows resizes, zoom keeps the point under the cursor, visibleRect is in
// content coordinates and published once a zoom settles, keys / double click / wheel, clamping; new content and
// resizes snap while user zooms animate.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>
#include <QWheelEvent>

class TestZoomPanView : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *view_ = nullptr;
    QObject *theme_ = nullptr;

    qreal zoom() const { return view_->property("zoom").toReal(); }
    QRectF visible() const { return view_->property("visibleRect").toRectF(); }
    QQuickItem *content() const { return view_->findChild<QQuickItem *>(QStringLiteral("content")); }
    qreal shownScale() const { return content()->parentItem()->scale(); }
    void setContentSize(qreal w, qreal h) {
        content()->setImplicitWidth(w);
        content()->setImplicitHeight(h);
    }
    void key(int k, Qt::KeyboardModifiers m = Qt::NoModifier) { QTest::keyClick(window_, Qt::Key(k), m); }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 400; height: 300; visible: true
                ZoomPanView {
                    objectName: "view"; anchors.fill: parent
                    Rectangle { objectName: "content"; anchors.fill: parent; implicitWidth: 800; implicitHeight: 600; color: "gray" }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        view_ = win_->findChild<QQuickItem *>(QStringLiteral("view"));
        theme_ = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        QVERIFY(view_ && theme_);
        theme_->setProperty("reducedMotion", true);
    }

    void restZoomFollowsResize() {
        QCOMPARE(zoom(), 0.5);
        QVERIFY(view_->property("atRest").toBool());
        QTRY_COMPARE(visible(), QRectF(0, 0, 800, 600)); // the first fit may still be animating
        window_->resize(200, 150);
        QTRY_COMPARE(zoom(), 0.25);
        view_->setProperty("fitMode", QStringLiteral("actual"));
        QCOMPARE(zoom(), 1.0);
        QCOMPARE(visible(), QRectF(300, 225, 200, 150)); // centred
        view_->setProperty("fitMode", QStringLiteral("fill"));
        window_->resize(400, 200);
        QTRY_COMPARE(zoom(), 0.5); // max(400/800, 200/600)
        view_->setProperty("fitMode", QStringLiteral("fit"));
        window_->resize(400, 300);
        QTRY_COMPARE(zoom(), 0.5);
    }

    void zoomKeepsPointUnderCursor() {
        // at 0.5 the content fills the view, so view (100, 100) shows content (200, 200)
        QMetaObject::invokeMethod(view_, "zoomTo", Q_ARG(QVariant, 1.0), Q_ARG(QVariant, 100.0), Q_ARG(QVariant, 100.0));
        QCOMPARE(zoom(), 1.0);
        QVERIFY(!view_->property("atRest").toBool());
        QCOMPARE(visible(), QRectF(100, 100, 400, 300));
        window_->resize(300, 300); // off rest: the zoom stays
        QTRY_COMPARE(view_->width(), 300.0);
        QCOMPARE(zoom(), 1.0);
        QMetaObject::invokeMethod(view_, "panBy", Q_ARG(QVariant, -10000.0), Q_ARG(QVariant, 0.0));
        QCOMPARE(visible().right(), 800.0); // no gap past the edge
        QMetaObject::invokeMethod(view_, "fit");
        window_->resize(400, 300);
        QTRY_COMPARE(zoom(), 0.5);
    }

    void keysDoubleClickAndWheel() {
        view_->forceActiveFocus();
        key(Qt::Key_Plus);
        QCOMPARE(zoom(), 0.625);
        key(Qt::Key_Minus);
        QCOMPARE(zoom(), 0.5);
        key(Qt::Key_1);
        QCOMPARE(zoom(), 1.0);
        key(Qt::Key_0);
        QCOMPARE(zoom(), 0.5);
        QVERIFY(view_->property("atRest").toBool());

        QTest::mouseDClick(window_, Qt::LeftButton, Qt::NoModifier, QPoint(100, 100));
        QCOMPARE(zoom(), 1.0);
        QCOMPARE(visible().topLeft(), QPointF(100, 100));
        QTest::mouseDClick(window_, Qt::LeftButton, Qt::NoModifier, QPoint(100, 100));
        QCOMPARE(zoom(), 0.5);
        // doubleClickZooms: false hands double click to the host
        QSignalSpy dbl(view_, SIGNAL(doubleClicked(double, double)));
        view_->setProperty("doubleClickZooms", false);
        QTest::mouseDClick(window_, Qt::LeftButton, Qt::NoModifier, QPoint(100, 100));
        QCOMPARE(zoom(), 0.5);
        QCOMPARE(dbl.count(), 1);
        QCOMPARE(dbl.at(0).at(0).toDouble(), 100.0);
        view_->setProperty("doubleClickZooms", true);

        const QPointF at(40, 60);
        QWheelEvent wheel(at, window_->mapToGlobal(at), QPoint(), QPoint(0, 120), Qt::NoButton, Qt::NoModifier,
                          Qt::NoScrollPhase, false);
        QCoreApplication::sendEvent(window_, &wheel);
        QCOMPARE(zoom(), 0.625);
        // content (80, 120) stays under the cursor
        QCOMPARE(visible().x() + at.x() / 0.625, 80.0);
        QCOMPARE(visible().y() + at.y() / 0.625, 120.0);
        QMetaObject::invokeMethod(view_, "fit");
    }

    void clampsAndPublishesOnceSettled() {
        view_->setProperty("zoom", 100.0);
        QCOMPARE(zoom(), 32.0);
        view_->setProperty("zoom", 0.001);
        QCOMPARE(zoom(), 0.05);
        QMetaObject::invokeMethod(view_, "fit");

        theme_->setProperty("reducedMotion", false);
        QSignalSpy rect(view_, SIGNAL(visibleRectChanged()));
        QMetaObject::invokeMethod(view_, "zoomTo", Q_ARG(QVariant, 2.0), Q_ARG(QVariant, QVariant()), Q_ARG(QVariant, QVariant()));
        QCOMPARE(rect.count(), 0); // still animating
        QTRY_COMPARE(rect.count(), 1);
        QCOMPARE(visible(), QRectF(300, 225, 200, 150));
        theme_->setProperty("reducedMotion", true);
    }

    void newContentSnapsUserZoomAnimates() {
        theme_->setProperty("reducedMotion", false);
        setContentSize(1600, 600);
        QCOMPARE(zoom(), 0.25);
        QCOMPARE(shownScale(), 0.25);
        QCOMPARE(visible(), QRectF(0, 0, 1600, 600));

        // a new image while a user zoom is still animating lands on its fit at once
        QMetaObject::invokeMethod(view_, "zoomTo", Q_ARG(QVariant, 2.0), Q_ARG(QVariant, QVariant()), Q_ARG(QVariant, QVariant()));
        QVERIFY(shownScale() < 2.0);
        setContentSize(800, 600);
        QCOMPARE(zoom(), 0.5);
        QCOMPARE(shownScale(), 0.5);
        QVERIFY(view_->property("atRest").toBool());
        QTest::qWait(250);
        QCOMPARE(shownScale(), 0.5);

        window_->resize(200, 150);
        QTRY_COMPARE(view_->width(), 200.0);
        QCOMPARE(shownScale(), 0.25);
        window_->resize(400, 300);
        QTRY_COMPARE(view_->width(), 400.0);
        QCOMPARE(shownScale(), 0.5);

        view_->setProperty("animateContentChange", true);
        setContentSize(1600, 600);
        QCOMPARE(zoom(), 0.25);
        QVERIFY(shownScale() > 0.25);
        QTRY_COMPARE(shownScale(), 0.25);
        QTRY_COMPARE(visible(), QRectF(0, 0, 1600, 600));
        view_->setProperty("animateContentChange", false);
        setContentSize(800, 600);
        theme_->setProperty("reducedMotion", true);
    }
};

QTEST_MAIN(TestZoomPanView)
#include "tst_zoompanview.moc"
