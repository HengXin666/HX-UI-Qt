// TaskPanel: a progress tick updates the row in place (same delegate), the row buttons ask with the row index
// (pause on a running row, resume on a paused one, undo on a done row). PreviewOverlay: ← / → ask for the
// neighbour only when there is one, Space closes it; over a ThumbnailGrid with spaceSelects: false the host's Space
// opens it, the arrows go to the preview and not the grid, and closing gives the keyboard back to the grid.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestTaskPanel : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QObject *panel_ = nullptr;
    QObject *jobs_ = nullptr;
    QObject *peek_ = nullptr;
    QQuickItem *grid_ = nullptr;

    static void collect(QQuickItem *item, const QString &name, QList<QQuickItem *> &out) {
        for (QQuickItem *child : item->childItems()) {
            if (child->objectName() == name) out << child;
            collect(child, name, out);
        }
    }
    QQuickItem *row(int i) const {
        QList<QQuickItem *> rows;
        collect(qobject_cast<QQuickItem *>(panel_), QStringLiteral("taskRow"), rows);
        for (QQuickItem *r : rows)
            if (r->property("index").toInt() == i) return r;
        return nullptr;
    }
    static QQuickItem *button(QQuickItem *row, const char *name) {
        QList<QQuickItem *> out;
        collect(row, QString::fromLatin1(name), out);
        return out.value(0);
    }
    void setRole(int i, const char *role, const QVariant &v) {
        QMetaObject::invokeMethod(jobs_, "setProperty", Q_ARG(int, i), Q_ARG(QString, QString::fromLatin1(role)), Q_ARG(QVariant, v));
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
                property alias jobs: jobs
                property alias peek: peek
                ListModel {
                    id: jobs
                    ListElement { title: "复制"; progress: 0.2; detail: ""; state: "running"; canUndo: false }
                    ListElement { title: "移动"; progress: 0.5; detail: ""; state: "paused"; canUndo: false }
                    ListElement { title: "删除"; progress: 1; detail: ""; state: "done"; canUndo: true }
                }
                TaskPanel { objectName: "panel"; width: 500; model: jobs }
                PreviewOverlay { id: peek; title: "a.jpg"; hasPrevious: false; hasNext: true }
                property alias grid: grid
                Item {
                    y: 300; width: 600; height: 200
                    Keys.onSpacePressed: peek.toggle()
                    ThumbnailGrid {
                        id: grid
                        anchors.fill: parent; cellSize: 100; spaceSelects: false
                        model: [{ title: "a.jpg" }, { title: "b.jpg" }, { title: "c.jpg" }]
                    }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        panel_ = win_->findChild<QObject *>(QStringLiteral("panel"));
        jobs_ = win_->property("jobs").value<QObject *>();
        peek_ = win_->property("peek").value<QObject *>();
        grid_ = win_->property("grid").value<QQuickItem *>();
        QVERIFY(panel_ && jobs_ && peek_ && grid_);
        QTRY_VERIFY(row(2));
    }

    void progressUpdatesInPlace() {
        QQuickItem *before = row(0);
        QVERIFY(before);
        setRole(0, "progress", 0.8);
        setRole(0, "detail", QStringLiteral("80 MB/s"));
        QCOMPARE(row(0), before);  // same delegate, only its bindings moved
        QCOMPARE(before->property("prog").toReal(), 0.8);
    }

    void buttonsAskWithIndex() {
        QSignalSpy pause(panel_, SIGNAL(pauseRequested(int)));
        QSignalSpy resume(panel_, SIGNAL(resumeRequested(int)));
        QSignalSpy undo(panel_, SIGNAL(undoRequested(int)));
        QSignalSpy cancel(panel_, SIGNAL(cancelRequested(int)));
        QMetaObject::invokeMethod(button(row(0), "pauseButton"), "clicked");
        QMetaObject::invokeMethod(button(row(1), "pauseButton"), "clicked");
        QMetaObject::invokeMethod(button(row(2), "undoButton"), "clicked");
        QMetaObject::invokeMethod(button(row(1), "cancelButton"), "clicked");
        QCOMPARE(pause.size(), 1);
        QCOMPARE(pause.at(0).at(0).toInt(), 0);
        QCOMPARE(resume.size(), 1);
        QCOMPARE(resume.at(0).at(0).toInt(), 1);
        QCOMPARE(undo.size(), 1);
        QCOMPARE(undo.at(0).at(0).toInt(), 2);
        QCOMPARE(cancel.at(0).at(0).toInt(), 1);
        QVERIFY(button(row(2), "undoButton")->isVisible());
        QVERIFY(!button(row(0), "undoButton")->isVisible());
    }

    void previewKeys() {
        QSignalSpy prev(peek_, SIGNAL(previousRequested()));
        QSignalSpy next(peek_, SIGNAL(nextRequested()));
        QMetaObject::invokeMethod(peek_, "open");
        QTRY_VERIFY(peek_->property("opened").toBool());
        QTest::keyClick(window_, Qt::Key_Right);
        QTest::keyClick(window_, Qt::Key_Left);  // no previous: nothing asked
        QCOMPARE(next.size(), 1);
        QCOMPARE(prev.size(), 0);
        QTest::keyClick(window_, Qt::Key_Space);
        QTRY_VERIFY(!peek_->property("visible").toBool());
    }

    void previewFromGrid() {
        QSignalSpy next(peek_, SIGNAL(nextRequested()));
        grid_->forceActiveFocus();
        QMetaObject::invokeMethod(grid_, "select", Q_ARG(QVariant, 0), Q_ARG(QVariant, 0));
        QTRY_VERIFY(grid_->hasActiveFocus());
        QTest::keyClick(window_, Qt::Key_Space); // not a selection toggle: the host opens the preview
        QTRY_VERIFY(peek_->property("opened").toBool());
        QCOMPARE(grid_->property("selectionCount").toInt(), 1);
        QTest::keyClick(window_, Qt::Key_Right); // the preview's, not the grid's
        QCOMPARE(next.size(), 1);
        QCOMPARE(grid_->property("currentIndex").toInt(), 0);
        QTest::keyClick(window_, Qt::Key_Space);
        QTRY_VERIFY(!peek_->property("visible").toBool());
        QTRY_VERIFY(grid_->hasActiveFocus()); // the keyboard is back on the grid
        QTest::keyClick(window_, Qt::Key_Right);
        QCOMPARE(grid_->property("currentIndex").toInt(), 1);
        QTest::keyClick(window_, Qt::Key_Space, Qt::ControlModifier); // Ctrl+Space still toggles
        QCOMPARE(grid_->property("selectionCount").toInt(), 0);
        // a JS array model: the rename editor opens on the row's title, type-to-jump reads it too
        grid_->setProperty("renameIndex", 2);
        QQuickItem *ed = nullptr;
        for (QQuickItem *c : grid_->findChildren<QQuickItem *>())
            if (c->property("hadFocus").isValid()) ed = c;
        QVERIFY(ed && ed->isVisible());
        QCOMPARE(ed->property("text").toString(), QStringLiteral("c.jpg"));
        QTest::keyClick(window_, Qt::Key_Escape);
        QTRY_COMPARE(window_->activeFocusItem(), grid_); // the grid itself, not the hidden field inside it
        grid_->setProperty("typeAheadRole", QStringLiteral("title"));
        QTest::keyClick(window_, 'a');
        QCOMPARE(grid_->property("currentIndex").toInt(), 0);
    }
};

QTEST_MAIN(TestTaskPanel)
#include "tst_taskpanel.moc"
