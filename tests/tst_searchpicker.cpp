// SearchPicker: placement beside the anchor (below when it fits, else the roomier side with a shorter list, edges
// lined up and clamped), the debounced searchChanged, Up / Down / Enter / Esc over a 10 000-row model that only
// makes the rows in view, the check on the current row, load more at the end, and the empty / loading states.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestSearchPicker : public QObject {
    Q_OBJECT

    QQmlEngine engine;
    QScopedPointer<QObject> root;
    QQuickWindow *win = nullptr;
    QObject *picker = nullptr;

    static QVariantMap rect(int x, int y, int w, int h) { return {{"x", x}, {"y", y}, {"width", w}, {"height", h}}; }
    QVariantMap place(const QVariantMap &a) {
        QVariant r;
        const QVariant bounds = QVariantMap{{"width", 800}, {"height", 600}};
        QMetaObject::invokeMethod(picker, "place", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, a), Q_ARG(QVariant, bounds));
        return r.toMap();
    }
    QQuickItem *list() { return picker->property("listView").value<QQuickItem *>(); }
    QQuickItem *rowItem(int i) {
        QVariant it;
        QMetaObject::invokeMethod(list(), "itemAtIndex", Q_RETURN_ARG(QVariant, it), Q_ARG(QVariant, i));
        return it.value<QQuickItem *>();
    }
    void openAtTop() {
        QMetaObject::invokeMethod(picker, "openAt", Q_ARG(QVariant, QVariant::fromValue(root->property("anchor").value<QObject *>())));
        QTRY_VERIFY(picker->property("opened").toBool());
        QTRY_VERIFY(win->activeFocusItem() != nullptr);
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 800; height: 600; visible: true
                property alias picker: p
                property alias anchor: a
                property alias rows: m
                property string pickedName: ""
                property int pickedIndex: -2
                Rectangle { id: a; x: 100; y: 40; width: 120; height: 28 }
                ListModel { id: m }
                Component.onCompleted: {
                    const batch = [];
                    for (let i = 0; i < 10000; ++i)
                        batch.push({ name: "n" + i, section: i < 3 ? "内置" : "节点" });
                    m.append(batch);
                }
                SearchPicker {
                    id: p
                    model: m
                    textRole: "name"
                    sectionRole: "section"
                    keyRole: "name"
                    currentKey: "n2"
                    debounce: 150
                    onPicked: (index, row) => { pickedIndex = index; pickedName = row.name; }
                }
            })",
                  QUrl());
        root.reset(c.create());
        QVERIFY2(root, qPrintable(c.errorString()));
        win = qobject_cast<QQuickWindow *>(root.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        picker = root->property("picker").value<QObject *>();
        QVERIFY(picker);
    }

    void placement() {
        QCOMPARE(picker->property("width").toInt(), 380);
        // room below: under the anchor at the preferred height
        QVariantMap r = place(rect(100, 40, 120, 28));
        QCOMPARE(r.value("upward").toBool(), false);
        QCOMPARE(r.value("y").toInt(), 72);
        QCOMPARE(r.value("height").toInt(), 460);
        QCOMPARE(r.value("x").toInt(), 100);
        // at the bottom: above it, still the preferred height
        r = place(rect(100, 540, 120, 28));
        QCOMPARE(r.value("upward").toBool(), true);
        QCOMPARE(r.value("height").toInt(), 460);
        QCOMPARE(r.value("y").toInt(), 540 - 4 - 460);
        // neither side fits: the roomier side with a shorter list, the anchor left uncovered
        r = place(rect(100, 300, 120, 28)); // below 260, above 288
        QCOMPARE(r.value("upward").toBool(), true);
        QCOMPARE(r.value("height").toInt(), 288);
        QCOMPARE(r.value("y").toInt(), 8);
        r = place(rect(100, 280, 120, 28)); // below 280, above 268
        QCOMPARE(r.value("upward").toBool(), false);
        QCOMPARE(r.value("height").toInt(), 280);
        QCOMPARE(r.value("y").toInt(), 312);
        // never shorter than minimumHeight, even when that covers part of the anchor's side
        r = place(rect(100, 100, 120, 400)); // below 88, above 88
        QCOMPARE(r.value("height").toInt(), 240);
        // right edges lined up, then clamped inside the window
        picker->setProperty("edge", int(Qt::AlignRight));
        QCOMPARE(place(rect(600, 40, 120, 28)).value("x").toInt(), 720 - 380);
        QCOMPARE(place(rect(0, 40, 60, 28)).value("x").toInt(), 8);
        picker->setProperty("edge", int(Qt::AlignLeft));
        QCOMPARE(place(rect(700, 40, 60, 28)).value("x").toInt(), 800 - 380 - 8);
    }

    void openBesideAnchor() {
        openAtTop();
        QCOMPARE(picker->property("upward").toBool(), false);
        QCOMPARE(picker->property("y").toInt(), 72);
        QCOMPARE(picker->property("height").toInt(), 460);
        // 10 000 rows, only the ones in view (and the cache buffer) are made
        QCOMPARE(picker->property("count").toInt(), 10000);
        QVERIFY2(list()->property("contentItem").value<QQuickItem *>()->childItems().size() < 80,
                 "the list made far more rows than it shows");
        // the check sits on the current row only
        QVERIFY(rowItem(2));
        QCOMPARE(rowItem(2)->property("current").toBool(), true);
        QCOMPARE(rowItem(1)->property("current").toBool(), false);
        QTest::keyClick(win, Qt::Key_Escape);
        QTRY_VERIFY(!picker->property("visible").toBool());
    }

    void debouncedSearch() {
        openAtTop();
        QSignalSpy spy(picker, SIGNAL(searchChanged(QString)));
        QTest::keyClick(win, 'h');
        QTest::keyClick(win, 'k');
        QCOMPARE(picker->property("query").toString(), QStringLiteral("hk"));
        QCOMPARE(spy.count(), 0); // nothing before the debounce
        QTRY_COMPARE(spy.count(), 1);
        QCOMPARE(spy.at(0).at(0).toString(), QStringLiteral("hk"));
        QTest::qWait(250);
        QCOMPARE(spy.count(), 1); // once for the burst
        // reopening clears the line and says so at once
        QTest::keyClick(win, Qt::Key_Escape);
        QTRY_VERIFY(!picker->property("visible").toBool());
        openAtTop();
        QCOMPARE(picker->property("query").toString(), QString());
        QCOMPARE(spy.count(), 2);
        QCOMPARE(spy.at(1).at(0).toString(), QString());
        QTest::keyClick(win, Qt::Key_Escape);
        QTRY_VERIFY(!picker->property("visible").toBool());
    }

    void keyboard() {
        openAtTop();
        QCOMPARE(picker->property("currentIndex").toInt(), -1);
        QTest::keyClick(win, Qt::Key_Down);
        QTest::keyClick(win, Qt::Key_Down);
        QTest::keyClick(win, Qt::Key_Down);
        QTest::keyClick(win, Qt::Key_Up);
        QCOMPARE(picker->property("currentIndex").toInt(), 1);
        QTest::keyClick(win, Qt::Key_Return);
        QCOMPARE(root->property("pickedIndex").toInt(), 1);
        QCOMPARE(root->property("pickedName").toString(), QStringLiteral("n1"));
        QTRY_VERIFY(!picker->property("visible").toBool());
        // Enter with nothing highlighted picks the first row
        openAtTop();
        QTest::keyClick(win, Qt::Key_Enter);
        QCOMPARE(root->property("pickedName").toString(), QStringLiteral("n0"));
        QTRY_VERIFY(!picker->property("visible").toBool());
        // PageDown moves a page of rows and keeps the highlight in view, far down the list
        openAtTop();
        for (int k = 0; k < 40; ++k)
            QTest::keyClick(win, Qt::Key_PageDown);
        const int at = picker->property("currentIndex").toInt();
        QVERIFY(at > 300);
        QVERIFY(rowItem(at));
        QTest::keyClick(win, Qt::Key_Return);
        QCOMPARE(root->property("pickedName").toString(), QStringLiteral("n%1").arg(at));
        QTRY_VERIFY(!picker->property("visible").toBool());
    }

    void loadMoreAtTheEnd() {
        QSignalSpy spy(picker, SIGNAL(loadMore()));
        picker->setProperty("hasMore", true);
        openAtTop();
        QTest::qWait(50);
        QCOMPARE(spy.count(), 0); // at the top of a long list: nothing yet
        QMetaObject::invokeMethod(list(), "positionViewAtEnd");
        QTRY_VERIFY(spy.count() >= 1);
        // while loading, no second ask
        picker->setProperty("loading", true);
        const int asked = spy.count();
        QMetaObject::invokeMethod(list(), "positionViewAtBeginning");
        QMetaObject::invokeMethod(list(), "positionViewAtEnd");
        QTest::qWait(50);
        QCOMPARE(spy.count(), asked);
        picker->setProperty("loading", false);
        picker->setProperty("hasMore", false);
        QTest::keyClick(win, Qt::Key_Escape);
        QTRY_VERIFY(!picker->property("visible").toBool());
    }

    void emptyAndLoading() {
        auto *rows = root->property("rows").value<QObject *>();
        QMetaObject::invokeMethod(rows, "clear");
        openAtTop();
        QCOMPARE(picker->property("count").toInt(), 0);
        // Enter on an empty list picks nothing and keeps the picker open
        root->setProperty("pickedName", QString());
        QTest::keyClick(win, Qt::Key_Return);
        QCOMPARE(root->property("pickedName").toString(), QString());
        QVERIFY(picker->property("visible").toBool());
        auto *empty = list()->parentItem()->findChild<QQuickItem *>(QStringLiteral("searchPickerEmpty"));
        auto *spinner = list()->parentItem()->findChild<QQuickItem *>(QStringLiteral("searchPickerLoading"));
        QVERIFY(empty && spinner);
        QVERIFY(empty->isVisible());
        QVERIFY(!spinner->isVisible());
        picker->setProperty("loading", true);
        QVERIFY(!empty->isVisible());
        QVERIFY(spinner->isVisible());
        picker->setProperty("loading", false);
        QTest::keyClick(win, Qt::Key_Escape);
        QTRY_VERIFY(!picker->property("visible").toBool());
    }
};

QTEST_MAIN(TestSearchPicker)
#include "tst_searchpicker.moc"
