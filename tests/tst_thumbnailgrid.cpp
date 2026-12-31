// ThumbnailGrid: stretched columns, keyboard navigation and selection (Shift range, Ctrl move / toggle,
// Ctrl+A), Enter and double click activate, mouse modifiers, configurable roles, small decode size, checkMode
// (a click toggles, no activation, arrows and right click keep the selection) and the hover cell action.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestThumbnailGrid : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *grid_ = nullptr;

    QList<int> selection() const {
        QList<int> out;
        for (const QVariant &v : grid_->property("selection").toList())
            out << v.toInt();
        return out;
    }
    int current() const { return grid_->property("currentIndex").toInt(); }
    void key(int k, Qt::KeyboardModifiers m = Qt::NoModifier) { QTest::keyClick(window_, Qt::Key(k), m); }
    QPoint cellCentre(int i) const {
        const qreal w = grid_->property("cellWidth").toReal(), h = grid_->property("cellHeight").toReal();
        const int cols = grid_->property("columns").toInt();
        return QPoint(int((i % cols + 0.5) * w), int((i / cols) * h + h * 0.4));
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 500; height: 400; visible: true
                ThumbnailGrid {
                    objectName: "grid"; anchors.fill: parent; cellSize: 100; spacing: 8; titleRole: "name"
                    model: { const m = []; for (let i = 0; i < 30; ++i) m.push({ source: "", name: "n" + i }); return m; }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        grid_ = win_->findChild<QQuickItem *>(QStringLiteral("grid"));
        QVERIFY(grid_);
        grid_->forceActiveFocus();
    }

    void columnsStretch() {
        QCOMPARE(grid_->property("columns").toInt(), 4); // floor(500 / 108)
        QCOMPARE(grid_->property("cellWidth").toReal(), 125.0);
        QVERIFY(grid_->property("cacheBuffer").toInt() >= grid_->property("cellHeight").toInt());
        const int h = grid_->property("cellHeight").toInt();
        grid_->setProperty("showSubtitles", true); // a second caption line makes the cell taller
        QVERIFY(grid_->property("cellHeight").toInt() > h);
        grid_->setProperty("showSubtitles", false);
        QCOMPARE(grid_->property("cellHeight").toInt(), h);
    }

    void keyboardSelection() {
        key(Qt::Key_Right);
        QCOMPARE(current(), 0); // the first key lands on the first cell
        QCOMPARE(selection(), QList<int>({0}));
        key(Qt::Key_Down);
        QCOMPARE(current(), 4);
        key(Qt::Key_Right, Qt::ShiftModifier);
        key(Qt::Key_Right, Qt::ShiftModifier);
        QCOMPARE(selection(), QList<int>({4, 5, 6}));
        key(Qt::Key_Right, Qt::ControlModifier);
        QCOMPARE(current(), 7);
        QCOMPARE(selection(), QList<int>({4, 5, 6}));
        key(Qt::Key_Space, Qt::ControlModifier);
        QCOMPARE(selection(), QList<int>({4, 5, 6, 7}));
        key(Qt::Key_End);
        QCOMPARE(current(), 29);
        QCOMPARE(selection(), QList<int>({29}));
        key(Qt::Key_PageUp);
        QVERIFY(current() < 29);
        key(Qt::Key_Home);
        QCOMPARE(current(), 0);
        key(Qt::Key_A, Qt::ControlModifier);
        QCOMPARE(grid_->property("selectionCount").toInt(), 30);

        QSignalSpy activated(grid_, SIGNAL(activated(int)));
        key(Qt::Key_Return);
        QCOMPARE(activated.count(), 1);
        QCOMPARE(activated.at(0).at(0).toInt(), 0);
    }

    void mouseSelection() {
        QTest::mouseClick(window_, Qt::LeftButton, Qt::NoModifier, cellCentre(1));
        QCOMPARE(selection(), QList<int>({1}));
        QTest::mouseClick(window_, Qt::LeftButton, Qt::ShiftModifier, cellCentre(3));
        QCOMPARE(selection(), QList<int>({1, 2, 3}));
        QTest::mouseClick(window_, Qt::LeftButton, Qt::ControlModifier, cellCentre(2));
        QCOMPARE(selection(), QList<int>({1, 3}));
        QCOMPARE(current(), 2);
        QSignalSpy activated(grid_, SIGNAL(activated(int)));
        QTest::mouseDClick(window_, Qt::LeftButton, Qt::NoModifier, cellCentre(5));
        QCOMPARE(activated.count(), 1);
        QCOMPARE(activated.at(0).at(0).toInt(), 5);
    }

    void rolesAndDecodeSize() {
        bool sawTitle = false, sawImage = false;
        QList<QQuickItem *> items, todo{grid_};
        while (!todo.isEmpty()) { // the item tree: delegates are not QObject children of the view
            QQuickItem *i = todo.takeLast();
            items << i;
            todo << i->childItems();
        }
        for (QQuickItem *item : items) {
            if (item->inherits("QQuickText") && item->property("text").toString() == QLatin1String("n0"))
                sawTitle = true;
            if (item->inherits("QQuickImage")) {
                const QSize s = item->property("sourceSize").toSize();
                QVERIFY2(s.width() <= 160 * window_->devicePixelRatio() && s.width() > 0, qPrintable(QString::number(s.width())));
                QCOMPARE(s.width() % 32, 0);
                sawImage = true;
            }
        }
        QVERIFY(sawTitle);
        QVERIFY(sawImage);
    }

    QList<QQuickItem *> findNamed(const QString &name) const {
        QList<QQuickItem *> out, todo{grid_};
        while (!todo.isEmpty()) {
            QQuickItem *i = todo.takeLast();
            if (i->objectName() == name && i->isVisible())
                out << i;
            todo << i->childItems();
        }
        return out;
    }

    void checkMode() {
        QMetaObject::invokeMethod(grid_, "positionViewAtBeginning");
        QMetaObject::invokeMethod(grid_, "clearSelection");
        grid_->setProperty("checkMode", true);
        QTest::mouseClick(window_, Qt::LeftButton, Qt::NoModifier, cellCentre(1));
        QTest::mouseClick(window_, Qt::LeftButton, Qt::NoModifier, cellCentre(2));
        QCOMPARE(selection(), QList<int>({1, 2})); // a plain click adds, no Ctrl needed
        QTest::mouseClick(window_, Qt::LeftButton, Qt::NoModifier, cellCentre(1));
        QCOMPARE(selection(), QList<int>({2}));
        QTest::mouseClick(window_, Qt::LeftButton, Qt::ShiftModifier, cellCentre(5));
        QCOMPARE(selection(), QList<int>({1, 2, 3, 4, 5})); // the range from the last click joins the ticks
        key(Qt::Key_Right);
        QCOMPARE(current(), 6);
        QCOMPARE(selection(), QList<int>({1, 2, 3, 4, 5})); // arrows move without selecting
        QSignalSpy context(grid_, SIGNAL(contextRequested(int,qreal,qreal)));
        QTest::mouseClick(window_, Qt::RightButton, Qt::NoModifier, cellCentre(7));
        QCOMPARE(context.count(), 1);
        QCOMPARE(context.at(0).at(0).toInt(), 7);
        QCOMPARE(selection(), QList<int>({1, 2, 3, 4, 5})); // a right click keeps the ticks
        QSignalSpy activated(grid_, SIGNAL(activated(int)));
        QTest::mouseDClick(window_, Qt::LeftButton, Qt::NoModifier, cellCentre(9));
        QCOMPARE(activated.count(), 0);
        key(Qt::Key_Return);
        QCOMPARE(activated.count(), 1); // Enter still opens
        grid_->setProperty("checkMode", false);
        QTest::mouseClick(window_, Qt::LeftButton, Qt::NoModifier, cellCentre(2));
        QCOMPARE(selection(), QList<int>({2})); // back to plain select
    }

    void cellAction() {
        QMetaObject::invokeMethod(grid_, "positionViewAtBeginning");
        QTest::mouseMove(window_, cellCentre(6));
        QVERIFY(findNamed(QStringLiteral("cellAction")).isEmpty()); // off by default
        grid_->setProperty("cellActionIcon", QStringLiteral("x"));
        QTRY_COMPARE(findNamed(QStringLiteral("cellAction")).size(), 1); // only on the hovered cell
        QQuickItem *button = findNamed(QStringLiteral("cellAction")).first();
        QMetaObject::invokeMethod(grid_, "clearSelection");
        QSignalSpy triggered(grid_, SIGNAL(cellActionTriggered(int)));
        const QPoint p = button->mapToScene(QPointF(button->width() / 2, button->height() / 2)).toPoint();
        QVERIFY(QRect(cellCentre(6) - QPoint(int(grid_->property("cellWidth").toReal() / 2), int(grid_->property("cellHeight").toReal())),
                      QSize(int(grid_->property("cellWidth").toReal()), int(grid_->property("cellHeight").toReal() * 2)))
                    .contains(p)); // on cell 6
        QTest::mouseMove(window_, p);
        QTest::mouseClick(window_, Qt::LeftButton, Qt::NoModifier, p);
        QCOMPARE(triggered.count(), 1);
        QCOMPARE(triggered.at(0).at(0).toInt(), 6);
        QCOMPARE(selection(), QList<int>()); // the button's click is its own, the cell is not selected
        QTest::mouseMove(window_, cellCentre(7)); // the next cell in the row
        QTRY_VERIFY(findNamed(QStringLiteral("cellAction")).size() == 1
                    && findNamed(QStringLiteral("cellAction")).first()->mapToScene(QPointF(0, 0)).x() > p.x()); // follows the mouse
        grid_->setProperty("cellActionIcon", QString());
        QTRY_VERIFY(findNamed(QStringLiteral("cellAction")).isEmpty());
    }

    void modelResetClearsSelection() {
        QMetaObject::invokeMethod(grid_, "selectAll");
        QCOMPARE(grid_->property("selectionCount").toInt(), 30);
        grid_->setProperty("model", QVariantList{QVariantMap{{"source", ""}, {"name", "x"}}});
        QCOMPARE(grid_->property("selectionCount").toInt(), 0);
    }
};

QTEST_MAIN(TestThumbnailGrid)
#include "tst_thumbnailgrid.moc"
