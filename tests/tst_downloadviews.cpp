// Download components in a window: TransferRow (keys and buttons ask with the right signal for the status, eta
// from speed, actions only on hover / focus / selection), FileTreeSelector (opens the tree, Space toggles the
// current row, Ctrl+A / Ctrl+I, the summary follows), SegmentMap (cells and progress, highlight box at byte
// offsets, hoverIndex), SegmentTable linked with a map both ways, SegmentLegend (states shown), SpeedGraph
// (window and stats) and DropZone (what it accepts, Space asks for a picker).
#include <HxUi/HxUi.h>

#include <QAbstractItemModel>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestDownloadViews : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;

    QQuickItem *item(const char *name) const { return win_->findChild<QQuickItem *>(QString::fromLatin1(name)); }
    static QQuickItem *child(QQuickItem *root, const char *name) {
        for (QQuickItem *c : root->findChildren<QQuickItem *>())
            if (c->objectName() == QLatin1String(name)) return c;
        return nullptr;
    }
    // by the visual tree (Repeater delegates are not QObject children of the view)
    static QQuickItem *visual(QQuickItem *root, const char *name) {
        for (QQuickItem *c : root->childItems()) {
            if (c->objectName() == QLatin1String(name)) return c;
            if (QQuickItem *d = visual(c, name)) return d;
        }
        return nullptr;
    }
    static QList<QQuickItem *> visualAll(QQuickItem *root) {
        QList<QQuickItem *> out;
        for (QQuickItem *c : root->childItems()) out << c << visualAll(c);
        return out;
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import QtQuick.Layouts
            import HxUi
            Window {
                width: 1400; height: 800; visible: true
                Component.onCompleted: Theme.reducedMotion = true
                Column {
                    width: 640; spacing: 8
                    TransferRow { objectName: "row"; width: 640; name: "a.mkv"; totalBytes: 150; doneBytes: 50; speed: 10 }
                    SegmentMap {
                        objectName: "map"; width: 640; total: 400
                        segments: [{ begin: 0, end: 200, done: 200, state: "done" }, { begin: 200, end: 400, done: 100, state: "active" }]
                    }
                    SpeedGraph { objectName: "graph"; width: 640; windowSeconds: 10; down: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 99]; up: [] }
                    DropZone { objectName: "drop"; width: 300; placeholder: true; filter: (urls, text) => urls.length > 0 || text.startsWith("magnet:") }
                    FileTreeSelector {
                        objectName: "tree"; width: 640; height: 300
                        files: [{ path: "Show/e1.mkv", size: 100 }, { path: "Show/e2.mkv", size: 200 }, { path: "notes.txt", size: 5 }]
                    }
                }
                Column {
                    x: 710; width: 640; spacing: 8
                    readonly property var segs: [{ begin: 0, end: 100, done: 100, state: "done" },
                                                 { begin: 100, end: 300, done: 50, state: "active", speed: 2048 },
                                                 { begin: 300, end: -1, done: 0, state: "pending" }]
                    SegmentMap { id: linkedMap; objectName: "linkedMap"; width: 640; total: 400; segments: parent.segs; highlight: table.hoverRow }
                    SegmentTable { id: table; objectName: "table"; width: 640; segments: parent.segs; highlight: linkedMap.hoverIndex }
                    SegmentLegend { objectName: "legend"; width: 640; segments: parent.segs }
                    TransferRow {
                        objectName: "honestRow"; width: 640; name: "b.iso"; status: "connecting"
                        statusText: "解析中"; statusTone: "warning"; indeterminateBar: false; sizeText: "等待服务器"
                        extraActions: [ IconButton { objectName: "copyButton"; size: 28; iconName: "link"; focusPolicy: Qt.NoFocus } ]
                    }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
    }

    void transferRow() {
        QQuickItem *row = item("row");
        QVERIFY(row);
        QCOMPARE(row->property("eta").toReal(), 10.0);
        QCOMPARE(row->property("progress").toReal(), 1.0 / 3);
        QQuickItem *primary = child(row, "primaryButton");
        QVERIFY(primary);
        QTest::mouseMove(window_, QPoint(690, 790)); // the offscreen cursor starts at (0, 0), over the row
        QTRY_VERIFY(!row->property("hovered").toBool());
        QCOMPARE(primary->parentItem()->opacity(), 0.0); // actions hidden while idle
        QSignalSpy pause(row, SIGNAL(pauseRequested()));
        QSignalSpy resume(row, SIGNAL(resumeRequested()));
        QSignalSpy open(row, SIGNAL(openRequested()));
        QSignalSpy activated(row, SIGNAL(activated()));
        QSignalSpy more(row, SIGNAL(moreRequested(qreal, qreal)));
        row->forceActiveFocus();
        QTRY_COMPARE(primary->parentItem()->opacity(), 1.0); // shown with focus
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(pause.size(), 1);
        row->setProperty("status", QStringLiteral("paused"));
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(resume.size(), 1);
        QMetaObject::invokeMethod(primary, "clicked");
        QCOMPARE(resume.size(), 2);
        row->setProperty("status", QStringLiteral("done"));
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(open.size(), 1);
        QCOMPARE(pause.size(), 1);
        QTest::keyClick(window_, Qt::Key_Return);
        QCOMPARE(activated.size(), 1);
        QTest::keyClick(window_, Qt::Key_F10, Qt::ShiftModifier);
        QCOMPARE(more.size(), 1);
        QMetaObject::invokeMethod(child(row, "moreButton"), "clicked");
        QCOMPARE(more.size(), 2);
        row->setProperty("totalBytes", 0);
        row->setProperty("status", QStringLiteral("downloading"));
        QCOMPARE(row->property("progress").toReal(), -1.0); // unknown size
        QCOMPARE(row->property("eta").toReal(), -1.0);
    }

    void transferRowHonest() {
        QQuickItem *row = item("honestRow");
        QVERIFY(row);
        QQuickItem *badge = visual(row, "statusBadge");
        QQuickItem *bar = visual(row, "progressBar");
        QQuickItem *size = visual(row, "sizeLabel");
        QVERIFY(badge && bar && size);
        QCOMPARE(badge->property("text").toString(), QStringLiteral("解析中")); // not the built-in 连接中
        QCOMPARE(badge->property("tone").toString(), QStringLiteral("warning"));
        QCOMPARE(size->property("text").toString(), QStringLiteral("等待服务器"));
        QCOMPARE(row->property("progress").toReal(), -1.0);
        QVERIFY(!bar->property("indeterminate").toBool()); // no running bar for an unknown size
        QCOMPARE(bar->property("value").toReal(), 0.0);
        row->setProperty("indeterminateBar", true); // the default, as before
        QVERIFY(bar->property("indeterminate").toBool());
        row->setProperty("indeterminateBar", false);

        row->setProperty("statusText", QString());
        row->setProperty("statusTone", QString());
        QCOMPARE(badge->property("text").toString(), QStringLiteral("连接中"));
        QCOMPARE(badge->property("tone").toString(), QStringLiteral("info"));
        row->setProperty("sizeText", QString());
        QVERIFY(size->property("text").toString().endsWith(QStringLiteral("未知大小")));

        // the host's own action sits with the built-in ones and fades with them
        QQuickItem *copy = visual(row, "copyButton");
        QQuickItem *more = visual(row, "moreButton");
        QVERIFY(copy && more);
        QCOMPARE(copy->parentItem()->parentItem(), more->parentItem());
        QTest::mouseMove(window_, QPoint(690, 790));
        QTRY_VERIFY(!row->property("hovered").toBool());
        QCOMPARE(more->parentItem()->opacity(), 0.0);
        QSignalSpy copied(copy, SIGNAL(clicked()));
        row->forceActiveFocus();
        QTRY_COMPARE(more->parentItem()->opacity(), 1.0);
        QTest::mouseClick(window_, Qt::LeftButton, {}, copy->mapToScene(QPointF(14, 14)).toPoint());
        QCOMPARE(copied.size(), 1);
        row->setProperty("defaultActions", false);
        QVERIFY(!more->isVisible());
        QVERIFY(!visual(row, "primaryButton")->isVisible());
        QVERIFY(copy->isVisible());
    }

    void segmentMap() {
        QQuickItem *map = item("map");
        QTRY_VERIFY(map->property("cellCount").toInt() > 10);
        QCOMPARE(map->property("progress").toReal(), 0.75);
    }

    void segmentMapHighlightAndHover() {
        QQuickItem *map = item("map");
        QQuickItem *box = child(map, "highlightBox");
        QVERIFY(box);
        QCOMPARE(map->property("highlight").toInt(), -1);
        QVERIFY(!box->isVisible());
        map->setProperty("highlight", 1); // bytes 200..400 of 400 on a 640 px bar: x 320, width 320
        QVERIFY(box->isVisible());
        QTRY_COMPARE(box->x(), 318.0);                 // 2 px outside the segment's first byte
        QTRY_COMPARE(box->width(), 322.0);             // up to the map's right edge, not past it
        QCOMPARE(box->height(), map->property("thickness").toReal() + 6);
        map->setProperty("highlight", 0);
        QTRY_COMPARE(box->x(), 0.0);                   // clamped inside the map
        QTRY_COMPARE(box->width(), 324.0);
        map->setProperty("highlight", 7);              // out of range: no box
        QVERIFY(!box->isVisible());
        map->setProperty("highlight", -1);

        // hoverIndex is the segment under the pointer, at its true byte offset
        const QPointF a = map->mapToScene(QPointF(100, 4));  // byte 62: segment 0
        const QPointF b = map->mapToScene(QPointF(500, 4));  // byte 312: segment 1
        QTest::mouseMove(window_, a.toPoint());
        QTRY_COMPARE(map->property("hoverIndex").toInt(), 0);
        QTest::mouseMove(window_, b.toPoint());
        QTRY_COMPARE(map->property("hoverIndex").toInt(), 1);
        QTest::mouseMove(window_, QPoint(690, 790));
        QTRY_COMPARE(map->property("hoverIndex").toInt(), -1);
    }

    void segmentTable() {
        QQuickItem *table = item("table");
        QQuickItem *map = item("linkedMap");
        QVERIFY(table && map);
        QQuickItem *row1 = visual(table, "segmentRow1");
        QQuickItem *row2 = visual(table, "segmentRow2");
        QVERIFY(row1 && row2 && !visual(table, "segmentRow3"));
        QCOMPARE(visual(row1, "stateCell")->property("text").toString(), QStringLiteral("下载中"));
        bool unknown = false, speed = false;
        for (QQuickItem *c : visualAll(row2))
            unknown |= c->property("text").toString() == QStringLiteral("未知"); // end < 0: length unknown
        for (QQuickItem *c : visualAll(row1))
            speed |= c->property("text").toString() == QStringLiteral("2.0 KB/s");
        QVERIFY(unknown);
        QVERIFY(speed);

        // hovering a row boxes its segment on the map
        QCOMPARE(table->property("hoverRow").toInt(), -1);
        QTest::mouseMove(window_, row1->mapToScene(QPointF(row1->width() / 2, row1->height() / 2)).toPoint());
        QTRY_COMPARE(table->property("hoverRow").toInt(), 1);
        QCOMPARE(map->property("highlight").toInt(), 1);
        QVERIFY(child(map, "highlightBox")->isVisible());
        // hovering the map lights the segment's row
        QTest::mouseMove(window_, map->mapToScene(QPointF(32, 4)).toPoint()); // byte 20: segment 0
        QTRY_COMPARE(table->property("hoverRow").toInt(), -1);
        QTRY_COMPARE(table->property("highlight").toInt(), 0);
        QTest::mouseMove(window_, QPoint(690, 790));
        QTRY_COMPARE(table->property("highlight").toInt(), -1);
        QVERIFY(!child(map, "highlightBox")->isVisible());
    }

    void segmentLegend() {
        QQuickItem *legend = item("legend");
        QCOMPARE(legend->property("items").toList().size(), 4); // 已下载, 正在写入, 未下载, 部分写入
        legend->setProperty("segments", QVariantList{QVariantMap{{"begin", 0}, {"end", 1}, {"state", "failed"}}});
        QCOMPARE(legend->property("items").toList().size(), 5); // + 失败, only while a segment failed
        legend->setProperty("adaptive", false);
        QCOMPARE(legend->property("items").toList().size(), 6); // every state
        legend->setProperty("partial", false);
        QCOMPARE(legend->property("items").toList().size(), 5);
        legend->setProperty("pieces", true);
        const QVariantList items = legend->property("items").toList();
        QCOMPARE(items.size(), 2); // 已有, 缺少
        QCOMPARE(items.first().toMap().value("text").toString(), QStringLiteral("已有"));
    }

    void speedGraph() {
        QQuickItem *graph = item("graph");
        QCOMPARE(graph->property("capacity").toInt(), 11);
        QCOMPARE(graph->property("downShown").toList().size(), 11); // only the window
        const QVariantMap s = graph->property("downStats").toMap();
        QCOMPARE(s.value("peak").toReal(), 99.0);
        QCOMPARE(s.value("n").toInt(), 11);
    }

    void dropZone() {
        QQuickItem *drop = item("drop");
        QVariant ok;
        QMetaObject::invokeMethod(drop, "acceptable", Q_RETURN_ARG(QVariant, ok), Q_ARG(QVariant, QVariantList{}),
                                  Q_ARG(QVariant, QStringLiteral("magnet:?xt=urn:btih:abc")));
        QVERIFY(ok.toBool());
        QMetaObject::invokeMethod(drop, "acceptable", Q_RETURN_ARG(QVariant, ok), Q_ARG(QVariant, QVariantList{}),
                                  Q_ARG(QVariant, QStringLiteral("hello")));
        QVERIFY(!ok.toBool()); // refused by the filter
        drop->setProperty("acceptText", false);
        QMetaObject::invokeMethod(drop, "acceptable", Q_RETURN_ARG(QVariant, ok), Q_ARG(QVariant, QVariantList{}),
                                  Q_ARG(QVariant, QStringLiteral("magnet:?xt=urn:btih:abc")));
        QVERIFY(!ok.toBool()); // text not wanted
        QVERIFY(!drop->property("accepting").toBool());
        QSignalSpy browse(drop, SIGNAL(browseRequested()));
        drop->forceActiveFocus();
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(browse.size(), 1);
    }

    void fileTreeSelector() {
        QQuickItem *tree = item("tree");
        QObject *model = tree->property("model").value<QObject *>();
        QVERIFY(model);
        QCOMPARE(model->property("selectedCount").toInt(), 3);
        QQuickItem *view = nullptr;
        for (QQuickItem *c : tree->findChildren<QQuickItem *>())
            if (c->inherits("QQuickTreeView")) view = c;
        QVERIFY(view);
        QTRY_COMPARE(view->property("rows").toInt(), 4); // Show (opened), e1, e2, notes.txt
        view->forceActiveFocus();
        QTest::keyClick(window_, Qt::Key_Space); // no current row yet: the first (the Show folder)
        QCOMPARE(model->property("checkedFiles").value<QList<int>>(), (QList<int>{2}));
        QTest::keyClick(window_, Qt::Key_Down); // e1
        QTest::keyClick(window_, Qt::Key_Space);
        QCOMPARE(model->property("checkedFiles").value<QList<int>>(), (QList<int>{0, 2}));
        QCOMPARE(model->property("selectedSize").toReal(), 105.0);
        QTest::keyClick(window_, Qt::Key_I, Qt::ControlModifier);
        QCOMPARE(model->property("checkedFiles").value<QList<int>>(), (QList<int>{1}));
        QTest::keyClick(window_, Qt::Key_A, Qt::ControlModifier);
        QCOMPARE(model->property("selectedCount").toInt(), 3);
        QQuickItem *summary = child(tree, "summary");
        QVERIFY(summary->property("text").toString().startsWith(QStringLiteral("已选 3 / 3 个文件")));
        QMetaObject::invokeMethod(child(tree, "noneButton"), "clicked");
        QCOMPARE(tree->property("selectedCount").toInt(), 0);

        // largest first: the open folder stays open, the rows reorder in place
        QAbstractItemModel *m = qobject_cast<QAbstractItemModel *>(model);
        QVERIFY(m);
        const QModelIndex show = m->index(0, 0);
        QCOMPARE(m->index(0, 0, show).data().toString(), QStringLiteral("e1.mkv"));
        tree->setProperty("sortBySize", true);
        QCOMPARE(model->property("sortOrder").toInt(), 1);
        QCOMPARE(m->index(0, 0, m->index(0, 0)).data().toString(), QStringLiteral("e2.mkv"));
        QCOMPARE(view->property("rows").toInt(), 4);
        tree->setProperty("sortBySize", false);
        QCOMPARE(m->index(0, 0, m->index(0, 0)).data().toString(), QStringLiteral("e1.mkv"));
        QCOMPARE(view->property("rows").toInt(), 4);
    }
};

QTEST_MAIN(TestDownloadViews)
#include "tst_downloadviews.moc"
