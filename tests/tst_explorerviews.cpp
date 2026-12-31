// DetailList / ThumbnailGrid file-manager parts and the model-driven Menu: context signal (row, empty space, Menu
// key), in-place rename (F2, base name selected, Enter commits, Esc cancels), type-to-jump, column widths, keeping
// the selection by key across a re-sort / insert / reset of a 100 000 row model with only a screenful of delegates,
// and Menu entries from a model with triggered(id).
#include <HxUi/HxUi.h>

#include <QAbstractListModel>
#include <QElapsedTimer>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

#include <algorithm>

// name / path / dir rows; reverse() re-sorts in place (layoutChanged), insertFront() and reset() as a watcher would
class Files : public QAbstractListModel {
    Q_OBJECT
public:
    struct Row { QString name, path; bool dir; };
    QList<Row> rows;
    explicit Files(int n) {
        for (int i = 0; i < n; ++i)
            rows.append({QStringLiteral("file-%1.txt").arg(i, 6, 10, QLatin1Char('0')), QStringLiteral("/d/%1").arg(i), i % 10 == 0});
        rows[1].name = QStringLiteral("Beta.png");
        rows[2].name = QStringLiteral("banana.md");
        rows[3].name = QStringLiteral("alpha.tar.gz");
    }
    int rowCount(const QModelIndex &p = {}) const override { return p.isValid() ? 0 : int(rows.size()); }
    QVariant data(const QModelIndex &i, int role) const override {
        const Row &r = rows[i.row()];
        return role == Qt::UserRole ? QVariant(r.name) : role == Qt::UserRole + 1 ? QVariant(r.path) : QVariant(r.dir);
    }
    QHash<int, QByteArray> roleNames() const override {
        return {{Qt::UserRole, "name"}, {Qt::UserRole + 1, "path"}, {Qt::UserRole + 2, "dir"}};
    }
    Q_INVOKABLE void reverse() {
        emit layoutAboutToBeChanged();
        std::reverse(rows.begin(), rows.end());
        emit layoutChanged();
    }
    Q_INVOKABLE void insertFront(const QString &name) {
        beginInsertRows({}, 0, 0);
        rows.prepend({name, QStringLiteral("/new/") + name, false});
        endInsertRows();
    }
    Q_INVOKABLE void reset() {
        beginResetModel();
        rows.removeAt(0);
        endResetModel();
    }
};

class TestExplorerViews : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    Files small_{40};
    Files big_{100000};
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *list_ = nullptr, *grid_ = nullptr, *bigList_ = nullptr;
    QObject *menu_ = nullptr;

    static QList<int> ints(const QVariant &v) {
        QList<int> out;
        for (const QVariant &x : v.toList())
            out << x.toInt();
        return out;
    }
    void key(int k, Qt::KeyboardModifiers m = Qt::NoModifier) { QTest::keyClick(window_, Qt::Key(k), m); }
    // QTest::keyClicks takes a QWidget only; type ASCII text into a QWindow one key at a time
    void type(const char *text) { for (const char *c = text; *c; ++c) QTest::keyClick(window_, *c); }
    QQuickItem *editorOf(QQuickItem *view) { // the InlineRename: the one descendant with a hadFocus property
        for (QQuickItem *c : view->findChildren<QQuickItem *>())
            if (c->property("hadFocus").isValid())
                return c;
        return nullptr;
    }
    int delegates(QQuickItem *view) { return int(view->property("contentItem").value<QQuickItem *>()->childItems().size()); }

private slots:
    void initTestCase() {
        engine_.rootContext()->setContextProperty(QStringLiteral("smallFiles"), &small_);
        engine_.rootContext()->setContextProperty(QStringLiteral("bigFiles"), &big_);
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 600; height: 400; visible: true
                DetailList {
                    objectName: "list"; x: 0; y: 0; width: 600; height: 200
                    model: smallFiles; titleRole: "name"; keyRole: "path"; typeAheadRole: "name"; folderRole: "dir"
                    renamable: true
                    columns: [{ role: "path", title: "路径", width: 120 }, { role: "dir", title: "夹", width: 60 }]
                }
                ThumbnailGrid {
                    objectName: "grid"; x: 0; y: 200; width: 300; height: 200; cellSize: 80
                    model: smallFiles; titleRole: "name"; typeAheadRole: "name"; renamable: true
                }
                DetailList { objectName: "big"; x: 300; y: 200; width: 300; height: 200; model: bigFiles; titleRole: "name"; keyRole: "path"; typeAheadRole: "name" }
                function menuItem(m, i) { return m.itemAt(i); }
                function subMenu(m, i) { return m.menuAt(i); }
                Menu {
                    objectName: "menu"
                    MenuItem { text: "declared" }
                    model: [ { id: "open", text: "打开", icon: "folder-open", shortcut: "Enter" }, { separator: true },
                             { id: "off", text: "不可用", enabled: false },
                             { text: "新建", icon: "plus", children: [ { id: "dir", text: "文件夹" } ] } ]
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        list_ = win_->findChild<QQuickItem *>(QStringLiteral("list"));
        grid_ = win_->findChild<QQuickItem *>(QStringLiteral("grid"));
        bigList_ = win_->findChild<QQuickItem *>(QStringLiteral("big"));
        menu_ = win_->findChild<QObject *>(QStringLiteral("menu"));
        QVERIFY(list_ && grid_ && bigList_ && menu_);
    }

    void contextRequested() {
        QSignalSpy spy(list_, SIGNAL(contextRequested(int, qreal, qreal)));
        QTest::mouseClick(window_, Qt::RightButton, {}, QPoint(100, 30 + 2 * 30 + 15)); // header 30, row 2
        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy[0][0].toInt(), 2);
        QCOMPARE(ints(list_->property("selection")), QList<int>({2})); // an unselected row is selected first
        list_->forceActiveFocus();
        key(Qt::Key_Menu);
        QCOMPARE(spy.count(), 2);
        QCOMPARE(spy[1][0].toInt(), 2);
        QSignalSpy gspy(grid_, SIGNAL(contextRequested(int, qreal, qreal)));
        grid_->setProperty("model", QVariantList()); // empty grid: a right click is on empty space
        QTest::mouseClick(window_, Qt::RightButton, {}, QPoint(100, 300));
        QCOMPARE(gspy.count(), 1);
        QCOMPARE(gspy[0][0].toInt(), -1);
        grid_->setProperty("model", QVariant::fromValue<QObject *>(&small_));
    }

    void rename() {
        QSignalSpy spy(list_, SIGNAL(renameCommitted(int, QString)));
        list_->forceActiveFocus();
        QMetaObject::invokeMethod(list_, "select", Q_ARG(QVariant, 3), Q_ARG(QVariant, 0));
        key(Qt::Key_F2);
        QCOMPARE(list_->property("renameIndex").toInt(), 3);
        QQuickItem *ed = editorOf(list_);
        QVERIFY(ed && ed->isVisible());
        QCOMPARE(ed->property("text").toString(), QStringLiteral("alpha.tar.gz"));
        type("x"); // replaces the selected "alpha.tar" only
        QCOMPARE(ed->property("text").toString(), QStringLiteral("x.gz"));
        key(Qt::Key_Return);
        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy[0][0].toInt(), 3);
        QCOMPARE(spy[0][1].toString(), QStringLiteral("x.gz"));
        QCOMPARE(list_->property("renameIndex").toInt(), -1);
        QCOMPARE(window_->activeFocusItem(), list_); // the list itself has the keys again, not the hidden field
        list_->setProperty("renameIndex", 0); // a folder: the whole name is selected; Esc cancels
        type("y");
        QCOMPARE(editorOf(list_)->property("text").toString(), QStringLiteral("y"));
        key(Qt::Key_Escape);
        QCOMPARE(spy.count(), 1);
        QVERIFY(!editorOf(list_)->isVisible());
        // the grid's editor sits under the cell's thumbnail
        grid_->forceActiveFocus();
        grid_->setProperty("renameIndex", 1);
        QQuickItem *ged = editorOf(grid_);
        QVERIFY(ged && ged->isVisible() && ged->y() > 40);
        key(Qt::Key_Escape);
    }

    // a row partly under the overlay header: the row scrolls out from under it and the editor follows it (the editor
    // lives in the content item, so it scrolls with its row); the same for a grid cell further down
    void renameUnderHeader() {
        list_->forceActiveFocus();
        const qreal header = list_->property("headerItem").value<QQuickItem *>()->height();
        list_->setProperty("contentY", 10 * 30 - 20); // row 10's top 10 px under the 30 px header (view y 20)
        list_->setProperty("renameIndex", 10);
        QQuickItem *ed = editorOf(list_);
        QVERIFY(ed && ed->isVisible());
        QTRY_VERIFY2(ed->mapToItem(list_, QPointF(0, 0)).y() >= header,
                     qPrintable(QString::number(ed->mapToItem(list_, QPointF(0, 0)).y())));
        QVERIFY(ed->mapToItem(list_, QPointF(0, ed->height())).y() <= list_->height());
        key(Qt::Key_Escape);
        QVERIFY(!ed->isVisible());
        QCOMPARE(list_->property("renameIndex").toInt(), -1);
        list_->setProperty("contentY", -header);
        grid_->forceActiveFocus();
        grid_->setProperty("renameIndex", 37);
        QQuickItem *ged = editorOf(grid_);
        QVERIFY(ged && ged->isVisible());
        QTRY_VERIFY(grid_->property("contentY").toReal() > 0);
        const QPointF gtop = ged->mapToItem(grid_, QPointF(0, 0));
        QVERIFY2(gtop.y() > 0 && gtop.y() + ged->height() <= grid_->height(), qPrintable(QString::number(gtop.y())));
        key(Qt::Key_Escape);
        grid_->setProperty("contentY", 0);
    }

    void typeAhead() {
        list_->forceActiveFocus();
        QMetaObject::invokeMethod(list_, "select", Q_ARG(QVariant, 0), Q_ARG(QVariant, 0));
        type("b");
        QCOMPARE(list_->property("currentIndex").toInt(), 1); // Beta.png, case-insensitive
        type("a");
        QCOMPARE(list_->property("currentIndex").toInt(), 2); // "ba" refines to banana.md
        QTest::qWait(1100);                                   // a second later it starts over
        type("al");
        QCOMPARE(list_->property("currentIndex").toInt(), 3);
        QCOMPARE(ints(list_->property("selection")), QList<int>({3}));
    }

    void columnWidths() {
        const qreal title = list_->property("titleWidth").toReal();
        QMetaObject::invokeMethod(list_, "setColumnWidth", Q_ARG(QVariant, 0), Q_ARG(QVariant, 200));
        QCOMPARE(list_->property("columnWidths").toList().at(0).toInt(), 200);
        QCOMPARE(list_->property("titleWidth").toReal(), title - 80);
        list_->setProperty("columnWidths", QVariantList()); // bound back from settings
        QCOMPARE(list_->property("titleWidth").toReal(), title);
    }

    void keepByKey() {
        QMetaObject::invokeMethod(list_, "select", Q_ARG(QVariant, 5), Q_ARG(QVariant, 0));
        QMetaObject::invokeMethod(list_, "select", Q_ARG(QVariant, 7), Q_ARG(QVariant, int(Qt::ControlModifier)));
        small_.reverse();
        QTRY_COMPARE(ints(list_->property("selection")), QList<int>({32, 34}));
        QCOMPARE(list_->property("currentIndex").toInt(), 32);
        small_.insertFront(QStringLiteral("new"));
        QTRY_COMPARE(ints(list_->property("selection")), QList<int>({33, 35}));
        small_.reset(); // drops the new row again
        QTRY_COMPARE(ints(list_->property("selection")), QList<int>({32, 34}));
    }

    void hundredThousandRows() {
        QCOMPARE(bigList_->property("count").toInt(), 100000);
        QVERIFY(delegates(bigList_) < 40); // virtualised: a screenful plus the cache buffer
        QMetaObject::invokeMethod(bigList_, "select", Q_ARG(QVariant, 99990), Q_ARG(QVariant, 0));
        QElapsedTimer t;
        t.start();
        big_.reverse();
        QTRY_COMPARE(ints(bigList_->property("selection")), QList<int>({9}));
        bigList_->forceActiveFocus();
        type("file-05");
        QCOMPARE(bigList_->property("currentIndex").toInt(), 99999 - 59999); // descending now: file-059999 comes first
        qInfo("re-sort restore + type-to-jump over 100k rows: %lld ms", t.elapsed());
        QVERIFY(delegates(bigList_) < 40);
    }

    void setSelectionInOnePass() {
        QVariantList half; // every other row of 100k, as a view keeping a big partial selection across a re-sort does
        for (int i = 99998; i >= 0; i -= 2)
            half << i;
        half << -1 << 100000 << 4; // outside the model, and a duplicate
        QElapsedTimer t;
        t.start();
        QMetaObject::invokeMethod(bigList_, "setSelection", Q_ARG(QVariant, QVariant(half)));
        const qint64 ms = t.elapsed();
        const QList<int> sel = ints(bigList_->property("selection"));
        QCOMPARE(sel.size(), 50000);
        QCOMPARE(sel.first(), 0);
        QCOMPARE(sel.last(), 99998);
        QVERIFY(std::is_sorted(sel.cbegin(), sel.cend()));
        QVERIFY(bigList_->property("selectionCount").toInt() == 50000);
        QVariant on, off;
        QMetaObject::invokeMethod(bigList_, "isSelected", Q_RETURN_ARG(QVariant, on), Q_ARG(QVariant, 4));
        QMetaObject::invokeMethod(bigList_, "isSelected", Q_RETURN_ARG(QVariant, off), Q_ARG(QVariant, 5));
        QVERIFY(on.toBool() && !off.toBool());
        qInfo("setSelection of 50 000 rows over 100k: %lld ms", ms);
        QMetaObject::invokeMethod(grid_, "setSelection", Q_ARG(QVariant, QVariant(QVariantList{6, 2, 2, 99})));
        QCOMPARE(ints(grid_->property("selection")), QList<int>({2, 6}));
        QMetaObject::invokeMethod(bigList_, "clearSelection");
        QMetaObject::invokeMethod(grid_, "clearSelection");
    }

    QObject *call(const char *fn, QObject *m, int i) {
        QVariant out;
        QMetaObject::invokeMethod(win_.get(), fn, Q_RETURN_ARG(QVariant, out), Q_ARG(QVariant, QVariant::fromValue(m)),
                                  Q_ARG(QVariant, i));
        return out.value<QObject *>();
    }

    void modelMenu() {
        QCOMPARE(menu_->property("count").toInt(), 5); // declared item + 4 entries
        QSignalSpy spy(menu_, SIGNAL(triggered(QVariant)));
        QObject *open = call("menuItem", menu_, 1);
        QVERIFY(open);
        QCOMPARE(open->property("text").toString(), QStringLiteral("打开"));
        QCOMPARE(open->property("iconName").toString(), QStringLiteral("folder-open"));
        QCOMPARE(open->property("shortcut").toString(), QStringLiteral("Enter"));
        QMetaObject::invokeMethod(open, "triggered");
        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy[0][0].toString(), QStringLiteral("open"));
        QVERIFY(!call("menuItem", menu_, 3)->property("enabled").toBool());
        QObject *sub = call("subMenu", menu_, 4);
        QVERIFY(sub);
        QCOMPARE(sub->property("title").toString(), QStringLiteral("新建"));
        QCOMPARE(sub->property("count").toInt(), 1);
        QCOMPARE(call("menuItem", menu_, 4)->property("iconName").toString(), QStringLiteral("plus"));
        QMetaObject::invokeMethod(call("menuItem", sub, 0), "triggered");
        QCOMPARE(spy.count(), 2);
        QCOMPARE(spy[1][0].toString(), QStringLiteral("dir"));
        menu_->setProperty("model", QVariantList{QVariantMap{{"id", 1}, {"text", "one"}}}); // a new model rebuilds
        QCOMPARE(menu_->property("count").toInt(), 2);
    }
};

QTEST_MAIN(TestExplorerViews)
#include "tst_explorerviews.moc"
