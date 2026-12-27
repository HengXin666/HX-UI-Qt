// LyricsView: which line is current at a position, when the next one starts, and a click on a line asks to seek there
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestLyricsView : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *view_ = nullptr;

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 400; height: 200; visible: true
                LyricsView {
                    objectName: "lyrics"; width: 400; rows: 2; rowHeight: 30; position: 0
                    lines: [{ time: 2, text: "one" }, { time: 5.5, text: "two" }, { time: 9, text: "" },
                            { time: 12, text: "four" }]
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        view_ = win_->findChild<QQuickItem *>(QStringLiteral("lyrics"));
        QVERIFY(view_);
    }

    void currentFollowsPosition() {
        const QList<std::pair<double, int>> cases{{0, -1}, {1.99, -1}, {2, 0}, {5.4, 0}, {5.5, 1}, {10, 2}, {99, 3}};
        for (const auto &[pos, want] : cases) {
            view_->setProperty("position", pos);
            QCOMPARE(view_->property("current").toInt(), want);
        }
    }

    void nextTimeIsTheNextLine() {
        view_->setProperty("position", 0.0);
        QCOMPARE(view_->property("nextTime").toDouble(), 2.0);
        view_->setProperty("position", 6.0);
        QCOMPARE(view_->property("nextTime").toDouble(), 9.0);
        view_->setProperty("position", 13.0);
        QCOMPARE(view_->property("nextTime").toDouble(), -1.0);
    }

    void clickOnTheNextLineSeeksThere() {
        view_->setProperty("position", 3.0); // "one" on the first row, "two" below it
        QSignalSpy spy(view_, SIGNAL(seekRequested(double)));
        QTRY_VERIFY(spy.isValid());
        QTest::qWait(400); // let the rows settle on the current line
        QTest::mouseClick(window_, Qt::LeftButton, Qt::NoModifier, QPoint(40, 45));
        QTRY_COMPARE(spy.count(), 1);
        QCOMPARE(spy.at(0).at(0).toDouble(), 5.5);
    }
};

QTEST_MAIN(TestLyricsView)
#include "tst_lyricsview.moc"
