// PageHost: a switch ends on the requested page (asynchronous incubation, motion on), it is animated (transitioning
// goes true, then settles with the old page hidden), recently shown pages are reused from the cache and the oldest is
// destroyed past cacheSize, a burst of clicks lands on the last one, reduced motion swaps without ever transitioning,
// asynchronous: false sets currentItem in the same call (screenshots), and a Page inside the host skips its own
// entry animation; a Staged block on a page builds after the switch has settled, at once when synchronous; a cached
// (hidden) page with flowing topology links / a flowing ChainFlow runs no Animation, nor does it under reduced motion.
// No QML warnings.
#include <HxUi/HxUi.h>

#include <QPointer>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlExpression>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSet>
#include <QTest>

static QStringList g_warnings;
static QtMessageHandler g_prev = nullptr;
static void collect(QtMsgType type, const QMessageLogContext &ctx, const QString &msg) {
    if (type == QtWarningMsg || type == QtCriticalMsg)
        g_warnings << msg;
    if (g_prev)
        g_prev(type, ctx, msg);
}

class TestPageHost : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QObject *theme() { return engine_.singletonInstance<QObject *>("HxUi", "Theme"); }
    void reduced(bool on) { theme()->setProperty("reducedMotion", on); }

    QObject *load(const QByteArray &hostProps) {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nWindow { id: win; width: 480; height: 360; visible: true\n"
                  "  property alias host: host\n"
                  "  PageHost { id: host; anchors.fill: parent; order: ['a', 'b', 'c', 'd']\n"
                  "    pages: ({ a: pa, b: pb, c: pc, d: pd })\n" + hostProps + "\n  }\n"
                  "  Component { id: pa; Rectangle { objectName: 'a'; color: 'red' } }\n"
                  "  Component { id: pb; Page { objectName: 'b'; title: 'B'; property alias late: late\n"
                  "    Repeater { model: 200; Text { text: 'row ' + index } }\n"
                  "    Staged { id: late; stage: 2; Text { text: 'late' } } } }\n"
                  "  Component { id: pc; Rectangle { objectName: 'c'; color: 'blue' } }\n"
                  "  Component { id: pd; Rectangle { objectName: 'd'; color: 'green' } }\n}",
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
    QObject *host(QObject *w) { return w->property("host").value<QObject *>(); }
    QString shown(QObject *w) {
        auto *it = host(w)->property("currentItem").value<QObject *>();
        return it ? it->objectName() : QString();
    }

    // every QQuickAbstractAnimation under `o` (QObject children and child items) whose running is true
    static bool isAnimation(const QObject *o) {
        for (const QMetaObject *m = o->metaObject(); m; m = m->superClass())
            if (qstrcmp(m->className(), "QQuickAbstractAnimation") == 0)
                return true;
        return false;
    }
    static void runningUnder(QObject *o, QSet<QObject *> &seen, QStringList &out) {
        if (!o || seen.contains(o))
            return;
        seen.insert(o);
        if (isAnimation(o) && o->property("running").toBool())
            out << QString::fromLatin1(o->metaObject()->className()) + QLatin1String(" in ")
                       + (o->parent() ? QString::fromLatin1(o->parent()->metaObject()->className()) : QString());
        for (QObject *c : o->children())
            runningUnder(c, seen, out);
        if (auto *it = qobject_cast<QQuickItem *>(o))
            for (QQuickItem *c : it->childItems())
                runningUnder(c, seen, out);
    }
    static QStringList running(QObject *o) {
        QSet<QObject *> seen;
        QStringList out;
        runningUnder(o, seen, out);
        return out;
    }
    QObject *loadFlowing() {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nWindow { width: 640; height: 400; visible: true\n"
                  "  property alias host: host\n"
                  "  PageHost { id: host; anchors.fill: parent; order: ['flow', 'b']; current: 'flow'\n"
                  "    pages: ({ flow: pf, b: pb }) }\n"
                  "  Component { id: pf; Item { objectName: 'flow'\n"
                  "    TopologyGraph { width: 600; height: 200; columns: ['a', 'b']; animated: true\n"
                  "      nodes: [{ id: 'in', column: 0, label: 'IN' }, { id: 'out', column: 1, label: 'OUT' }]\n"
                  "      links: [{ source: 'in', target: 'out', value: 1000 }] }\n"
                  "    TopologyLink { y: 210; width: 300; height: 60; x0: 0; y0: 10; x1: 300; y1: 50; band: 12; flowing: true }\n"
                  "    ChainFlow { y: 280; width: 600; flowing: true\n"
                  "      model: [{ name: 'a', label: 'x', tone: 'success' }, { name: 'b', label: 'y', tone: 'info' }] } } }\n"
                  "  Component { id: pb; Rectangle { objectName: 'b'; color: 'red' } }\n}",
                  QUrl());
        QObject *o = c.create();
        if (!o)
            qWarning("%s", qPrintable(c.errorString()));
        else
            QTest::qWaitForWindowExposed(qobject_cast<QQuickWindow *>(o));
        return o;
    }

private slots:
    void initTestCase() { g_prev = qInstallMessageHandler(collect); }
    void init() { g_warnings.clear(); }

    void switchEndsOnPage() {
        reduced(false);
        QScopedPointer<QObject> w(load("current: 'a'"));
        QTRY_VERIFY(host(w.data())->property("settled").toBool());
        QCOMPARE(shown(w.data()), QStringLiteral("a"));
        bool sawMotion = false;
        auto *h = host(w.data());
        h->setProperty("current", QStringLiteral("b"));
        QVERIFY(h->property("currentKey").toString() == QLatin1String("a") || h->property("transitioning").toBool());
        QTRY_VERIFY_WITH_TIMEOUT((sawMotion = sawMotion || h->property("transitioning").toBool(),
                                  h->property("settled").toBool() && sawMotion), 3000);
        QCOMPARE(shown(w.data()), QStringLiteral("b"));
        // the Page inside the host skipped its own entry animation
        QCOMPARE(eval(w.data(), "host.currentItem.entered").toDouble(), 1.0);
        // the old page is hidden, the new one fully shown at rest
        QCOMPARE(eval(w.data(), "host.currentItem.parent.opacity").toDouble(), 1.0);
        QCOMPARE(eval(w.data(), "host.currentItem.parent.y").toDouble(), 0.0);
        QCOMPARE(h->property("cachedCount").toInt(), 2);
        // the Staged block was held back while the page loaded and moved, then built
        QTRY_VERIFY(eval(w.data(), "host.currentItem.late.ready").toBool());
        QCOMPARE(eval(w.data(), "host.currentItem.late.item.text").toString(), QStringLiteral("late"));
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join('\n')));
    }

    void cacheReusesAndEvicts() {
        reduced(false);
        QScopedPointer<QObject> w(load("current: 'a'; cacheSize: 2"));
        auto *h = host(w.data());
        QTRY_VERIFY(h->property("settled").toBool());
        QPointer<QObject> a = h->property("currentItem").value<QObject *>();
        for (const char *k : {"b", "a"}) {
            h->setProperty("current", QString::fromLatin1(k));
            QTRY_VERIFY_WITH_TIMEOUT(h->property("settled").toBool(), 3000);
        }
        QCOMPARE(h->property("currentItem").value<QObject *>(), a.data()); // came back from the cache, not rebuilt
        for (const char *k : {"c", "d"}) {
            h->setProperty("current", QString::fromLatin1(k));
            QTRY_VERIFY_WITH_TIMEOUT(h->property("settled").toBool(), 3000);
        }
        QTRY_COMPARE(h->property("cachedCount").toInt(), 3); // d shown + 2 kept (a, c); b, the oldest, destroyed
        QVERIFY(!a.isNull());
        QCOMPARE(eval(w.data(), "host.children.filter(s => s.pageHostSlot && s.visible).length").toInt(), 1);
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join('\n')));
    }

    void burstLandsOnLast() {
        reduced(false);
        QScopedPointer<QObject> w(load("current: 'a'"));
        auto *h = host(w.data());
        QTRY_VERIFY(h->property("settled").toBool());
        for (const char *k : {"b", "c", "d", "b", "c"})
            h->setProperty("current", QString::fromLatin1(k));
        QTRY_VERIFY_WITH_TIMEOUT(h->property("settled").toBool(), 3000);
        QCOMPARE(shown(w.data()), QStringLiteral("c"));
        QTest::qWait(400);
        QCOMPARE(eval(w.data(), "host.children.filter(s => s.pageHostSlot && s.visible).length").toInt(), 1);
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join('\n')));
    }

    void reducedMotionIsInstant() {
        reduced(true);
        QScopedPointer<QObject> w(load("current: 'a'"));
        auto *h = host(w.data());
        QTRY_VERIFY(h->property("settled").toBool());
        bool moved = false;
        for (const char *k : {"b", "c"}) {
            h->setProperty("current", QString::fromLatin1(k));
            QTRY_VERIFY_WITH_TIMEOUT((moved = moved || h->property("transitioning").toBool(), h->property("settled").toBool()), 3000);
        }
        QVERIFY(!moved);
        QCOMPARE(shown(w.data()), QStringLiteral("c"));
        reduced(false);
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join('\n')));
    }

    void synchronousForShots() {
        reduced(true);
        QScopedPointer<QObject> w(load("current: 'a'; asynchronous: false; cacheSize: 0"));
        auto *h = host(w.data());
        QCOMPARE(shown(w.data()), QStringLiteral("a"));
        h->setProperty("current", QStringLiteral("b"));
        QCOMPARE(shown(w.data()), QStringLiteral("b")); // same call: the shooter reads currentItem right away
        QVERIFY(eval(w.data(), "host.currentItem.late.ready").toBool()); // Staged builds at once, synchronously
        QCOMPARE(h->property("cachedCount").toInt(), 1);
        reduced(false);
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join('\n')));
    }

    void hiddenPageStopsAnimating() {
        reduced(false);
        QScopedPointer<QObject> w(loadFlowing());
        QVERIFY(w);
        auto *h = host(w.data());
        QTRY_VERIFY(h->property("settled").toBool());
        QPointer<QObject> flow = h->property("currentItem").value<QObject *>();
        QVERIFY(flow);
        // shown, motion on: the dots run (this also proves the walk finds them)
        QTRY_VERIFY(!running(flow).isEmpty());
        h->setProperty("current", QStringLiteral("b"));
        QTRY_VERIFY_WITH_TIMEOUT(h->property("settled").toBool(), 3000);
        QCOMPARE(shown(w.data()), QStringLiteral("b"));
        QVERIFY(!flow.isNull()); // kept in the cache, hidden
        QTRY_VERIFY2(running(flow).isEmpty(), qPrintable(running(flow).join(QLatin1String(", "))));
        // back on it with reduced motion: shown, but nothing loops
        reduced(true);
        h->setProperty("current", QStringLiteral("flow"));
        QTRY_VERIFY_WITH_TIMEOUT(h->property("settled").toBool(), 3000);
        QCOMPARE(h->property("currentItem").value<QObject *>(), flow.data());
        QTest::qWait(100);
        QVERIFY2(running(flow).isEmpty(), qPrintable(running(flow).join(QLatin1String(", "))));
        reduced(false);
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join('\n')));
    }

    void cleanupTestCase() { qInstallMessageHandler(g_prev); }
};

QTEST_MAIN(TestPageHost)
#include "tst_pagehost.moc"
