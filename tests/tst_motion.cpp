// Interaction / transition primitives (交互过渡): SafeTriangle geometry and a real Menu whose submenu survives a
// diagonal trip across a sibling row (and closes on a straight one); AnimatedContainer end sizes, its spring in
// flight and reduced motion; MenuPopup and CommandPalette levels (height follows the level, Backspace goes back);
// ExpandTransition rest / folded geometry through its transforms; the stacked Toaster folding and opening; SnapGuides;
// and every new type plus the Dialog / CommandPalette / SearchField / MorphPill motions created, opened and closed
// without a single QML warning. HXUI_FRAMES_DIR saves motion frame sequences (manually driven clock) there.
#include <HxUi/HxUi.h>

#include <QAnimationDriver>
#include <QDir>
#include <QFile>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlExpression>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

class ManualDriver : public QAnimationDriver {
public:
    qint64 t = 0;
    qint64 elapsed() const override { return t; }
    void step(int ms) { t += ms; advance(); }
};

static QStringList g_warnings;
static QtMessageHandler g_prev = nullptr;
static void collect(QtMsgType type, const QMessageLogContext &ctx, const QString &msg) {
    if (type == QtWarningMsg || type == QtCriticalMsg)
        g_warnings << msg;
    if (g_prev)
        g_prev(type, ctx, msg);
}

class TestMotion : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QObject *theme() { return engine_.singletonInstance<QObject *>("HxUi", "Theme"); }
    void reduced(bool on) { theme()->setProperty("reducedMotion", on); }

    QObject *load(const QByteArray &body, int w = 640, int h = 480) {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport QtQuick.Controls.Basic as B\nimport HxUi\nWindow { id: win; width: " + QByteArray::number(w)
                      + "; height: " + QByteArray::number(h) + "; visible: true; color: Theme.background\n" + body + "\n}",
                  QUrl());
        QObject *o = c.create();
        if (!o)
            qWarning("%s", qPrintable(c.errorString()));
        else
            QTest::qWaitForWindowExposed(qobject_cast<QQuickWindow *>(o));
        return o;
    }
    QVariant eval(QObject *root, const QString &expr) {
        QQmlExpression e(qmlContext(root), root, expr);
        const QVariant v = e.evaluate();
        if (e.hasError())
            qWarning("eval %s: %s", qPrintable(expr), qPrintable(e.error().toString()));
        return v;
    }
    // offscreen renders only on demand: grab a few frames so layouts polish before a size is read
    void settle(QObject *root) {
        for (int k = 0; k < 4; ++k) {
            qobject_cast<QQuickWindow *>(root)->grabWindow();
            QTest::qWait(30);
        }
    }
    double num(QObject *root, const QString &expr) { return eval(root, expr).toDouble(); }

    // steps a manual clock in 10 ms ticks, saving a frame every `every` ms as dir/name-NN.png
    void film(QQuickWindow *win, const QString &name, int totalMs, int every, const std::function<void()> &kick) {
        ManualDriver drv;
        drv.install();
        kick();
        const QString dir = qEnvironmentVariable("HXUI_FRAMES_DIR");
        if (!dir.isEmpty())
            QDir().mkpath(dir);
        int n = 0;
        for (int now = 0; now <= totalMs; now += 10) {
            if (now % every == 0) { // a grab also runs the polish pass (layouts) the manual clock would otherwise skip
                const QImage img = win->grabWindow();
                if (!dir.isEmpty())
                    img.save(QStringLiteral("%1/%2-%3.png").arg(dir, name).arg(n++, 2, 10, QLatin1Char('0')));
            }
            drv.step(10);
            QCoreApplication::processEvents();
        }
        drv.uninstall();
    }

private slots:
    void initTestCase() { g_prev = qInstallMessageHandler(collect); }

    void safeTriangleGeometry() {
        QScopedPointer<QObject> w(load("SafeTriangle { id: s }"));
        QVERIFY(w);
        auto in = [&](QPointF p) {
            return eval(w.get(), QStringLiteral("s.inside(Qt.point(%1,%2), Qt.point(100,50), Qt.point(200,0), Qt.point(200,200))")
                                     .arg(p.x()).arg(p.y())).toBool();
        };
        QVERIFY(in({150, 50}));   // straight at the submenu
        QVERIFY(in({199, 190}));  // steep, near the lower corner
        QVERIFY(in({100, 50}));   // the apex itself
        QVERIFY(!in({150, 140})); // below the lower edge line (y 125 at x 150)
        QVERIFY(!in({90, 50}));   // behind the apex
        QVERIFY(!in({210, 50}));  // past the edge
        // the facing edge: left edge for a submenu to the right, right edge for one to the left
        QCOMPARE(num(w.get(), "s.submenuEdge(Qt.point(10,10), Qt.rect(100,0,80,200))[0].x"), 100.0);
        QCOMPARE(num(w.get(), "s.submenuEdge(Qt.point(300,10), Qt.rect(100,0,80,200))[0].x"), 180.0);
        QCOMPARE(num(w.get(), "s.submenuEdge(Qt.point(10,10), Qt.rect(100,0,80,200))[1].y"), 204.0); // slack 4
    }

    void safeTriangleTracking() {
        QScopedPointer<QObject> w(load("Rectangle { id: sub; x: 200; y: 0; width: 150; height: 200 }\n"
                                       "SafeTriangle { id: s; target: sub }"));
        QVERIFY(w);
        eval(w.get(), "s.track(Qt.point(100, 50))");
        eval(w.get(), "s.track(Qt.point(130, 70))"); // towards the lower half of the edge
        QVERIFY(eval(w.get(), "s.aiming").toBool());
        eval(w.get(), "s.track(Qt.point(160, 100))");
        QVERIFY(eval(w.get(), "s.aiming").toBool());
        eval(w.get(), "s.track(Qt.point(150, 160))"); // turned back left and down: lapses
        QVERIFY(!eval(w.get(), "s.aiming").toBool());
        eval(w.get(), "s.track(Qt.point(180, 150)); s.track(Qt.point(190, 152))");
        QVERIFY(eval(w.get(), "s.aiming").toBool());
        eval(w.get(), "s.track(Qt.point(210, 152))"); // on the submenu
        QVERIFY(!eval(w.get(), "s.aiming").toBool());
        eval(w.get(), "s.track(Qt.point(100, 50)); s.track(Qt.point(120, 60))");
        QVERIFY(eval(w.get(), "s.aiming").toBool());
        QTRY_VERIFY_WITH_TIMEOUT(!eval(w.get(), "s.aiming").toBool(), 1500); // rests: lapses after timeout
    }

    void menuKeepsSubmenuOnDiagonal() {
        reduced(true);
        QScopedPointer<QObject> w(load(
            "Menu { id: menu; x: 40; y: 40\n"
            "  MenuItem { text: 'A' }\n"
            "  Menu { id: sub; title: '更多'; MenuItem { text: '1' } MenuItem { text: '2' } MenuItem { text: '3' }\n"
            "         MenuItem { text: '4' } MenuItem { text: '5' } MenuItem { text: '6' } }\n"
            "  MenuItem { text: 'B' } MenuItem { text: 'C' } }", 700, 500));
        QVERIFY(w);
        auto *win = qobject_cast<QQuickWindow *>(w.get());
        eval(w.get(), "menu.open()");
        QTRY_VERIFY(eval(w.get(), "menu.opened").toBool());
        auto centre = [&](const QString &item) {
            return QPointF(num(w.get(), item + ".mapToItem(null, 0, 0).x + " + item + ".width * 0.75"),
                           num(w.get(), item + ".mapToItem(null, 0, 0).y + " + item + ".height / 2"));
        };
        const QPointF more = centre("menu.itemAt(1)");
        QTest::mouseMove(win, more.toPoint());
        QTest::qWait(30);
        QTest::mouseMove(win, (more + QPointF(1, 0)).toPoint());
        QTRY_VERIFY_WITH_TIMEOUT(eval(w.get(), "sub.opened").toBool(), 2000);
        QTest::qWait(50);
        const QPointF goal(num(w.get(), "sub.background.mapToItem(null, 0, 0).x + 4"),
                           num(w.get(), "sub.background.mapToItem(null, 0, 0).y + sub.background.height * 0.85"));
        const QPointF b = centre("menu.itemAt(2)");
        QVERIFY(goal.y() > b.y()); // the path crosses row B on the way
        bool crossedB = false;
        for (int i = 1; i <= 12; ++i) {
            const QPointF p = more + (goal - more) * (i / 12.0);
            QTest::mouseMove(win, p.toPoint());
            QTest::qWait(12);
            if (std::abs(p.y() - b.y()) < 8 && p.x() < num(w.get(), "menu.itemAt(2).mapToItem(null, 0, 0).x + menu.itemAt(2).width"))
                crossedB = true;
            if (p.x() < goal.x() - 2)
                QVERIFY2(eval(w.get(), "sub.opened").toBool(), qPrintable(QStringLiteral("submenu closed at step %1").arg(i)));
        }
        QVERIFY(crossedB);
        QVERIFY(eval(w.get(), "sub.opened").toBool());
        QCOMPARE(eval(w.get(), "menu.currentIndex").toInt(), 1);
        // a straight drop onto row B is not heading for the submenu: B takes the highlight and the submenu closes
        QTest::mouseMove(win, more.toPoint());
        QTest::qWait(500);
        QTest::mouseMove(win, (more + QPointF(0, 6)).toPoint());
        QTest::qWait(20);
        QTest::mouseMove(win, b.toPoint());
        QTest::qWait(20);
        QTest::mouseMove(win, (b + QPointF(-2, 1)).toPoint());
        QTRY_VERIFY_WITH_TIMEOUT(!eval(w.get(), "sub.opened").toBool(), 1500);
        QCOMPARE(eval(w.get(), "menu.currentIndex").toInt(), 2);
    }

    void animatedContainerSizes() {
        reduced(false);
        QScopedPointer<QObject> w(load(
            "property int n: 2\n"
            "AnimatedContainer { id: box; width: 200\n"
            "  Column { width: 200; Repeater { model: win.n; Rectangle { width: 120 + index * 10; height: 20 } } } }"));
        QVERIFY(w);
        QTRY_COMPARE(num(w.get(), "box.implicitHeight"), 40.0);
        QVERIFY(eval(w.get(), "box.settled").toBool());
        eval(w.get(), "win.n = 5");
        QTest::qWait(40);
        const double mid = num(w.get(), "box.implicitHeight");
        QVERIFY2(mid > 40 && mid < 100, qPrintable(QString::number(mid))); // in flight, not cut
        QVERIFY(eval(w.get(), "box.clip").toBool());
        QTRY_COMPARE(num(w.get(), "box.implicitHeight"), 100.0);
        QTRY_VERIFY(eval(w.get(), "box.settled").toBool());
        QVERIFY(!eval(w.get(), "box.clip").toBool());
        eval(w.get(), "win.n = 1");
        QTRY_COMPARE(num(w.get(), "box.implicitHeight"), 20.0);
        reduced(true); // lands at once: the next layout pass, no animation frames
        eval(w.get(), "win.n = 4");
        QTRY_COMPARE_WITH_TIMEOUT(num(w.get(), "box.implicitHeight"), 80.0, 100);
        QVERIFY(eval(w.get(), "box.settled").toBool());
    }

    void menuPopupLevels() {
        reduced(false);
        QScopedPointer<QObject> w(load(
            "MenuPopup { id: m; model: [ { id: 1, label: '打开' }, { id: 2, label: '更多', children: [\n"
            "  { id: 3, label: '一' }, { id: 4, label: '二' }, { id: 5, label: '三' }, { id: 6, label: '四' } ] } ] }"));
        QVERIFY(w);
        eval(w.get(), "m.openAt(20, 20)");
        QTest::qWait(500);
        const double h0 = num(w.get(), "m.height");
        QTest::qWait(100);
        QCOMPARE(num(w.get(), "m.height"), h0); // at rest
        eval(w.get(), "m.activate(1)");
        QCOMPARE(eval(w.get(), "m.stack.length").toInt(), 1);
        QTest::qWait(30);
        const double mid = num(w.get(), "m.height");
        QVERIFY2(mid > h0 && mid < h0 + 200, qPrintable(QStringLiteral("%1 -> %2").arg(h0).arg(mid)));
        QTest::qWait(500);
        const double h1 = num(w.get(), "m.height");
        QVERIFY(h1 > h0 + 60); // back row + 4 rows vs 2 rows
        QTest::qWait(200);
        QCOMPARE(num(w.get(), "m.height"), h1); // at rest
        eval(w.get(), "m.back()");
        QTRY_COMPARE(num(w.get(), "m.height"), h0);
    }

    void commandPaletteLevels() {
        reduced(true);
        QScopedPointer<QObject> w(load(
            "CommandPalette { id: p; model: [ { title: '打开' }, { title: '主题', children: [\n"
            "  { title: '暗色' }, { title: '亮色' }, { title: '跟随系统' } ] } ] }"));
        QVERIFY(w);
        eval(w.get(), "p.open()");
        QTRY_VERIFY(eval(w.get(), "p.opened").toBool());
        QCOMPARE(eval(w.get(), "p.results.length").toInt(), 2);
        settle(w.get());
        const double h0 = num(w.get(), "p.height");
        eval(w.get(), "p.trigger(1)");
        QVERIFY(eval(w.get(), "p.opened").toBool()); // drilled in, not closed
        QCOMPARE(eval(w.get(), "p.stack.length").toInt(), 1);
        QCOMPARE(eval(w.get(), "p.results.length").toInt(), 3);
        settle(w.get());
        QVERIFY(num(w.get(), "p.height") > h0);
        QTest::keyClick(qobject_cast<QQuickWindow *>(w.get()), Qt::Key_Backspace);
        QCOMPARE(eval(w.get(), "p.stack.length").toInt(), 0);
        settle(w.get());
        QCOMPARE(num(w.get(), "p.height"), h0);
        eval(w.get(), "p.trigger(1)");
        QTest::keyClick(qobject_cast<QQuickWindow *>(w.get()), Qt::Key_Escape); // Esc goes back first
        QCOMPARE(eval(w.get(), "p.stack.length").toInt(), 0);
        QVERIFY(eval(w.get(), "p.opened").toBool());
    }

    void expandTransitionGeometry() {
        QScopedPointer<QObject> w(load(
            "Rectangle { id: pill; x: 30; y: 40; width: 80; height: 24; radius: 12 }\n"
            "Rectangle { id: panel; x: 200; y: 100; width: 320; height: 200 }\n"
            "ExpandTransition { id: m; origin: pill; surface: panel }"));
        QVERIFY(w);
        eval(w.get(), "m.attach(); m.capture(); m.progress = 0");
        // folded: the surface, through its transforms, covers exactly the origin
        QCOMPARE(num(w.get(), "panel.mapToItem(null, 0, 0).x"), 30.0);
        QCOMPARE(num(w.get(), "panel.mapToItem(null, 0, 0).y"), 40.0);
        QVERIFY(qAbs(num(w.get(), "panel.mapToItem(null, panel.width, panel.height).x") - 110.0) < 0.01);
        QVERIFY(qAbs(num(w.get(), "panel.mapToItem(null, panel.width, panel.height).y") - 64.0) < 0.01);
        QCOMPARE(num(w.get(), "m.radius"), 12.0);
        QCOMPARE(num(w.get(), "m.originOpacity"), 1.0);
        QCOMPARE(num(w.get(), "m.contentOpacity"), 0.0);
        eval(w.get(), "m.progress = 1"); // at rest: its own geometry
        QCOMPARE(num(w.get(), "panel.mapToItem(null, 0, 0).x"), 200.0);
        QCOMPARE(num(w.get(), "panel.mapToItem(null, panel.width, panel.height).y"), 300.0);
        QCOMPARE(num(w.get(), "m.contentOpacity"), 1.0);
    }

    void toasterStack() {
        reduced(false);
        QScopedPointer<QObject> w(load("Toaster { id: t; stacked: true; maxCount: 4 }"));
        QVERIFY(w);
        for (const char *s : {"'一'", "'二'", "'三'"})
            eval(w.get(), QStringLiteral("t.show(%1, 'info', 60000)").arg(QString::fromUtf8(s)));
        QTest::qWait(600);
        QVERIFY(!eval(w.get(), "t.expanded").toBool());
        // collapsed: the oldest is tucked behind the newest, peeking out `peek` px per step
        auto tuck = [&](int i) {
            return num(w.get(), QStringLiteral("t.children[0].children.filter(c => c.tuck !== undefined)[%1].tuck").arg(i));
        };
        QCOMPARE(num(w.get(), "t.children[0].children.filter(c => c.tuck !== undefined).length"), 3.0);
        QVERIFY2(tuck(0) > 50, qPrintable(QString::number(tuck(0))));
        QCOMPARE(tuck(2), 0.0);
        eval(w.get(), "t.expand()");
        QVERIFY(eval(w.get(), "t.expanded").toBool());
        QCOMPARE(tuck(0), 0.0);
        eval(w.get(), "t.collapse()");
        QVERIFY(tuck(0) > 50);
    }

    void snapGuides() {
        QScopedPointer<QObject> w(load(
            "Rectangle { id: a; x: 100; y: 100; width: 100; height: 60 }\n"
            "Rectangle { id: b; x: 300; y: 300; width: 80; height: 40 }\n"
            "SnapGuides { id: g; anchors.fill: parent; items: [a, b]; threshold: 8 }"));
        QVERIFY(w);
        // b's left edge 5 px right of a's right edge snaps onto it; y is too far from anything to snap
        QCOMPARE(num(w.get(), "g.snapRect(b, 205, 250, 80, 40).x"), 200.0);
        QCOMPARE(num(w.get(), "g.snapRect(b, 205, 250, 80, 40).y"), 250.0);
        QCOMPARE(eval(w.get(), "g.activeX.length").toInt(), 1);
        QCOMPARE(eval(w.get(), "g.activeY.length").toInt(), 0);
        // centres align too: b's centre 3 px below a's centre (130)
        QCOMPARE(num(w.get(), "g.snapRect(b, 400, 113, 80, 40).y"), 110.0);
        QCOMPARE(num(w.get(), "g.snapEdge(247, [250], true)"), 250.0);
        QCOMPARE(num(w.get(), "g.snapEdge(230, [250], true)"), 230.0);
        eval(w.get(), "g.clear()");
        QCOMPARE(eval(w.get(), "g.activeX.length").toInt(), 0);
    }

    void noWarnings() {
        reduced(false);
        g_warnings.clear();
        for (const char *t : {"AnimatedContainer", "SafeTriangle", "SnapGuides", "SplitGrip", "ExpandTransition", "Genie",
                              "MorphPill", "Keycaps"}) {
            QScopedPointer<QObject> o(load(QByteArray(t) + " {}"));
            QVERIFY2(o, t);
        }
        QScopedPointer<QObject> w(load(
            "Button { id: origin; x: 20; y: 20; text: '打开' }\n"
            "Dialog { id: d1; title: 'expand'; motion: 'expand'; origin: origin }\n"
            "Dialog { id: d2; title: 'genie'; motion: 'genie'; origin: origin }\n"
            "CommandPalette { id: p; motion: 'expand'; origin: origin; model: [ { title: 'a', children: [ { title: 'b' } ] } ] }\n"
            "SearchField { id: s; x: 20; y: 80; expandedWidth: 320; filters: ['文件']; suggestions: ['主题', { text: '分栏', icon: 'columns-2' }] }\n"
            "MorphPill { id: pill; x: 20; y: 160; text: 'CPU'; value: '12%'; panel: Component { Rectangle { color: Theme.muted } } }\n"
            "SplitPane { x: 300; y: 200; width: 300; height: 150; snapRatios: [0.5]; Rectangle {} Rectangle {} }\n"
            "B.SplitView { x: 300; y: 360; width: 300; height: 100; handle: SplitGrip {}\n  Rectangle { implicitWidth: 100 } Rectangle {} }\n"
            "Toaster { id: t; stacked: true }", 800, 600));
        QVERIFY(w);
        for (const char *step : {"d1.open()", "d1.close()", "d2.open()", "d2.close()", "p.open()", "p.trigger(0)", "p.close()",
                                 "s.forceActiveFocus()", "pill.expanded = true", "pill.expanded = false", "t.show('x', 'info', 50)"}) {
            eval(w.get(), QLatin1String(step));
            QTest::qWait(450);
        }
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join(QLatin1Char('\n'))));
    }

    // motion frame sequences (assertions on what moves; frames saved with HXUI_FRAMES_DIR)
    void frames() {
        reduced(false);
        QScopedPointer<QObject> w(load(
            "MenuPopup { id: m; model: [ { id: 1, label: '打开', icon: 'external-link' }, { separator: true },\n"
            "  { id: 2, label: '更多', icon: 'ellipsis', children: [ { id: 3, label: '关于' }, { id: 4, label: '设置' },\n"
            "  { id: 5, label: '反馈' }, { id: 6, label: '日志' } ] } ] }\n"
            "SearchField { id: s; x: 330; y: 24; width: implicitWidth; expandedWidth: 280; filters: ['文件', '命令', '设置']\n"
            "              suggestions: ['主题预设', { text: '分栏', icon: 'columns-2' }, { text: '命令面板', icon: 'command' }] }\n"
            "MorphPill { id: pill; x: 24; y: 280; iconName: 'activity'; text: 'CPU'; value: '23%'; panelWidth: 300; panelHeight: 160\n"
            "            panel: Component { Rectangle { radius: Theme.radiusMd; color: Theme.muted } } }\n"
            "Toaster { id: t; stacked: true; placement: 'bottom-right'; maxCount: 4 }", 720, 520));
        QVERIFY(w);
        auto *win = qobject_cast<QQuickWindow *>(w.get());
        eval(w.get(), "m.openAt(24, 24)");
        QTest::qWait(400);
        const double h0 = num(w.get(), "m.height");
        film(win, "menu-level", 400, 40, [&] { eval(w.get(), "m.activate(2)"); });
        QVERIFY(num(w.get(), "m.height") > h0);
        film(win, "search-expand", 600, 50, [&] { eval(w.get(), "s.forceActiveFocus()"); });
        QVERIFY(eval(w.get(), "s.panelOpen").toBool());
        QCOMPARE(num(w.get(), "s.width"), 280.0);
        eval(w.get(), "m.close(); s.focus = false");
        QTest::qWait(300);
        film(win, "pill-open", 700, 50, [&] { eval(w.get(), "pill.expanded = true"); });
        QTest::qWait(50);
        film(win, "pill-close", 500, 50, [&] { eval(w.get(), "pill.expanded = false"); });
        eval(w.get(), "pill.expanded = false");
        QTest::qWait(500);
        for (const char *s : {"'已复制链接'", "'下载完成: report.pdf'", "'同步成功'"})
            eval(w.get(), QStringLiteral("t.show(%1, 'success', 60000)").arg(QString::fromUtf8(s)));
        QTest::qWait(600);
        film(win, "toasts-open", 500, 50, [&] { eval(w.get(), "t.expand()"); });
        film(win, "toasts-fold", 500, 50, [&] { eval(w.get(), "t.collapse()"); });
    }

    // the palette drilling into a sub-level, a Dialog growing out of its button, a divider snapping to 50 %
    void framesPopups() {
        reduced(false);
        QScopedPointer<QObject> w(load(
            "Button { id: origin; x: 24; y: 24; text: '命令'; iconName: 'command' }\n"
            "CommandPalette { id: p; motion: 'expand'; origin: origin; model: [ { group: '页面', title: '交互过渡', icon: 'sparkles' },\n"
            "  { group: '命令', title: '主题', icon: 'palette', children: [ { title: '暗色', icon: 'moon' }, { title: '亮色', icon: 'sun' },\n"
            "  { title: '跟随系统', icon: 'monitor' }, { title: 'Graphite' }, { title: 'Liquid Glass' } ] } ] }\n"
            "Dialog { id: d; motion: 'expand'; origin: origin; title: '从原点展开'; iconName: 'expand'; text: '从按钮长成对话框, 关闭时收回去.'\n"
            "  buttons: [ Button { text: '关闭'; variant: 'default' } ] }\n"
            "SplitPane { id: sp; x: 24; y: 380; width: 672; height: 110; snapRatios: [0.25, 0.5, 0.75]\n"
            "  Rectangle { color: Theme.muted; radius: Theme.radiusSm } Rectangle { color: Theme.muted; radius: Theme.radiusSm } }", 720, 520));
        QVERIFY(w);
        auto *win = qobject_cast<QQuickWindow *>(w.get());
        film(win, "palette-open", 600, 50, [&] { eval(w.get(), "p.open()"); });
        settle(w.get());
        const double h0 = num(w.get(), "p.height");
        film(win, "palette-level", 500, 50, [&] { eval(w.get(), "p.trigger(1)"); });
        settle(w.get());
        QVERIFY(num(w.get(), "p.height") > h0 + 30); // 2 rows under 2 group headers -> 5 rows
        eval(w.get(), "p.close()");
        QTest::qWait(300);
        film(win, "dialog-expand", 600, 50, [&] { eval(w.get(), "d.open()"); });
        film(win, "dialog-fold", 500, 50, [&] { eval(w.get(), "d.close()"); });
        QTest::qWait(300);
        // drag the divider from 50 % to 4 px short of 75 %: it snaps onto 75 % and the guide shows while held
        const QPoint from = QPointF(num(w.get(), "sp.mapToItem(null, sp.firstSize, 50).x"), num(w.get(), "sp.mapToItem(null, 0, 50).y")).toPoint();
        const int to = int(num(w.get(), "sp.mapToItem(null, sp.sizeFor(0.75), 0).x")) - 4;
        QTest::mousePress(win, Qt::LeftButton, {}, from);
        for (int x = from.x(); x <= to; x += 12)
            QTest::mouseMove(win, QPoint(x, from.y()), 10);
        QTest::mouseMove(win, QPoint(to, from.y()), 10);
        QTest::qWait(100);
        QCOMPARE(num(w.get(), "sp.firstSize"), num(w.get(), "sp.sizeFor(0.75)"));
        const QString dir = qEnvironmentVariable("HXUI_FRAMES_DIR");
        if (!dir.isEmpty())
            win->grabWindow().save(dir + QStringLiteral("/split-snap.png"));
        QTest::mouseRelease(win, Qt::LeftButton, {}, QPoint(to, from.y()));

    }

    // the genie warp cannot run offscreen (software scene graph): save the still dialog, the window without it and
    // the geometry, for tools/genie_emu.py to warp with the same math as shaders/genie.vert
    void genieSource() {
        const QString dir = qEnvironmentVariable("HXUI_FRAMES_DIR");
        reduced(true);
        QScopedPointer<QObject> w(load(
            "Button { id: dock; x: 40; y: 420; text: '神灯'; iconName: 'sparkles' }\n"
            "Dialog { id: d; motion: 'genie'; origin: dock; title: '神灯对话框'; iconName: 'sparkles'\n"
            "  text: '从按钮倒出来, 关闭时吸回按钮里.'; buttons: [ Button { text: '关闭'; variant: 'default' } ] }", 720, 480));
        QVERIFY(w);
        auto *win = qobject_cast<QQuickWindow *>(w.get());
        QVERIFY(!eval(w.get(), "d.genie.supported").toBool()); // software: falls back to scale
        const QImage bare = win->grabWindow();
        eval(w.get(), "d.open()");
        QTRY_VERIFY(eval(w.get(), "d.opened").toBool());
        QTest::qWait(100);
        const QImage shown = win->grabWindow();
        const QString geo = eval(w.get(), "JSON.stringify({ x: d.surfaceItem.x, y: d.surfaceItem.y, w: d.surfaceItem.width, "
                                          "h: d.surfaceItem.height, tx: dock.x + dock.width / 2, ty: dock.y + dock.height / 2, "
                                          "tw: dock.width, dpr: " + QString::number(win->effectiveDevicePixelRatio()) + " })").toString();
        QVERIFY(geo.contains(QLatin1String("\"w\"")));
        if (!dir.isEmpty()) {
            bare.save(dir + QStringLiteral("/genie-bare.png"));
            shown.save(dir + QStringLiteral("/genie-shown.png"));
            QFile f(dir + QStringLiteral("/genie-geometry.json"));
            f.open(QIODevice::WriteOnly);
            f.write(geo.toUtf8());
        }
        reduced(false);
    }

    void cleanupTestCase() { qInstallMessageHandler(g_prev); }
};

QTEST_MAIN(TestMotion)
#include "tst_motion.moc"
