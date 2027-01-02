// TimePicker (set / step wrap at midnight, keys on the button, popup hour and minute chips, picked once per change,
// an off-list minute shown as chosen, Esc gives focus back) and WeekdayPicker (display order, toggle, the minimum
// that stays on, Sunday-first, Space on a chip).
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestPickers : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;

    QQuickItem *item(const char *name) const { return win_->findChild<QQuickItem *>(QString::fromLatin1(name)); }
    // by the visual tree (Repeater delegates and popup content are not QObject children of the control)
    static QQuickItem *visual(QQuickItem *root, const QString &name) {
        for (QQuickItem *c : root->childItems()) {
            if (c->objectName() == name) return c;
            if (QQuickItem *d = visual(c, name)) return d;
        }
        return nullptr;
    }
    static QList<int> ints(const QVariant &v) {
        QList<int> out;
        for (const QVariant &x : v.toList()) out << x.toInt();
        return out;
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 600; height: 500; visible: true
                Component.onCompleted: Theme.reducedMotion = true
                Column {
                    spacing: 8
                    TimePicker { objectName: "time"; hour: 23; minute: 50 }
                    WeekdayPicker { objectName: "week"; days: [5, 1, 3] }
                    WeekdayPicker { objectName: "sunday"; firstDay: 0; minimum: 0; days: [0] }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
    }

    void timeStepsAndKeys() {
        QQuickItem *t = item("time");
        QVERIFY(t);
        QCOMPARE(t->property("text").toString(), QStringLiteral("23:50"));
        QSignalSpy picked(t, SIGNAL(picked(int, int)));
        t->forceActiveFocus();
        QTest::keyClick(window_, Qt::Key_Up); // +15 wraps past midnight
        QCOMPARE(t->property("hour").toInt(), 0);
        QCOMPARE(t->property("minute").toInt(), 5);
        QCOMPARE(picked.size(), 1);
        QCOMPARE(picked.last().at(0).toInt(), 0);
        QCOMPARE(picked.last().at(1).toInt(), 5);
        QTest::keyClick(window_, Qt::Key_Down);
        QTest::keyClick(window_, Qt::Key_PageDown); // -1 h
        QCOMPARE(t->property("text").toString(), QStringLiteral("22:50"));
        QCOMPARE(picked.size(), 3);
        QMetaObject::invokeMethod(t, "set", Q_ARG(QVariant, 22), Q_ARG(QVariant, 50));
        QCOMPARE(picked.size(), 3); // same time: no signal
        QMetaObject::invokeMethod(t, "set", Q_ARG(QVariant, 25), Q_ARG(QVariant, -10));
        QCOMPARE(t->property("text").toString(), QStringLiteral("01:50")); // normalised
        t->setProperty("hour", 7); // a binding or host write is not a pick
        QCOMPARE(picked.size(), 4);
    }

    void timePopup() {
        QQuickItem *t = item("time");
        t->setProperty("hour", 2);
        t->setProperty("minute", 7);
        QSignalSpy picked(t, SIGNAL(picked(int, int)));
        t->forceActiveFocus();
        QTest::keyClick(window_, Qt::Key_Space);
        QTRY_VERIFY(t->property("popupOpen").toBool());
        QQuickItem *overlay = window_->contentItem();
        QQuickItem *h2 = visual(overlay, QStringLiteral("hour2"));
        QVERIFY(h2);
        QTRY_VERIFY(h2->hasActiveFocus()); // the current hour takes focus
        QVERIFY(h2->property("selected").toBool());
        QQuickItem *m7 = visual(overlay, QStringLiteral("minute7"));
        QVERIFY(m7); // 7 is not a choice: added so it shows as chosen
        QVERIFY(m7->property("selected").toBool());
        QMetaObject::invokeMethod(visual(overlay, QStringLiteral("hour9")), "clicked");
        QCOMPARE(t->property("hour").toInt(), 9);
        QVERIFY(t->property("popupOpen").toBool()); // an hour keeps it open
        QMetaObject::invokeMethod(visual(overlay, QStringLiteral("minute30")), "clicked");
        QCOMPARE(t->property("text").toString(), QStringLiteral("09:30"));
        QCOMPARE(picked.size(), 2);
        QTRY_VERIFY(!t->property("popupOpen").toBool()); // a minute closes it
        QTRY_VERIFY(t->hasActiveFocus()); // focus was in the popup: back on the button
        QTest::keyClick(window_, Qt::Key_Return);
        QTRY_VERIFY(t->property("popupOpen").toBool());
        QTest::keyClick(window_, Qt::Key_Escape);
        QTRY_VERIFY(!t->property("popupOpen").toBool());
        QTRY_VERIFY(t->hasActiveFocus()); // keyboard focus back on the button
    }

    void weekdays() {
        QQuickItem *w = item("week");
        QVERIFY(w);
        QSignalSpy picked(w, SIGNAL(picked(QVariant)));
        QVERIFY(QMetaObject::invokeMethod(w, "toggle", Q_ARG(QVariant, 0)));
        QCOMPARE(ints(w->property("days")), (QList<int>{1, 3, 5, 0})); // display order: Monday first, Sunday last
        QCOMPARE(picked.size(), 1);
        QCOMPARE(ints(w->property("order")), (QList<int>{1, 2, 3, 4, 5, 6, 0}));
        QMetaObject::invokeMethod(w, "toggle", Q_ARG(QVariant, 1));
        QMetaObject::invokeMethod(w, "toggle", Q_ARG(QVariant, 3));
        QMetaObject::invokeMethod(w, "toggle", Q_ARG(QVariant, 5));
        QCOMPARE(ints(w->property("days")), (QList<int>{0}));
        QVariant ok;
        QMetaObject::invokeMethod(w, "toggle", Q_RETURN_ARG(QVariant, ok), Q_ARG(QVariant, 0));
        QVERIFY(!ok.toBool()); // the last day stays on
        QCOMPARE(ints(w->property("days")), (QList<int>{0}));
        QCOMPARE(picked.size(), 4);

        QQuickItem *mon = visual(w, QStringLiteral("day1"));
        QVERIFY(mon && !mon->property("selected").toBool());
        QCOMPARE(mon->property("text").toString(), QStringLiteral("一"));
        mon->forceActiveFocus();
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(ints(w->property("days")), (QList<int>{1, 0}));
        QVERIFY(mon->property("selected").toBool());
    }

    void sundayFirstNoMinimum() {
        QQuickItem *w = item("sunday");
        QCOMPARE(ints(w->property("order")), (QList<int>{0, 1, 2, 3, 4, 5, 6}));
        QMetaObject::invokeMethod(w, "toggle", Q_ARG(QVariant, 6));
        QCOMPARE(ints(w->property("days")), (QList<int>{0, 6}));
        QMetaObject::invokeMethod(w, "toggle", Q_ARG(QVariant, 0));
        QMetaObject::invokeMethod(w, "toggle", Q_ARG(QVariant, 6));
        QVERIFY(w->property("days").toList().isEmpty()); // minimum 0: none allowed
    }
};

QTEST_MAIN(TestPickers)
#include "tst_pickers.moc"
