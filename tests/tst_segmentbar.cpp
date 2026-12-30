// SegmentBar: parts are proportional with the gap between shown parts, a part of 0 takes no room, a tiny part keeps
// a dot, a value change relays the parts, and the pointer position maps to the part under it.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <algorithm>

class TestSegmentBar : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickItem *bar_ = nullptr;

    static void collect(QQuickItem *item, QList<QQuickItem *> &out) {
        for (QQuickItem *child : item->childItems()) {
            if (child->objectName() == QLatin1String("segment")) out << child;
            collect(child, out);
        }
    }
    QList<QQuickItem *> parts() const {
        QList<QQuickItem *> out;
        collect(bar_, out);
        std::sort(out.begin(), out.end(), [](QQuickItem *a, QQuickItem *b) { return a->x() < b->x(); });
        return out;
    }
    int indexAt(qreal x) const {
        QVariant out;
        QMetaObject::invokeMethod(bar_, "indexAt", Q_RETURN_ARG(QVariant, out), Q_ARG(QVariant, x));
        return out.toInt();
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 500; height: 100; visible: true
                Component.onCompleted: Theme.reducedMotion = true
                SegmentBar {
                    objectName: "bar"; width: 402
                    segments: [{ label: "可用", value: 3, tone: "success" }, { label: "不通", value: 1, tone: "danger" },
                               { label: "未测", value: 0, tone: "neutral" }]
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QQuickWindow *>(win_.get())));
        bar_ = win_->findChild<QQuickItem *>(QStringLiteral("bar"));
        QVERIFY(bar_);
    }

    void proportionalWithGap() {
        QTRY_COMPARE(bar_->property("total").toReal(), 4.0);
        QList<QQuickItem *> visible;
        for (QQuickItem *p : parts())
            if (p->isVisible()) visible << p;
        QCOMPARE(visible.size(), 2);  // the 0 part takes no room
        QTRY_COMPARE(visible[0]->width(), 300.0);
        QCOMPARE(visible[1]->x(), 302.0);
        QCOMPARE(visible[1]->width(), 100.0);
    }

    void pointerMapsToPart() {
        QCOMPARE(indexAt(10), 0);
        QCOMPARE(indexAt(350), 1);
        QCOMPARE(indexAt(410), -1);
    }

    void tinyPartKeepsADot() {
        bar_->setProperty("segments", QVariantList{QVariantMap{{"value", 1000}}, QVariantMap{{"value", 1}}});
        QTRY_COMPARE(parts().last()->width(), 6.0);  // thickness
        QCOMPARE(parts().first()->width(), 394.0);   // the dot comes out of the wide part
        QCOMPARE(parts().last()->x(), 396.0);
    }
};

QTEST_MAIN(TestSegmentBar)
#include "tst_segmentbar.moc"
