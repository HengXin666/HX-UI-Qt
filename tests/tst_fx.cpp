// The effect primitives (GlassLens, PrismEdge, MergeGroup, Distortion, Reactive, WaterSurface, SpringBehavior) and
// the controls they are wired into. Spring math (underdamped overshoot, settle envelope, critical path unchanged),
// SpringValue presets from Theme's spring tokens and reduced motion; the effect switches (flat under HX / Frosted /
// Vetta, on under Liquid Glass) and what each control shows under them; HxWaterField (impulses spread, calm water
// stops its clock, frozen under reduced motion); Distortion's hold-to-strength and that it takes no layer without
// a GPU; ButtonGroup (pressed widens, neighbours give room, total width kept); HoldButton (confirms when full,
// drains when let go early); Reactive through Button.level; Sidebar's selection lens; Menu's spring entry; and no
// QML warning from any of it in dark / light under every preset. With HXUI_FX_FRAMES=<dir> it writes frame
// sequences of the non-shader motion (button group, slider bend, hold liquid, liquid knob stand-in, water).
#include <HxUi/HxUi.h>
#include <spring.h>

#include <QDir>
#include <QElapsedTimer>
#include <QVector4D>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>
#include <cmath>
#include <functional>

static QStringList g_warnings;
static QtMessageHandler g_prev = nullptr;
static void catchWarnings(QtMsgType t, const QMessageLogContext &ctx, const QString &msg) {
    if (t == QtWarningMsg || t == QtCriticalMsg)
        g_warnings << msg;
    if (g_prev)
        g_prev(t, ctx, msg);
}

class TestFx : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QString frames_ = qEnvironmentVariable("HXUI_FX_FRAMES");

    QQuickItem *item(const QString &name) { return win_->findChild<QQuickItem *>(name); }
    QQuickItem *inside(const char *parent, const char *name) {
        QQuickItem *p = item(QString::fromLatin1(parent));
        return p ? p->findChild<QQuickItem *>(QString::fromLatin1(name)) : nullptr;
    }
    QObject *theme() { return win_->property("theme").value<QObject *>(); }
    QVariant call(const char *fn, const QVariant &a = {}, const QVariant &b = {}) {
        QVariant r;
        QMetaObject::invokeMethod(win_.data(), fn, Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, a), Q_ARG(QVariant, b));
        return r;
    }
    void preset(const char *name) { call("preset", QString::fromLatin1(name)); QTest::qWait(30); }
    void setReduced(bool on) { call("setReduced", on); }
    void shoot(const QString &name) {
        if (!frames_.isEmpty())
            window_->grabWindow().save(QDir(frames_).filePath(name));
    }
    void sequence(const QString &stem, int count, int stepMs) {
        for (int i = 0; i < count; ++i) {
            shoot(QStringLiteral("%1-%2.png").arg(stem).arg(i, 2, 10, QLatin1Char('0')));
            QTest::qWait(stepMs);
        }
    }

private slots:
    void initTestCase() {
        g_prev = qInstallMessageHandler(catchWarnings);
        if (!frames_.isEmpty())
            QDir().mkpath(frames_);
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import QtQuick.Layouts
            import HxUi
            Window {
                width: 760; height: 560; visible: true; color: Theme.background
                property var theme: Theme
                function setReduced(on, unused) { Theme.reducedMotion = on; return 0; }
                function preset(name, unused) { Theme.engine.applyPreset(name); return 0; }
                Sidebar {
                    objectName: "sidebar"; width: 200; height: parent.height
                    SidebarItem { objectName: "navA"; text: "A"; iconName: "globe"; selected: true }
                    SidebarItem { objectName: "navB"; text: "B"; iconName: "folder" }
                }
                ColumnLayout {
                    x: 220; y: 20; width: 520; spacing: 14
                    SegmentedControl { objectName: "seg"; model: ["One", "Two", "Three"]; currentIndex: 0 }
                    TabBar { objectName: "tabs"; lens: true; model: ["A", "B", "C"] }
                    RowLayout {
                        spacing: 16
                        ToggleSwitch { objectName: "sw"; checked: false }
                        Slider { objectName: "slider"; implicitWidth: 220; value: 50 }
                    }
                    ButtonGroup { objectName: "group"; size: "lg"; model: ["skip-back", "play", "skip-forward"]; currentIndex: 1 }
                    RowLayout {
                        spacing: 16
                        HoldButton { objectName: "hold"; text: "Hold"; iconName: "lock"; holdTime: 400 }
                        Button { objectName: "rec"; text: "Rec"; level: -1 }
                        Button { objectName: "btn"; text: "Press" }
                    }
                    Card {
                        objectName: "card"; Layout.preferredWidth: 300; implicitHeight: 110; water: true; title: "Water"
                    }
                    Item {
                        Layout.preferredWidth: 300; Layout.preferredHeight: 40
                        MergeGroup { objectName: "merge"; anchors.fill: parent
                            shapes: [ { x: 0, y: 5, w: 80, h: 30 }, { x: 70, y: 5, w: 80, h: 30 } ] }
                        GlassLens { objectName: "lens"; x: 160; width: 60; height: 30 }
                        PrismEdge { objectName: "prism"; x: 230; width: 60; height: 30 }
                    }
                }
                Button { objectName: "menuBtn"; x: 600; y: 20; text: "Menu"; onClicked: menu.popup(this, 0, height) }
                Menu { id: menu; objectName: "menu"; MenuItem { text: "One" } MenuItem { text: "Two" } }
                Rectangle { objectName: "warpTarget"; x: 600; y: 80; width: 100; height: 60; color: Theme.muted
                    Distortion { objectName: "warp" } }
                SpringValue { id: springProbe; objectName: "probe"; preset: Theme.springBouncy }
                Rectangle { objectName: "springDot"; x: 600; y: 160; width: 20; height: 20; radius: 10; color: Theme.brand
                    SpringBehavior on x { preset: Theme.springSnappy } }
            }
        )", QUrl(QStringLiteral("qrc:/tst_fx.qml")));
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.data());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        theme()->setProperty("mode", QStringLiteral("dark"));
        setReduced(false);
        preset("HX");
        QTest::qWait(50);
    }

    // spring::advance with zeta < 1 overshoots and rings inside a 1 % envelope by settle; zeta 1 is the old path
    void springMath() {
        using namespace hxui::spring;
        const double zeta = 0.45, omega = omegaFor(560, zeta);
        double minOffset = 0;
        for (int ms = 0; ms <= 560; ms += 4)
            minOffset = std::min(minOffset, advance({100, 0}, omega, zeta, ms / 1000.0).offset);
        QVERIFY2(minOffset < -10, "an underdamped spring overshoots the target");
        QVERIFY(std::abs(advance({100, 0}, omega, zeta, 0.56).offset) <= 1.0 + 1e-6);
        const double oc = omegaFor(400);
        QCOMPARE(advance({-300, 0}, oc, 1.0, 0.1).offset, advance({-300, 0}, oc, 0.1).offset);
        // velocity is the derivative of the offset
        const State a = advance({50, 20}, omega, zeta, 0.1), b = advance({50, 20}, omega, zeta, 0.1001);
        QVERIFY(std::abs((b.offset - a.offset) / 0.0001 - a.velocity) < 0.5);
    }

    void themeTokens() {
        for (const char *k : {"springSnappy", "springSmooth", "springBouncy", "springGentle"}) {
            const QVariantMap m = theme()->property(k).toMap();
            QVERIFY2(m.value("settle").toInt() > 0 && m.value("ratio").toReal() > 0 && m.value("spring").toReal() > 0, k);
        }
        setReduced(true);
        QCOMPARE(theme()->property("springBouncy").toMap().value("settle").toInt(), 0);
        setReduced(false);
        for (const char *p : {"HX", "Frosted", "Vetta", "Graphite"}) {
            preset(p);
            QVERIFY2(!theme()->property("liquidFx").toBool(), p);
            QCOMPARE(theme()->property("rippleStyle").toString(), QStringLiteral("ink"));
        }
        preset("Liquid Glass");
        QVERIFY(theme()->property("liquidFx").toBool());
        QCOMPARE(theme()->property("rippleStyle").toString(), QStringLiteral("distort"));
        for (const char *k : {"lensFx", "prismFx", "mergeFx"})
            QVERIFY(theme()->property(k).toBool());
        preset("HX");
    }

    void springValuePreset() {
        QObject *p = win_->findChild<QObject *>(QStringLiteral("probe"));
        QVERIFY(p);
        QCOMPARE(p->property("dampingRatio").toReal(), 0.45);
        p->setProperty("target", 100.0);
        qreal peak = 0;
        QElapsedTimer t;
        t.start();
        while (p->property("running").toBool() && t.elapsed() < 3000) {
            peak = std::max(peak, p->property("value").toReal());
            QTest::qWait(5);
        }
        QVERIFY2(peak > 102, qPrintable(QStringLiteral("bouncy overshoots: peak %1").arg(peak)));
        QCOMPARE(p->property("value").toReal(), 100.0);
        QVERIFY(!p->property("running").toBool()); // at rest: no ticking while idle
        setReduced(true);
        p->setProperty("target", 0.0);
        QCOMPARE(p->property("value").toReal(), 0.0); // reduced motion: lands at once
        QVERIFY(!p->property("running").toBool());
        setReduced(false);
        QQuickItem *dot = item("springDot");
        dot->setX(700);
        QTRY_COMPARE_WITH_TIMEOUT(dot->x(), 700.0, 3000);
    }

    // the controls stay flat (Codex) under HX / Frosted and show their effect primitives under Liquid Glass
    void switchesPerPreset() {
        struct { const char *parent, *child; } parts[] = {
            {"seg", "segmentedMerge"}, {"seg", "segmentedLens"}, {"seg", "segmentedPrism"}, {"tabs", "tabLens"},
            {"sw", "liquidKnob"}, {"slider", "sliderLens"}, {"slider", "elasticTrack"}, {"group", "groupMerge"}};
        for (const char *p : {"HX", "Frosted", "Liquid Glass"}) {
            preset(p);
            const bool liquid = QByteArray(p) == "Liquid Glass";
            for (const auto &part : parts) {
                QQuickItem *it = inside(part.parent, part.child);
                QVERIFY2(it, part.child);
                QVERIFY2(it->isVisible() == liquid, qPrintable(QStringLiteral("%1 under %2").arg(part.child, p)));
            }
            // at rest the selected row draws its own fill (exact rect, crisp labels); no lens over it
            QVERIFY(!item("navA")->property("lensed").toBool());
            QVERIFY(!inside("sidebar", "sidebarLens")->isVisible());
        }
        // Liquid Glass: a new selection flies from the old row to the new one as the lens, then the row takes over
        QQuickItem *lens = inside("sidebar", "sidebarLens");
        QQuickItem *a = item("navA"), *b = item("navB");
        const qreal aY = a->mapToItem(lens->parentItem(), QPointF(0, 0)).y();
        const QPointF bAt = b->mapToItem(lens->parentItem(), QPointF(0, 0));
        a->setProperty("selected", false);
        b->setProperty("selected", true);
        QVERIFY(b->property("lensed").toBool()); // in flight: the new row's own fill waits for the lens
        QVERIFY(!a->property("lensed").toBool());
        QVERIFY(lens->isVisible());
        QCOMPARE(lens->y(), aY); // it leaves from the old row
        QTRY_VERIFY_WITH_TIMEOUT(!b->property("lensed").toBool(), 3000); // landed: the row's fill again
        QCOMPARE(lens->x(), bAt.x()); // on exactly the new row's rect
        QCOMPARE(lens->y(), bAt.y());
        QCOMPARE(lens->width(), b->width());
        QCOMPARE(lens->height(), b->height());
        QTRY_VERIFY_WITH_TIMEOUT(!lens->isVisible(), 2000); // and gone at rest
        // the segmented lens magnifies / splits colour only while it slides; at rest its label is one crisp copy
        QObject *segLens = inside("seg", "segmentedLens");
        QVERIFY(!segLens->property("moving").toBool());
        item("seg")->setProperty("currentIndex", 2);
        QVERIFY(segLens->property("moving").toBool());
        QTRY_VERIFY_WITH_TIMEOUT(!segLens->property("moving").toBool(), 3000);
        item("seg")->setProperty("currentIndex", 0);
        // without Theme.lensFx the rows switch their fills, no lens at all
        preset("HX");
        b->setProperty("selected", false);
        a->setProperty("selected", true);
        QVERIFY(!a->property("lensed").toBool());
        QVERIFY(!lens->isVisible());
        preset("HX");
    }

    void noWarningsAnywhere() {
        g_warnings.clear();
        for (const char *mode : {"dark", "light"})
            for (const char *p : {"HX", "Frosted", "Vetta", "Liquid Glass"}) {
                theme()->setProperty("mode", QString::fromLatin1(mode));
                preset(p);
                QTest::mouseClick(window_, Qt::LeftButton, {}, item("btn")->mapToScene(QPointF(10, 10)).toPoint());
                QTest::qWait(40);
            }
        // every primitive created bare, too
        for (const char *t : {"GlassLens", "PrismEdge", "MergeGroup", "Distortion", "Reactive", "WaterSurface",
                              "ButtonGroup", "HoldButton"}) {
            QQmlComponent c(&engine_);
            c.setData(QByteArray("import QtQuick\nimport HxUi\n") + t + " {}", QUrl(QStringLiteral("qrc:/bare.qml")));
            QScopedPointer<QObject> o(c.create());
            QVERIFY2(o, qPrintable(c.errorString()));
        }
        theme()->setProperty("mode", QStringLiteral("dark"));
        preset("HX");
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join(QLatin1Char('\n'))));
    }

    void mergeGroupApi() {
        QQuickItem *m = item("merge");
        QCOMPARE(m->property("count").toInt(), 2);
        QVariant r;
        QMetaObject::invokeMethod(m, "rect", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 1));
        QCOMPARE(r.value<QVector4D>(), QVector4D(110, 20, 40, 15)); // centre and half size
        QMetaObject::invokeMethod(m, "rad", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 0));
        QCOMPARE(r.toReal(), 15.0); // a capsule by default
        QVariantList six;
        for (int i = 0; i < 8; ++i)
            six << QVariantMap{{"x", i * 10}, {"y", 0}, {"w", 8}, {"h", 8}};
        m->setProperty("shapes", six);
        QCOMPARE(m->property("count").toInt(), 6); // at most six
    }

    // hold time sets the release wave's strength; no GPU (offscreen software) or reduced motion: no layer taken
    void distortionApi() {
        QQuickItem *w = item("warp");
        QVariant s;
        QMetaObject::invokeMethod(w, "strengthFor", Q_RETURN_ARG(QVariant, s), Q_ARG(QVariant, 0));
        QCOMPARE(s.toReal(), 0.25);
        QMetaObject::invokeMethod(w, "strengthFor", Q_RETURN_ARG(QVariant, s), Q_ARG(QVariant, 100000));
        QCOMPARE(s.toReal(), 1.0);
        QVERIFY(!w->property("gpu").toBool());
        QMetaObject::invokeMethod(w, "impulse", Q_ARG(QVariant, 10), Q_ARG(QVariant, 10), Q_ARG(QVariant, 1));
        QCOMPARE(w->property("waves").toInt(), 0);
        QVERIFY(!item("warpTarget")->property("layer").value<QObject *>()->property("enabled").toBool());
        // Ripple follows Theme.rippleStyle
        QQuickItem *rip = nullptr;
        for (QQuickItem *c : item("btn")->findChildren<QQuickItem *>())
            if (c->objectName() == QLatin1String("ripple"))
                rip = c;
        QVERIFY(rip);
        QCOMPARE(rip->property("mode").toString(), QStringLiteral("ink"));
        preset("Liquid Glass");
        QCOMPARE(rip->property("mode").toString(), QStringLiteral("distort"));
        QTest::mouseClick(window_, Qt::LeftButton, {}, item("btn")->mapToScene(QPointF(10, 10)).toPoint());
        QVERIFY(!rip->property("distorting").toBool()); // software renderer: the ink only
        preset("HX");
    }

    void waterField() {
        QQuickItem *card = item("card");
        QQuickItem *ws = card->property("waterSurface").value<QQuickItem *>();
        QVERIFY(ws);
        QObject *f = ws->property("field").value<QObject *>();
        QVERIFY(f->property("columns").toInt() > 10);
        QVERIFY(!f->property("running").toBool());
        QMetaObject::invokeMethod(card, "drop", Q_ARG(QVariant, 150), Q_ARG(QVariant, 55), Q_ARG(QVariant, 1));
        QVERIFY(f->property("running").toBool());
        qreal h = 1;
        QMetaObject::invokeMethod(f, "heightAt", Q_RETURN_ARG(qreal, h), Q_ARG(qreal, 190), Q_ARG(qreal, 55));
        QCOMPARE(h, 0.0); // 40 px away: untouched yet
        QMetaObject::invokeMethod(f, "step", Q_ARG(int, 10));
        QMetaObject::invokeMethod(f, "heightAt", Q_RETURN_ARG(qreal, h), Q_ARG(qreal, 190), Q_ARG(qreal, 55));
        QVERIFY2(std::abs(h) > 1e-4, "the ring spreads");
        QTRY_VERIFY_WITH_TIMEOUT(!f->property("running").toBool(), 8000); // calm again: the clock stops
        QCOMPARE(f->property("energy").toReal(), 0.0);
        const int steps = f->property("steps").toInt();
        QTest::qWait(150);
        QCOMPARE(f->property("steps").toInt(), steps); // nothing ticks while idle
        setReduced(true);
        QMetaObject::invokeMethod(card, "drop", Q_ARG(QVariant, 150), Q_ARG(QVariant, 55), Q_ARG(QVariant, 1));
        QVERIFY(!f->property("running").toBool()); // reduced motion: impulses ignored
        setReduced(false);
    }

    void buttonGroupMakesRoom() {
        QQuickItem *g = item("group");
        auto cells = [&] {
            QList<QQuickItem *> out;
            std::function<void(QQuickItem *)> walk = [&](QQuickItem *i) {
                for (QQuickItem *c : i->childItems()) {
                    if (c->property("base").isValid() && c->property("factor").isValid())
                        out << c;
                    walk(c);
                }
            };
            walk(g);
            std::sort(out.begin(), out.end(), [](QQuickItem *a, QQuickItem *b) { return a->x() < b->x(); });
            return out;
        };
        QList<QQuickItem *> c = cells();
        QCOMPARE(c.size(), 3);
        const qreal total = c[0]->width() + c[1]->width() + c[2]->width();
        const qreal w1 = c[1]->width(), w0 = c[0]->width();
        const QPoint at = c[1]->mapToScene(QPointF(c[1]->width() / 2, c[1]->height() / 2)).toPoint();
        QTest::mousePress(window_, Qt::LeftButton, {}, at);
        QCOMPARE(g->property("pressedIndex").toInt(), 1);
        sequence(QStringLiteral("group-press"), 8, 40);
        QTest::qWait(600);
        QVERIFY(c[1]->width() > w1 * 1.25);
        QVERIFY(c[0]->width() < w0);
        QVERIFY(std::abs(c[0]->width() + c[1]->width() + c[2]->width() - total) < 1.5); // the row keeps its width
        QVERIFY(c[1]->property("rad").toReal() < c[1]->height() / 2 - 2); // squarer while pressed
        QTest::mouseRelease(window_, Qt::LeftButton, {}, at);
        sequence(QStringLiteral("group-release"), 8, 40);
        QTRY_VERIFY_WITH_TIMEOUT(std::abs(c[1]->width() - w1) < 0.5, 3000);
    }

    void holdButton() {
        QQuickItem *h = item("hold");
        QSignalSpy confirmed(h, SIGNAL(confirmed()));
        const QPoint at = h->mapToScene(QPointF(h->width() / 2, h->height() / 2)).toPoint();
        QTest::mousePress(window_, Qt::LeftButton, {}, at);
        QTest::qWait(150);
        QTest::mouseRelease(window_, Qt::LeftButton, {}, at);
        QVERIFY(h->property("level").toReal() > 0.1);
        QTRY_COMPARE_WITH_TIMEOUT(h->property("level").toReal(), 0.0, 2000); // let go early: drains
        QCOMPARE(confirmed.count(), 0);
        QTest::mousePress(window_, Qt::LeftButton, {}, at);
        sequence(QStringLiteral("hold"), 10, 45);
        QTRY_COMPARE_WITH_TIMEOUT(confirmed.count(), 1, 2000);
        QVERIFY(h->property("full").toBool());
        QTest::mouseRelease(window_, Qt::LeftButton, {}, at);
        QTRY_COMPARE_WITH_TIMEOUT(h->property("level").toReal(), 0.0, 2000);
    }

    void reactiveLevel() {
        QQuickItem *b = item("rec");
        QCOMPARE(b->scale(), 1.0);
        b->setProperty("level", 1.0);
        QTRY_VERIFY_WITH_TIMEOUT(std::abs(b->scale() - 1.1) < 0.002, 2000); // swell 0.1 at level 1
        b->setProperty("level", 0.0);
        QTRY_VERIFY_WITH_TIMEOUT(std::abs(b->scale() - 1.0) < 0.002, 2000);
        setReduced(true);
        QVERIFY(theme()->property("reducedMotion").toBool());
        b->setProperty("level", 1.0);
        QTest::qWait(50);
        QCOMPARE(b->scale(), 1.0); // reduced motion: glow only, no swell
        b->setProperty("level", -1.0);
        setReduced(false);
        QCOMPARE(b->scale(), 1.0);
    }

    void menuSpringsUnderLiquid() {
        QObject *m = win_->findChild<QObject *>(QStringLiteral("menu"));
        QCOMPARE(m->property("enter").value<QObject *>(), m->property("flatIn").value<QObject *>());
        preset("Liquid Glass");
        QVERIFY2(m->property("liquid").toBool(), "Menu.liquid follows Theme.liquidFx");
        QCOMPARE(m->property("enter").value<QObject *>(), m->property("springIn").value<QObject *>());
        setReduced(true);
        QCOMPARE(m->property("enter").value<QObject *>(), m->property("flatIn").value<QObject *>());
        setReduced(false);
        preset("HX");
    }

    // frame sequences of the motion the software renderer can draw (the shader parts draw their stand-ins)
    void frames() {
        if (frames_.isEmpty())
            QSKIP("HXUI_FX_FRAMES not set");
        preset("Liquid Glass");
        QTest::qWait(100);
        QQuickItem *sw = item("sw");
        sw->setProperty("checked", true);
        sequence(QStringLiteral("knob"), 12, 30);
        QQuickItem *s = item("slider");
        const QPoint at = s->mapToScene(QPointF(s->width() / 2, s->height() / 2)).toPoint();
        QTest::mousePress(window_, Qt::LeftButton, {}, at);
        sequence(QStringLiteral("slider-press"), 8, 40);
        QTest::mouseRelease(window_, Qt::LeftButton, {}, at);
        sequence(QStringLiteral("slider-release"), 12, 35);
        QQuickItem *seg = item("seg");
        seg->setProperty("currentIndex", 2);
        sequence(QStringLiteral("segmented"), 12, 30);
        QQuickItem *card = item("card");
        QMetaObject::invokeMethod(card, "drop", Q_ARG(QVariant, 90), Q_ARG(QVariant, 50), Q_ARG(QVariant, 1));
        QMetaObject::invokeMethod(card, "drop", Q_ARG(QVariant, 220), Q_ARG(QVariant, 70), Q_ARG(QVariant, 0.8));
        sequence(QStringLiteral("water"), 12, 60);
        QQuickItem *mb = item("menuBtn");
        QTest::mouseClick(window_, Qt::LeftButton, {}, mb->mapToScene(QPointF(10, 10)).toPoint());
        sequence(QStringLiteral("menu"), 12, 30); // springs out of the button (scale 0.5 -> 1, Theme.springBouncy)
        QTest::keyClick(window_, Qt::Key_Escape);
        preset("HX");
    }

    void cleanupTestCase() { qInstallMessageHandler(g_prev); }
};

QTEST_MAIN(TestFx)
#include "tst_fx.moc"
