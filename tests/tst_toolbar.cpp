// Toolbar, PageHeader and OptionSelect (ports of HX-UI 2.33.0 toolbar.tsx, page-header.tsx, option-select.tsx):
// the toolbar's single Tab stop and roving arrows (Home / End, wrap, vertical, a segmented control handing the key
// on at its ends, a search field left alone); the page header's narrow mode and its actions never shrinking; the
// option select's grouping, "" versus none, number values keeping their type, disabled options skipped by the
// keys, type-ahead, and the list opening upward when there is no room below.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestToolbar : public QObject {
    Q_OBJECT

    QQmlEngine engine;
    QScopedPointer<QObject> root;
    QQuickWindow *win = nullptr;

    QQuickItem *item(const char *name) { return root->findChild<QQuickItem *>(QLatin1String(name)); }
    QString focused() {
        for (QQuickItem *f = win->activeFocusItem(); f; f = f->parentItem())
            if (!f->objectName().isEmpty())
                return f->objectName();
        return {};
    }
    void key(int k) { QTest::keyClick(win, Qt::Key(k)); }
    // QTest::keyClicks takes a QWidget; this types into the window, one press and release per character
    void type(const QString &s) {
        for (const QChar c : s) {
            const bool latin = c.unicode() < 128 && c.isLetter();
            const Qt::Key k = latin ? Qt::Key(Qt::Key_A + (c.toUpper().unicode() - 'A')) : Qt::Key_unknown;
            QTest::sendKeyEvent(QTest::Click, win, k, QString(c), Qt::NoModifier);
        }
    }
    void tabTo(const char *name) {
        item(name)->forceActiveFocus(Qt::TabFocusReason);
        QTRY_COMPARE(focused(), QString::fromLatin1(name));
    }
    QVariantList rows(QObject *select) { return select->property("rows").toList(); }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine);
        c.setData(R"(
            import QtQuick
            import QtQuick.Layouts
            import HxUi
            Window {
                width: 800; height: 600; visible: true
                property var picked: []
                Column {
                    Button { objectName: "before"; text: "前" }
                    Toolbar {
                        objectName: "bar"
                        width: 700
                        SegmentedControl { objectName: "seg"; size: "sm"; model: ["A", "B"] }
                        ToolbarSeparator {}
                        ToolbarButton { objectName: "b1"; text: "一" }
                        Row { ToolbarButton { objectName: "b2"; text: "二" } }
                        SearchField { objectName: "search"; size: "sm" }
                        ToolbarSpacer { objectName: "spacer" }
                        ToolbarButton { objectName: "b3"; text: "三" }
                    }
                    Button { objectName: "after"; text: "后" }
                    Toolbar {
                        objectName: "vbar"
                        orientation: Qt.Vertical
                        ToolbarButton { objectName: "v1"; text: "上" }
                        ToolbarSeparator { objectName: "vsep" }
                        ToolbarButton { objectName: "v2"; text: "下" }
                    }
                    PageHeader {
                        objectName: "header"
                        width: 700
                        title: "一个标题"
                        subtitle: "副标题"
                        subtitleNarrow: "hide"
                        Button { objectName: "action"; text: "一个不会被压缩的操作" }
                    }
                    OptionSelect {
                        objectName: "select"
                        options: [ { value: "", label: "全部" }, { value: 1, label: "一", group: "G1" },
                                   { value: 2, label: "二", group: "G2", disabled: true }, { value: "1", label: "字符串一", group: "G1" },
                                   { value: 3, label: "三", group: "G2" }, { value: 4, label: "四", group: "G2", textValue: "si" } ]
                        onActivated: v => picked = picked.concat([v])
                    }
                }
                OptionSelect {
                    objectName: "low"
                    y: 560
                    options: [1, 2, 3, 4, 5, 6, 7, 8].map(n => ({ value: n }))
                    value: 3
                }
            })",
                  QUrl());
        root.reset(c.create());
        QVERIFY2(root, qPrintable(c.errorString()));
        win = qobject_cast<QQuickWindow *>(root.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        QTRY_COMPARE(item("bar")->property("stops").toList().size(), 4); // seg, b1, b2 (in a Row), b3; not the search
    }

    // Tab goes into the toolbar once (its current item), then to the search field (its own stop), then out
    void oneTabStop() {
        tabTo("before");
        key(Qt::Key_Tab);
        QTRY_COMPARE(focused(), QStringLiteral("seg"));
        key(Qt::Key_Tab);
        QTRY_COMPARE(focused(), QStringLiteral("search"));
        key(Qt::Key_Tab);
        QTRY_COMPARE(focused(), QStringLiteral("after"));
    }

    // Right past the segmented control's last option moves on; Right / Left walk, Home / End, and the wrap
    void arrows() {
        tabTo("seg");
        QObject *seg = item("seg");
        seg->setProperty("currentIndex", 0);
        key(Qt::Key_Right); // A -> B: the control takes it
        QCOMPARE(seg->property("currentIndex").toInt(), 1);
        QCOMPARE(focused(), QStringLiteral("seg"));
        key(Qt::Key_Right); // past B: the toolbar moves on
        QTRY_COMPARE(focused(), QStringLiteral("b1"));
        key(Qt::Key_Right);
        QTRY_COMPARE(focused(), QStringLiteral("b2"));
        key(Qt::Key_Right); // skips the search field
        QTRY_COMPARE(focused(), QStringLiteral("b3"));
        QVERIFY(item("b3")->property("visualFocus").toBool());
        key(Qt::Key_Right); // wraps
        QTRY_COMPARE(focused(), QStringLiteral("seg"));
        key(Qt::Key_End);
        QTRY_COMPARE(focused(), QStringLiteral("b3"));
        key(Qt::Key_Home);
        QTRY_COMPARE(focused(), QStringLiteral("seg"));
        seg->setProperty("currentIndex", 0);
        key(Qt::Key_Left); // at A: the toolbar wraps to the end
        QTRY_COMPARE(focused(), QStringLiteral("b3"));
        // the item moved to is the Tab stop now: Tab from before passes seg / b1 / b2 and the search field (its
        // own stop, ahead of b3) to land on it
        tabTo("before");
        key(Qt::Key_Tab);
        QTRY_COMPARE(focused(), QStringLiteral("search"));
        key(Qt::Key_Tab);
        QTRY_COMPARE(focused(), QStringLiteral("b3"));
    }

    // the arrows inside the search field move its cursor; the toolbar does not take them
    void searchKeepsArrows() {
        tabTo("search");
        type(QStringLiteral("abc"));
        key(Qt::Key_Left);
        QCOMPARE(focused(), QStringLiteral("search"));
        QCOMPARE(item("search")->property("cursorPosition").toInt(), 2);
        key(Qt::Key_Home);
        QCOMPARE(focused(), QStringLiteral("search"));
    }

    void vertical() {
        QQuickItem *v1 = item("v1"), *v2 = item("v2"), *sep = item("vsep");
        QVERIFY(v2->y() > v1->y());
        QCOMPARE(sep->height(), 1.0 / qMax(1.0, win->devicePixelRatio()));
        tabTo("v1");
        key(Qt::Key_Right); // not this orientation's key
        QCOMPARE(focused(), QStringLiteral("v1"));
        key(Qt::Key_Down);
        QTRY_COMPARE(focused(), QStringLiteral("v2"));
        key(Qt::Key_Up);
        QTRY_COMPARE(focused(), QStringLiteral("v1"));
    }

    void spacerPushesToTheEnd() {
        QQuickItem *bar = item("bar"), *b3 = item("b3");
        const QPointF end = b3->mapToItem(bar, QPointF(b3->width(), 0));
        QVERIFY2(qAbs(end.x() - bar->width()) < 1.5, qPrintable(QString::number(end.x())));
        QVERIFY(item("spacer")->width() > 50);
    }

    // narrow: the subtitle hides (subtitleNarrow "hide"), the actions keep their width and the title elides
    void pageHeader() {
        QQuickItem *h = item("header"), *action = item("action");
        QVERIFY(h->implicitHeight() >= 56);
        QVERIFY(item("pageHeaderSubtitle")->isVisible());
        const qreal w = action->width();
        h->setWidth(300);
        QTRY_VERIFY(h->property("narrow").toBool());
        QTRY_VERIFY(!item("pageHeaderSubtitle")->isVisible());
        QCOMPARE(action->width(), w);
        QTRY_VERIFY(action->mapToItem(h, QPointF(action->width(), 0)).x() <= h->width());
        h->setWidth(700);
        QTRY_VERIFY(item("pageHeaderSubtitle")->isVisible());
    }

    // groups in first-seen order (no group first), each after the first behind a separator, labels named
    void grouping() {
        QObject *s = item("select");
        QStringList kinds;
        for (const QVariant &r : rows(s)) {
            const QVariantMap m = r.toMap();
            kinds << (m["kind"] == "option" ? m["option"].toMap()["label"].toString() : m["kind"] == "label" ? "#" + m["text"].toString() : "-");
        }
        QCOMPARE(kinds, QStringList({"全部", "-", "#G1", "一", "字符串一", "-", "#G2", "二", "三", "四"}));
    }

    // "" is an option, null is none; 1 and "1" are different values and the picked value keeps its type
    void valuesKeepTheirType() {
        QObject *s = item("select");
        QCOMPARE(s->property("currentIndex").toInt(), -1);
        s->setProperty("value", QString(""));
        QCOMPARE(s->property("currentIndex").toInt(), 0);
        s->setProperty("value", QVariant::fromValue(nullptr));
        QCOMPARE(s->property("currentIndex").toInt(), -1);
        s->setProperty("value", 1);
        QCOMPARE(s->property("currentIndex").toInt(), 1);
        s->setProperty("value", QStringLiteral("1"));
        QCOMPARE(s->property("currentIndex").toInt(), 3);
        QSignalSpy spy(s, SIGNAL(activated(QVariant)));
        QMetaObject::invokeMethod(s, "pick", Q_ARG(QVariant, 4));
        QCOMPARE(spy.size(), 1);
        const QVariant got = spy.at(0).at(0).value<QVariant>();
        QVERIFY2(got.typeId() == QMetaType::Int || got.typeId() == QMetaType::Double, got.typeName());
        QCOMPARE(s->property("value").toInt(), 3);
        QMetaObject::invokeMethod(s, "pick", Q_ARG(QVariant, 2)); // disabled: nothing
        QCOMPARE(spy.size(), 1);
        QCOMPARE(s->property("value").toInt(), 3);
    }

    // Down opens on the chosen row; Down skips the disabled row; Enter picks; Esc closes; type-ahead
    void keys() {
        QObject *s = item("select");
        s->setProperty("value", 1);
        tabTo("select");
        key(Qt::Key_Down);
        QTRY_VERIFY(s->property("opened").toBool());
        QCOMPARE(s->property("highlighted").toInt(), 3); // row of "一"
        key(Qt::Key_Down);
        QCOMPARE(s->property("highlighted").toInt(), 4); // 字符串一
        key(Qt::Key_Down);
        QCOMPARE(s->property("highlighted").toInt(), 8); // past the separator, the label and disabled 二: 三
        key(Qt::Key_End);
        QCOMPARE(s->property("highlighted").toInt(), 9);
        key(Qt::Key_Home);
        QCOMPARE(s->property("highlighted").toInt(), 0);
        type(QStringLiteral("s")); // textValue "si"
        QCOMPARE(s->property("highlighted").toInt(), 9);
        key(Qt::Key_Return);
        QTRY_VERIFY(!s->property("opened").toBool());
        QCOMPARE(s->property("value").toInt(), 4);
        QTRY_COMPARE(focused(), QStringLiteral("select"));
        key(Qt::Key_Space);
        QTRY_VERIFY(s->property("opened").toBool());
        key(Qt::Key_Escape);
        QTRY_VERIFY(!s->property("opened").toBool());
        QCOMPARE(s->property("value").toInt(), 4);
        QTest::qWait(1100); // the type-ahead buffer empties
        type(QStringLiteral("全")); // on the closed trigger: picks
        QTRY_COMPARE(s->property("value").toString(), QString(""));
        QVERIFY(!s->property("opened").toBool());
    }

    // a trigger at the window's bottom opens upward, the list kept inside the window
    void opensUpward() {
        QObject *s = item("low");
        QMetaObject::invokeMethod(s, "openPopup");
        QTRY_VERIFY(s->property("opened").toBool());
        QQuickItem *list = s->property("listView").value<QQuickItem *>();
        QVERIFY(list);
        const QPointF top = list->mapToScene(QPointF(0, 0));
        QVERIFY2(top.y() < 560 && top.y() >= 0, qPrintable(QString::number(top.y())));
        QVERIFY(top.y() + list->height() <= 560);
        QMetaObject::invokeMethod(s, "closePopup");
        QTRY_VERIFY(!s->property("opened").toBool());
    }
};

QTEST_MAIN(TestToolbar)
#include "tst_toolbar.moc"
