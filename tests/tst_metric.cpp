// Metric: sparkPath and trendTone give HX-UI's results (scripts/ui-check.ts metric checks), the delta and value take
// the tone colours, the sparkline hides below two points, the screen reader name reads label / trend / hint;
// MetricGroup: as many equal columns as fit, a short last row keeps the cell width, a row shares its height;
// Timeline: no rail under the last entry, tone labels and live in the names, the time column, icon nodes, and the
// live ring stops under reduced motion.
#include <HxUi/HxUi.h>

#include <QColor>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlProperty>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

class TestMetric : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;

    QQuickItem *item(const char *name) { return win_->findChild<QQuickItem *>(QString::fromLatin1(name)); }
    // by objectName through the visual tree (Repeater delegates are not QObject children of their parent)
    static QQuickItem *part(QQuickItem *in, const QString &name) {
        for (QQuickItem *c : in->childItems()) {
            if (c->objectName() == name)
                return c;
            if (QQuickItem *hit = part(c, name))
                return hit;
        }
        return nullptr;
    }
    QObject *theme() { return item("m1")->property("themeProbe").value<QObject *>(); }
    QColor themeColor(const char *name) { return theme()->property(name).value<QColor>(); }
    QVariantMap spark(const QVariantList &values, double w, double h, double pad) {
        QVariant out;
        QMetaObject::invokeMethod(item("m1"), "sparkPath", Q_RETURN_ARG(QVariant, out), Q_ARG(QVariant, values),
                                  Q_ARG(QVariant, w), Q_ARG(QVariant, h), Q_ARG(QVariant, pad));
        return out.toMap();
    }
    static QString accName(QObject *o) { return QQmlProperty(o, QStringLiteral("Accessible.name"), qmlContext(o)).read().toString(); }
    QString tone(const QVariant &trend, bool invert, const QString &explicitTone = {}) {
        QVariant out;
        QMetaObject::invokeMethod(item("m1"), "trendTone", Q_RETURN_ARG(QVariant, out), Q_ARG(QVariant, trend),
                                  Q_ARG(QVariant, invert), Q_ARG(QVariant, explicitTone));
        return out.toString();
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import QtQuick.Layouts
            import HxUi
            Window {
                width: 800; height: 900; visible: true
                ColumnLayout {
                    width: 700
                    MetricGroup {
                        objectName: "group"
                        minColumnWidth: 160
                        Metric { objectName: "m1"; property var themeProbe: Theme; label: "CPU"; value: "38"; unit: "%"
                                 delta: "-6%"; trend: "down"; invert: true; spark: [52, 48, 61, 55, 44, 41, 38]; hint: "近 1 小时" }
                        Metric { objectName: "m2"; label: "错误"; value: "5"; delta: "+2"; trend: "up"; tone: "destructive"; spark: [3] }
                        Metric { objectName: "m3"; label: "PR"; value: "12" }
                        Metric { objectName: "m4"; label: "耗时"; value: "2:41"; delta: "持平"; trend: "flat"; deltaTone: "warning" }
                        Metric { objectName: "m5"; label: "五"; value: "1" }
                    }
                    Timeline {
                        objectName: "tl"
                        Layout.fillWidth: true
                        items: [
                            { title: "评审", who: "产品组", time: "09:12", text: "读取文档", tone: "info" },
                            { title: "失败", time: "10:21", tone: "destructive", iconName: "triangle-alert" },
                            { title: "重跑", who: "开发组", time: "刚刚", live: true }
                        ]
                    }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QQuickWindow *>(win_.get())));
    }

    void sparkPathMatchesHxUi() {
        QVariantMap p = spark({0, 10, 5}, 100, 20, 2);
        QCOMPARE(p.value("line").toString(), QStringLiteral("M0 18 L50 2 L100 10"));
        QCOMPARE(p.value("area").toString(), QStringLiteral("M0 18 L50 2 L100 10 L100 20 L0 20 Z"));
        QCOMPARE(spark({3, 3, 3}, 10, 10, 1).value("line").toString(), QStringLiteral("M0 5 L5 5 L10 5"));
        QCOMPARE(spark({7}, 10, 10, 1).value("line").toString(), QString());
        QCOMPARE(spark({qQNaN(), 1}, 10, 10, 1).value("line").toString(), QString());
        QCOMPARE(spark({0, qQNaN(), 4}, 8, 10, 0).value("line").toString(), QStringLiteral("M0 10 L8 0"));
        QCOMPARE(spark({1, 2}, 0, 10, 1).value("area").toString(), QString());
    }

    void trendToneMatchesHxUi() {
        QCOMPARE(tone("up", false), QStringLiteral("success"));
        QCOMPARE(tone("down", false), QStringLiteral("destructive"));
        QCOMPARE(tone("flat", false), QStringLiteral("muted"));
        QCOMPARE(tone(QVariant(), false), QStringLiteral("muted"));
        QCOMPARE(tone("up", true), QStringLiteral("destructive"));
        QCOMPARE(tone("down", true), QStringLiteral("success"));
        QCOMPARE(tone("up", false, QStringLiteral("warning")), QStringLiteral("warning"));
        QCOMPARE(item("m1")->property("trendLabels").toMap().value("up").toString(), QStringLiteral("上升"));
    }

    void metricParts() {
        QQuickItem *m1 = item("m1"), *m2 = item("m2"), *m3 = item("m3"), *m4 = item("m4");
        // CPU falls and invert is on: the delta is good news
        QCOMPARE(m1->property("resolvedDeltaTone").toString(), QStringLiteral("success"));
        QCOMPARE(part(m1, "metricDelta")->property("ink").value<QColor>(), themeColor("success"));
        QCOMPARE(part(m2, "metricValue")->property("color").value<QColor>(), themeColor("destructive"));
        QCOMPARE(part(m1, "metricValue")->property("color").value<QColor>(), themeColor("foreground"));
        QCOMPARE(m4->property("resolvedDeltaTone").toString(), QStringLiteral("warning"));
        QVERIFY(part(m1, "metricSpark")->isVisible());
        QVERIFY(part(m1, "metricSpark")->width() <= 96);
        QVERIFY(!part(m2, "metricSpark")->isVisible()); // one point
        QVERIFY(!part(m3, "metricSpark")->isVisible());
        QVERIFY(!part(m3, "metricDelta")->isVisible());
        QVERIFY(!part(m3, "metricHint")->isVisible());
        // card padding and the plain variant
        QCOMPARE(m3->property("pad").toInt(), theme()->property("space4").toInt());
        m3->setProperty("variant", "plain");
        QCOMPARE(m3->property("pad").toInt(), 0);
        QTRY_COMPARE(m3->property("color").value<QColor>().alpha(), 0);
        m3->setProperty("variant", "card");
        m3->setProperty("size", "lg");
        QCOMPARE(m3->property("valueSize").toInt(), theme()->property("fontDisplay").toInt());
        m3->setProperty("size", "default");
    }

    void metricAccessibleName() {
        QCOMPARE(accName(item("m1")), QStringLiteral("CPU 38%, 下降 -6%, 近 1 小时"));
    }

    void groupColumns() {
        QQuickItem *g = item("group");
        QTRY_VERIFY2(g->width() > 600, qPrintable(QString::number(g->width())));
        // 700 wide, 160 min, gap 12: four columns, equal cells
        QCOMPARE(g->property("columns").toInt(), 4);
        const qreal cell = g->property("cellWidth").toReal();
        for (const char *n : {"m1", "m2", "m3", "m4", "m5"})
            QTRY_COMPARE(item(n)->width(), cell);
        // the fifth card wraps to a second row and keeps the cell width
        QVERIFY(item("m5")->y() > item("m1")->y());
        QCOMPARE(item("m5")->x(), item("m1")->x());
        // cards in a row share its height
        QCOMPARE(item("m3")->height(), item("m1")->height());
        g->setProperty("minColumnWidth", 300);
        QTRY_COMPARE(g->property("columns").toInt(), 2);
        g->setProperty("minColumnWidth", 160);
    }

    void timelineEntries() {
        QQuickItem *tl = item("tl");
        QQuickItem *e0 = part(tl, "timelineItem0"), *e1 = part(tl, "timelineItem1"), *e2 = part(tl, "timelineItem2");
        QVERIFY(e0 && e1 && e2);
        QVERIFY(part(e0, "timelineRail")->isVisible());
        QVERIFY(part(e1, "timelineRail")->isVisible());
        QVERIFY(!part(e2, "timelineRail")->isVisible());
        // the rail reaches into the next entry
        QVERIFY(part(e0, "timelineRail")->mapToItem(tl, QPointF(0, part(e0, "timelineRail")->height())).y() >= e1->y());
        QCOMPARE(part(e0, "timelineDot")->property("color").value<QColor>(), themeColor("info"));
        QCOMPARE(part(e2, "timelineDot")->property("color").value<QColor>(), themeColor("brand"));
        QVERIFY(part(e1, "timelineIconNode")->isVisible());
        QVERIFY(!part(e0, "timelineIconNode")->isVisible());
        auto name = [this](QQuickItem *it) { return accName(it); };
        QCOMPARE(name(e0), QStringLiteral("评审, 提示, 产品组, 09:12, 读取文档"));
        QCOMPARE(name(e1), QStringLiteral("失败, 失败, 10:21"));
        QCOMPARE(name(e2), QStringLiteral("重跑, 进行中, 开发组, 刚刚"));
        // time at the end by default; start puts it in the left column instead
        QVERIFY(part(e0, "timelineTime")->isVisible());
        tl->setProperty("timePosition", "start");
        QVERIFY(!part(e0, "timelineTime")->isVisible());
        QTRY_VERIFY(part(e0, "timelineTitle")->mapToItem(tl, QPointF()).x() > 56);
        tl->setProperty("timePosition", "end");
        // compact takes less room
        const qreal tall = tl->implicitHeight();
        tl->setProperty("density", "compact");
        QTRY_VERIFY(tl->implicitHeight() < tall);
        tl->setProperty("density", "default");
    }

    void liveRingAndReducedMotion() {
        QQuickItem *ring = part(part(item("tl"), "timelineItem2"), "timelinePulse");
        QVERIFY(ring->isVisible());
        QTRY_VERIFY(ring->scale() > 0.9); // pulsing
        QVERIFY(!part(part(item("tl"), "timelineItem0"), "timelinePulse")->isVisible());
        theme()->setProperty("reducedMotion", true);
        QVERIFY(!ring->isVisible());
        QTRY_COMPARE(ring->scale(), 0.8);
        theme()->setProperty("reducedMotion", false);
    }
};

QTEST_MAIN(TestMetric)
#include "tst_metric.moc"
