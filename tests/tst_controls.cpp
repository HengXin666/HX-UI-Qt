// LatencyPill quiet: untested and timeout turn a calm grey outline while measured delays keep their tier colour;
// ToggleSwitch: a switch created checked has its knob at the right end on the first frame, and it slides on toggle;
// CheckBox: marks on the first frame, Space toggles, a select-all header goes partial -> all -> none and keeps its
// binding, tristate cycles, the box dips while pressed, disabled ignores clicks;
// Dialog: one opened from inside another stacks above it, and the last opened is always on top.
#include <HxUi/HxUi.h>

#include <QColor>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

class TestControls : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;

    QQuickItem *item(const char *name) { return win_->findChild<QQuickItem *>(QString::fromLatin1(name)); }
    static QQuickItem *part(QQuickItem *box, const char *name) { return box->findChild<QQuickItem *>(QString::fromLatin1(name)); }
    void click(QQuickItem *it) {
        QTest::mouseClick(window_, Qt::LeftButton, {}, it->mapToScene(QPointF(9, it->height() / 2)).toPoint());
    }
    static int state(QQuickItem *it) { return it->property("checkState").toInt(); }
    QColor theme(const char *name) {
        QObject *pill = item("loud");
        return pill->property("themeProbe").value<QObject *>()->property(name).value<QColor>();
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 400; height: 400; visible: true
                Column {
                    LatencyPill { objectName: "loud"; delay: "timeout"; property var themeProbe: Theme }
                    LatencyPill { objectName: "quietTimeout"; quiet: true; delay: -1 }
                    LatencyPill { objectName: "quietUntested"; quiet: true; delay: 0 }
                    LatencyPill { objectName: "quietFast"; quiet: true; delay: 86 }
                    ToggleSwitch { objectName: "on"; checked: true }
                    ToggleSwitch { objectName: "off" }
                    CheckBox { objectName: "cbOn"; checked: true }
                    CheckBox { objectName: "cbOff"; text: "row" }
                    CheckBox {
                        objectName: "header"
                        property int picked: 1
                        text: "all"
                        checkState: picked === 0 ? Qt.Unchecked : picked === 3 ? Qt.Checked : Qt.PartiallyChecked
                        onToggled: picked = checked ? 3 : 0
                    }
                    CheckBox { objectName: "tri"; tristate: true; text: "tri" }
                    CheckBox { objectName: "cbDisabled"; enabled: false; text: "off" }
                }
                Dialog {
                    objectName: "outer"
                    title: "outer"
                    Dialog { objectName: "inner"; title: "inner" }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
    }

    void quietPill() {
        QQuickItem *loud = item("loud");
        QCOMPARE(loud->property("calm").toBool(), false);
        QCOMPARE(loud->property("tone").value<QColor>(), theme("destructive"));
        for (const char *name : {"quietTimeout", "quietUntested"}) {
            QQuickItem *p = item(name);
            QVERIFY(p->property("calm").toBool());
            QCOMPARE(p->property("tone").value<QColor>(), theme("textFaint"));
        }
        QCOMPARE(item("quietTimeout")->property("tier").toString(), QStringLiteral("timeout"));
        QQuickItem *fast = item("quietFast");
        QCOMPARE(fast->property("calm").toBool(), false);
        QCOMPARE(fast->property("tone").value<QColor>(), theme("success"));
    }

    void knobOnFirstFrame() {
        QQuickItem *on = item("on");
        QQuickItem *knob = on->findChild<QQuickItem *>(QStringLiteral("knob"));
        QVERIFY(knob);
        QCOMPARE(knob->x(), on->width() - knob->width() - 3); // before the window is even exposed
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        QCOMPARE(knob->x(), on->width() - knob->width() - 3);
        QCOMPARE(item("off")->findChild<QQuickItem *>(QStringLiteral("knob"))->x(), 3.0);
    }

    void knobFollowsToggle() {
        QQuickItem *on = item("on");
        QQuickItem *knob = on->findChild<QQuickItem *>(QStringLiteral("knob"));
        on->setProperty("checked", false);
        QTRY_COMPARE(knob->x(), 3.0);
        on->setProperty("checked", true);
        QTRY_COMPARE(knob->x(), on->width() - knob->width() - 3);
    }
    void checkMarksOnFirstFrame() {
        QCOMPARE(part(item("cbOn"), "tick")->width(), 12.0);
        QCOMPARE(part(item("cbOff"), "tick")->width(), 0.0);
        QCOMPARE(part(item("header"), "dash")->width(), 8.0);
        QCOMPARE(part(item("header"), "tick")->width(), 0.0);
        QVERIFY(item("cbOff")->implicitWidth() > item("cbOn")->implicitWidth()); // the label takes room
    }

    void spaceToggles() {
        QQuickItem *cb = item("cbOff");
        cb->forceActiveFocus(Qt::TabFocusReason);
        QTRY_VERIFY(cb->hasActiveFocus());
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(cb->property("checked").toBool(), true);
        QTRY_COMPARE(part(cb, "tick")->width(), 12.0);
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(cb->property("checked").toBool(), false);
        QTRY_COMPARE(part(cb, "tick")->width(), 0.0);
    }

    void selectAllHeader() {
        QQuickItem *h = item("header");
        QCOMPARE(state(h), int(Qt::PartiallyChecked));
        click(h);
        QCOMPARE(h->property("picked").toInt(), 3);
        QCOMPARE(state(h), int(Qt::Checked));
        QTRY_COMPARE(part(h, "dash")->width(), 0.0);
        QTRY_COMPARE(part(h, "tick")->width(), 12.0);
        click(h);
        QCOMPARE(h->property("picked").toInt(), 0);
        QCOMPARE(state(h), int(Qt::Unchecked));
        h->setProperty("picked", 2); // the rows changed: the binding still drives the header
        QCOMPARE(state(h), int(Qt::PartiallyChecked));
        QTRY_COMPARE(part(h, "dash")->width(), 8.0);
    }

    void tristateCycles() {
        QQuickItem *t = item("tri");
        QCOMPARE(state(t), int(Qt::Unchecked));
        click(t);
        QCOMPARE(state(t), int(Qt::PartiallyChecked));
        click(t);
        QCOMPARE(state(t), int(Qt::Checked));
        click(t);
        QCOMPARE(state(t), int(Qt::Unchecked));
    }

    void pressDipsBox() {
        QQuickItem *cb = item("cbOn");
        QQuickItem *box = part(cb, "box");
        const QPoint at = cb->mapToScene(QPointF(9, cb->height() / 2)).toPoint();
        QTest::mousePress(window_, Qt::LeftButton, {}, at);
        QTRY_VERIFY(box->scale() < 0.95);
        QTest::mouseRelease(window_, Qt::LeftButton, {}, at);
        QTRY_COMPARE(box->scale(), 1.0);
        QCOMPARE(cb->property("checked").toBool(), false);
    }

    void disabledIgnoresClicks() {
        QQuickItem *cb = item("cbDisabled");
        click(cb);
        QCOMPARE(cb->property("checked").toBool(), false);
        QVERIFY(cb->opacity() < 1);
    }

    void dialogOpenedLastIsOnTop() {
        QObject *outer = win_->findChild<QObject *>(QStringLiteral("outer"));
        QObject *inner = win_->findChild<QObject *>(QStringLiteral("inner"));
        QVERIFY(outer && inner);
        const auto z = [](QObject *d) { return d->property("z").toReal(); };
        QMetaObject::invokeMethod(outer, "open");
        QMetaObject::invokeMethod(inner, "open");
        QVERIFY(z(inner) > z(outer));
        QMetaObject::invokeMethod(inner, "close");
        QMetaObject::invokeMethod(outer, "close");
        QTRY_VERIFY(!outer->property("visible").toBool() && !inner->property("visible").toBool());
        QMetaObject::invokeMethod(inner, "open");
        QMetaObject::invokeMethod(outer, "open");
        QVERIFY(z(outer) > z(inner));
        QMetaObject::invokeMethod(outer, "close");
        QMetaObject::invokeMethod(inner, "close");
    }
};

QTEST_MAIN(TestControls)
#include "tst_controls.moc"
