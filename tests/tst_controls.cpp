// LatencyPill quiet: untested and timeout turn a calm grey outline while measured delays keep their tier colour;
// ToggleSwitch: a switch created checked has its knob at the right end on the first frame, and it slides on toggle.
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
                width: 400; height: 200; visible: true
                Column {
                    LatencyPill { objectName: "loud"; delay: "timeout"; property var themeProbe: Theme }
                    LatencyPill { objectName: "quietTimeout"; quiet: true; delay: -1 }
                    LatencyPill { objectName: "quietUntested"; quiet: true; delay: 0 }
                    LatencyPill { objectName: "quietFast"; quiet: true; delay: 86 }
                    ToggleSwitch { objectName: "on"; checked: true }
                    ToggleSwitch { objectName: "off" }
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
};

QTEST_MAIN(TestControls)
#include "tst_controls.moc"
