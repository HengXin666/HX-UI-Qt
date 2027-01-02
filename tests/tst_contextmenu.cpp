// ContextMenuArea and cursors: a right press on a row selects it and opens the Menu at the pointer, the Menu key
// opens it from the keyboard on its first item, a TextField brings its own 剪切 / 复制 / 粘贴 / 全选 menu; the
// pointer shows an I-beam over text, the split cursor over a SplitPane divider, the arrow over a Button unless
// Theme.pointerCursors is on (then the pointing hand).
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

class TestContextMenu : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    // Repeater delegates and popups have no QObject parent chain to the window, so walk the item tree too
    static QQuickItem *walk(QQuickItem *it, const QString &name) {
        if (it->objectName() == name)
            return it;
        for (QQuickItem *c : it->childItems())
            if (QQuickItem *f = walk(c, name))
                return f;
        return nullptr;
    }
    QObject *find(const char *name) const {
        const QString n = QString::fromLatin1(name);
        if (QObject *o = win_->findChild<QObject *>(n))
            return o;
        return walk(window_->contentItem(), n);
    }
    static QObject *visibleMenu(QObject *root) { // the text field's built-in Menu (a QQuickMenu, not an item)
        for (QObject *o : root->findChildren<QObject *>())
            if (o->inherits("QQuickMenu") && o->property("opened").toBool())
                return o;
        return nullptr;
    }
    Qt::CursorShape hoverShape(QPoint at) {
        QTest::mouseMove(window_, at);
        QTest::qWait(20);
        return window_->cursor().shape();
    }

private slots:
    void initTestCase() {
        engine_.singletonInstance<QObject *>("HxUi", "Theme")->setProperty("reducedMotion", true);
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 600; height: 400; visible: true
                property int current: -1
                Column {
                    width: 300
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            objectName: "row" + index
                            width: 300; height: 30
                            activeFocusOnTab: true
                            ContextMenuArea { anchors.fill: parent; menu: rowMenu; onOpening: current = parent.index }
                        }
                    }
                }
                Menu { id: rowMenu; objectName: "menu"
                       MenuItem { text: "复制"; shortcut: "Ctrl+C" } MenuItem { text: "删除" } }
                TextField { objectName: "field"; x: 320; y: 10; width: 200; text: "hello world" }
                Button { objectName: "button"; x: 320; y: 60; text: "OK" }
                SplitPane { x: 320; y: 120; width: 260; height: 120
                            Rectangle { color: "red" } Rectangle { color: "blue" } }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
    }

    void rightClickSelectsAndOpensAtPointer() {
        QObject *menu = find("menu");
        QTest::mouseClick(window_, Qt::RightButton, {}, QPoint(100, 75)); // row 2
        QCOMPARE(win_->property("current").toInt(), 2);
        QTRY_VERIFY(menu->property("opened").toBool());
        auto *item = qvariant_cast<QQuickItem *>(menu->property("contentItem"))->parentItem(); // the popup item
        const QPointF at = item->mapToScene(QPointF(0, 0));
        QVERIFY2(qAbs(at.x() - 100) < 12 && qAbs(at.y() - 75) < 12,
                 qPrintable(QStringLiteral("menu at %1,%2").arg(at.x()).arg(at.y())));
        QMetaObject::invokeMethod(menu, "close");
        QTRY_VERIFY(!menu->property("visible").toBool());
    }

    void menuKeyOpensOnFirstItem() {
        QObject *menu = find("menu");
        qobject_cast<QQuickItem *>(find("row1"))->forceActiveFocus();
        QTest::keyClick(window_, Qt::Key_Menu);
        QTRY_VERIFY(menu->property("opened").toBool());
        QCOMPARE(win_->property("current").toInt(), 1);
        QCOMPARE(menu->property("currentIndex").toInt(), 0);
        QTest::keyClick(window_, Qt::Key_Escape);
        QTRY_VERIFY(!menu->property("visible").toBool());
    }

    void textFieldHasEditMenu() {
        QTest::mouseClick(window_, Qt::RightButton, {}, QPoint(360, 25));
        QObject *m = nullptr;
        QTRY_VERIFY((m = visibleMenu(find("field"))));
        QCOMPARE(m->property("count").toInt(), 6); // 剪切 复制 粘贴 删除 | 全选
        int open = 0; // only ours: Qt 6.9+'s own TextField menu (撤销 重做 ... 9 entries) must stay shut
        for (QObject *o : find("field")->findChildren<QObject *>())
            open += o->inherits("QQuickMenu") && o->property("opened").toBool();
        QCOMPARE(open, 1);
        QMetaObject::invokeMethod(m, "close");
        QTRY_VERIFY(!m->property("visible").toBool());
    }

    void cursors() {
        QObject *theme = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        QCOMPARE(hoverShape(QPoint(420, 25)), Qt::IBeamCursor);
        QCOMPARE(hoverShape(QPoint(340, 72)), Qt::ArrowCursor);
        theme->setProperty("pointerCursors", true);
        QCOMPARE(hoverShape(QPoint(100, 100)), Qt::ArrowCursor); // context menu target keeps the arrow
        QCOMPARE(hoverShape(QPoint(340, 72)), Qt::PointingHandCursor);
        theme->setProperty("pointerCursors", false);
        QCOMPARE(hoverShape(QPoint(341, 73)), Qt::ArrowCursor);
        // the divider sits at the pane's default ratio; sweep for it
        bool split = false;
        for (int x = 330; x < 580 && !split; x += 2)
            split = hoverShape(QPoint(x, 180)) == Qt::SplitHCursor;
        QVERIFY(split);
    }
};

QTEST_MAIN(TestContextMenu)
#include "tst_contextmenu.moc"
