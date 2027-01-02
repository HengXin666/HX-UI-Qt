// Icon under the software scene graph (offscreen, no GPU, the backend screenshots use): an Icon scrolled or
// placed outside an ancestor with `clip: true` must not be drawn there, and the one inside still draws.
#include <HxUi/HxUi.h>

#include <QImage>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QTest>

class TestIcon : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;

    static int count(const QImage &img, const QRect &r, bool (*match)(QRgb)) {
        int n = 0;
        for (int y = r.top(); y <= r.bottom(); ++y)
            for (int x = r.left(); x <= r.right(); ++x)
                n += match(img.pixel(x, y)) ? 1 : 0;
        return n;
    }
    static bool reddish(QRgb c) { return qRed(c) > 150 && qGreen(c) < 110 && qBlue(c) < 110; }
    static bool bluish(QRgb c) { return qBlue(c) > 150 && qRed(c) < 110 && qGreen(c) < 110; }

private slots:
    void initTestCase() {
        QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 200; height: 120; visible: true; color: "white"
                Item {
                    x: 10; y: 10; width: 80; height: 40; clip: true
                    Icon { x: 10; y: 60; name: "settings"; size: 24; color: "red" }   // outside the clip
                    Icon { x: 10; y: 10; name: "settings"; size: 24; color: "blue" }  // inside
                }
                Item {
                    x: 110; y: 10; width: 80; height: 40; clip: true
                    // a clipped ancestor further up, and an icon that straddles the edge
                    Item { y: 20; width: 80; height: 60
                        Icon { objectName: "edge"; x: 10; y: 8; name: "square"; size: 24; color: "red" } }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        QCOMPARE(window_->rendererInterface()->graphicsApi(), QSGRendererInterface::Software);
    }

    void clippedBySoftwareRenderer() {
        QImage img;
        // the canvas paints on its first frame after the window is exposed
        QTRY_VERIFY((img = window_->grabWindow().convertToFormat(QImage::Format_RGB32),
                     count(img, QRect(16, 16, 32, 32), bluish) > 10)); // the icon inside draws
        if (qEnvironmentVariableIsSet("HXUI_TEST_SHOT")) img.save(qEnvironmentVariable("HXUI_TEST_SHOT"));
        QCOMPARE(count(img, QRect(0, 50, 100, 70), reddish), 0);   // the icon below the clip does not
        QVERIFY(count(img, QRect(120, 38, 30, 12), reddish) > 5);  // the straddling icon's top half draws
        QCOMPARE(count(img, QRect(100, 50, 100, 70), reddish), 0); // its bottom half does not
    }

    void repaintsOnChange() {
        QObject *edge = win_->findChild<QObject *>(QStringLiteral("edge"));
        QVERIFY(edge);
        QVERIFY(edge->property("softwareFallback").toBool());
        edge->setProperty("color", QColor(Qt::blue));
        QTRY_VERIFY(count(window_->grabWindow().convertToFormat(QImage::Format_RGB32), QRect(120, 38, 30, 12), bluish) > 5);
    }
};

QTEST_MAIN(TestIcon)
#include "tst_icon.moc"
