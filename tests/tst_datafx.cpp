// Data / audio effects: HxParticleField (deterministic sampling, start / end on the two shapes, the scatter
// midway), ChartEffects on every chart (marks present, the crosshair snapping along a curve / to the nearest mark,
// the reveal landing at its end under reduced motion, a data swap morphing and settling back, a live tick never
// morphing, nothing running while idle), HxWaveLayers / HarmonicWaves, ConcentricRings, WaveformSeekBar,
// DecodeText and HxAudioAnalyzer.trackPeaks; and the chrome tokens (Codex 44 px bar, plain mode switch, window
// buttons at full ink; Vetta 52 px), SegmentedControl style plain and SidebarItem thread rows.
#include "particlefield.h"

#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

namespace {
QStringList g_warnings;
QtMessageHandler g_prev = nullptr;
void collect(QtMsgType t, const QMessageLogContext &c, const QString &m) {
    if (t != QtDebugMsg && t != QtInfoMsg)
        g_warnings << m;
    if (g_prev)
        g_prev(t, c, m);
}
QVariantMap mark(qreal x, qreal y, qreal w, qreal h) {
    return {{"x", x}, {"y", y}, {"w", w}, {"h", h}, {"color", QColor(Qt::red)}};
}
} // namespace

class TestDataFx : public QObject {
    Q_OBJECT
    QQmlEngine *engine = nullptr;
    QQuickWindow *window = nullptr;
    QObject *theme = nullptr;

    QQuickItem *make(const QByteArray &qml) {
        QQmlComponent c(engine);
        c.setData("import QtQuick\nimport HxUi\n" + qml, QUrl(QStringLiteral("qrc:/tst_datafx.qml")));
        QObject *o = c.create();
        if (!o)
            qWarning() << c.errorString();
        auto *it = qobject_cast<QQuickItem *>(o);
        if (it) {
            it->setParentItem(window->contentItem());
            QTest::qWait(40);
        }
        return it;
    }
    QObject *fx(QQuickItem *chart) { return chart->property("effects").value<QObject *>(); }
    QVariant call(QObject *o, const char *fn, QVariant a = {}, QVariant b = {}) {
        QVariant r;
        if (b.isValid())
            QMetaObject::invokeMethod(o, fn, Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, a), Q_ARG(QVariant, b));
        else if (a.isValid())
            QMetaObject::invokeMethod(o, fn, Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, a));
        else
            QMetaObject::invokeMethod(o, fn, Q_RETURN_ARG(QVariant, r));
        return r;
    }

private slots:
    void initTestCase() {
        engine = new QQmlEngine(this);
        window = new QQuickWindow;
        window->resize(640, 480);
        window->show();
        QVERIFY(QTest::qWaitForWindowExposed(window));
        theme = engine->singletonInstance<QObject *>("HxUi", "Theme");
        QVERIFY(theme);
        g_prev = qInstallMessageHandler(collect);
    }
    void cleanupTestCase() {
        qInstallMessageHandler(g_prev);
        delete window;
    }
    void init() { g_warnings.clear(); theme->setProperty("reducedMotion", true); }
    void cleanup() { QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join(QLatin1Char('\n')))); }

    void particleField() {
        const QVariantList a{mark(0, 0, 10, 10)}, b{mark(100, 50, 20, 20), mark(200, 50, 0, 0)};
        QCOMPARE(hxui::ParticleField::sample(b, 50, 3), hxui::ParticleField::sample(b, 50, 3));
        hxui::ParticleField pf;
        pf.setCount(200);
        pf.morph(a, b);
        QCOMPARE(pf.progress(), 0.0);
        for (int i = 0; i < 200; ++i) {
            const QPointF p = pf.positionAt(i);
            QVERIFY2(p.x() >= 0 && p.x() <= 10 && p.y() >= 0 && p.y() <= 10, "progress 0: inside the first shape");
        }
        pf.setProgress(0.5);
        qreal moved = 0;
        for (int i = 0; i < 200; ++i)
            moved += pf.positionAt(i).x();
        QVERIFY(moved / 200 > 10); // on the way
        pf.setProgress(1);
        int onRect = 0, onPoint = 0;
        for (int i = 0; i < 200; ++i) {
            const QPointF p = pf.positionAt(i);
            if (QRectF(100, 50, 20, 20).contains(p)) ++onRect;
            else if (QLineF(p, QPointF(200, 50)).length() <= 2.6) ++onPoint;
        }
        QCOMPARE(onRect + onPoint, 200);
        QVERIFY(onRect > onPoint * 5); // particles dealt out by area: the 20 x 20 rect holds most
    }

    void everyChartCarriesEffects_data() {
        QTest::addColumn<QByteArray>("qml");
        QTest::newRow("line") << QByteArray("LineChart { width: 300; series: [{ name: 'a', values: [1, 5, 3, 4] }] }");
        QTest::newRow("area") << QByteArray("AreaChart { width: 300; series: [{ name: 'a', values: [1, 5, 3, 4] }] }");
        QTest::newRow("bar") << QByteArray("BarChart { width: 300; categories: ['x', 'y']; series: [{ values: [3, 4] }] }");
        QTest::newRow("hbar") << QByteArray("BarChart { width: 300; horizontal: true; categories: ['x', 'y']; series: [{ values: [3, 4] }] }");
        QTest::newRow("donut") << QByteArray("DonutChart { slices: [{ name: 'a', value: 2 }, { name: 'b', value: 1 }] }");
        QTest::newRow("hist") << QByteArray("Histogram { width: 300; values: [1, 2, 2, 3, 3, 3, 4, 9] }");
        QTest::newRow("scatter") << QByteArray("ScatterChart { width: 300; series: [{ points: [{ x: 1, y: 2 }, { x: 3, y: 1 }] }] }");
        QTest::newRow("heat") << QByteArray("Heatmap { width: 300; rows: ['a']; columns: ['b', 'c']; values: [[1, 2]] }");
        QTest::newRow("gauge") << QByteArray("RadialGauge { value: 60 }");
        QTest::newRow("radar") << QByteArray("RadarChart { width: 300; axes: ['a', 'b', 'c']; series: [{ values: [3, 5, 2] }] }");
        QTest::newRow("box") << QByteArray("BoxPlot { width: 300; groups: [{ name: 'g', values: [1, 2, 3, 4, 5, 6, 20] }] }");
    }
    void everyChartCarriesEffects() {
        QFETCH(QByteArray, qml);
        QQuickItem *c = make(qml);
        QVERIFY(c);
        QObject *e = fx(c);
        QVERIFY(e);
        QVERIFY(e->property("source").value<QQuickItem *>());
        QVERIFY(!e->property("marks").toList().isEmpty());
        // reduced motion: the sweep landed at once, nothing lit, nothing running
        QVERIFY(e->property("head").toReal() >= 1);
        QVERIFY(!e->property("revealing").toBool());
        QVERIFY(!e->property("lit").toBool());
        QVERIFY(!e->property("morphing").toBool());
        // a pinned pointer snaps onto a mark
        e->setProperty("pin", QPointF(20, 20));
        QVERIFY(e->property("point").isValid() && !e->property("point").isNull());
        e->setProperty("crosshair", false);
        QVERIFY(e->property("point").isNull());
        delete c;
    }

    void crosshairGlidesAlongCurve() {
        QQuickItem *c = make("LineChart { width: 401; height: 200; axes: false; series: [{ name: 'a', values: [0, 10, 0] }]; yMin: 0; yMax: 10 }");
        QVERIFY(c);
        QObject *e = fx(c);
        const QVariantList marks = e->property("marks").toList();
        QCOMPARE(marks.size(), 3);
        const qreal x0 = marks[0].toMap()["x"].toReal(), x1 = marks[1].toMap()["x"].toReal();
        const QVariantMap mid = call(e, "snapAt", (x0 + x1) / 2, 0.0).toMap();
        QVERIFY(qAbs(mid["v"].toReal() - 5) < 0.01); // halfway up the first segment
        QVERIFY(qAbs(mid["x"].toReal() - (x0 + x1) / 2) < 0.01);
        delete c;

        QQuickItem *b = make("BarChart { width: 400; categories: ['a', 'b', 'c', 'd']; series: [{ values: [1, 2, 3, 4] }] }");
        QVERIFY(b);
        const QVariantMap p = call(fx(b), "snapAt", 390.0, 0.0).toMap();
        QCOMPARE(p["v"].toInt(), 4); // nearest bar by x
        delete b;
    }

    void morphOnSwapNotOnTick() {
        theme->setProperty("reducedMotion", false);
        QQuickItem *c = make("BarChart { width: 300; height: 200; categories: ['x', 'y', 'z']; series: [{ values: [3, 4, 5] }] }");
        QVERIFY(c);
        QObject *e = fx(c);
        QTRY_VERIFY_WITH_TIMEOUT(!e->property("revealing").toBool(), 3000);
        QVERIFY(!e->property("lit").toBool()); // idle after the sweep (software renderer: never lit)
        c->setProperty("series", QVariant::fromValue(QVariantList{QVariantMap{{"values", QVariantList{5, 1, 2}}}}));
        QTRY_VERIFY_WITH_TIMEOUT(e->property("morphing").toBool(), 500);
        QCOMPARE(e->property("source").value<QQuickItem *>()->opacity(), 0.0); // the marks hand over to particles
        QTRY_VERIFY_WITH_TIMEOUT(!e->property("morphing").toBool(), 3000);
        QCOMPARE(e->property("source").value<QQuickItem *>()->opacity(), 1.0);
        delete c;

        QQuickItem *l = make("LineChart { width: 300; capacity: 5; series: [{ name: 'a', values: [1, 2, 3, 4, 5] }] }");
        QVERIFY(l);
        QObject *le = fx(l);
        QTRY_VERIFY_WITH_TIMEOUT(!le->property("revealing").toBool(), 3000);
        l->setProperty("series", QVariant::fromValue(QVariantList{QVariantMap{{"name", "a"}, {"values", QVariantList{2, 3, 4, 5, 6}}}}));
        QTest::qWait(60);
        QVERIFY(!le->property("morphing").toBool()); // a live tick (shifted in) never morphs
        delete l;

        theme->setProperty("reducedMotion", true);
        QQuickItem *r = make("BarChart { width: 300; categories: ['x']; series: [{ values: [3] }] }");
        r->setProperty("series", QVariant::fromValue(QVariantList{QVariantMap{{"values", QVariantList{9}}}}));
        QTest::qWait(60);
        QVERIFY(!fx(r)->property("morphing").toBool()); // reduced motion: straight to the new data
        delete r;
    }

    void audioPieces() {
        QQuickItem *w = make("HarmonicWaves { width: 300; height: 80; levels: [0.8, 0.5, 0.3] }");
        QVERIFY(w);
        w->setProperty("playing", false);
        QObject *layers = nullptr;
        for (QQuickItem *k : w->childItems())
            if (QByteArray(k->metaObject()->className()).contains("WaveLayers")) layers = k;
        QVERIFY(layers);
        qreal end = 0, mid = 0;
        QMetaObject::invokeMethod(layers, "offsetAt", Q_RETURN_ARG(qreal, end), Q_ARG(int, 0), Q_ARG(qreal, 0.0));
        QCOMPARE(end, 0.0); // tapered to the centre line at the ends
        for (qreal x = 0.3; x < 0.7; x += 0.05) {
            qreal o = 0;
            QMetaObject::invokeMethod(layers, "offsetAt", Q_RETURN_ARG(qreal, o), Q_ARG(int, 0), Q_ARG(qreal, x));
            mid = std::max(mid, std::abs(o));
        }
        QVERIFY(mid > 10); // the base wave is 0.8 of half the height
        delete w;

        QQuickItem *rings = make("ConcentricRings { values: [0.8, 0.5, 0.25]; labels: ['a', 'b', 'c'] }");
        QVERIFY(rings);
        delete rings;

        QQuickItem *bar = make("WaveformSeekBar { width: 250; height: 30; peaks: [0.1, 0.9, 0.5, 0.3]; duration: 100; position: 25 }");
        QVERIFY(bar);
        QCOMPARE(bar->property("bars").toInt(), 50); // (250 + 2) / (3 + 2)
        QCOMPARE(bar->property("levels").toList().size(), 50);
        QSignalSpy seek(bar, SIGNAL(seekRequested(double)));
        QTest::mouseClick(window, Qt::LeftButton, {}, bar->mapToScene(QPointF(125, 15)).toPoint());
        QCOMPARE(seek.count(), 1);
        QVERIFY(qAbs(seek.first().first().toDouble() - 50) < 1);
        delete bar;

        QQuickItem *d = make("DecodeText { value: 'AB 12' }");
        QVERIFY(d);
        d->setProperty("value", "CD 34");
        QCOMPARE(d->property("text").toString(), QStringLiteral("CD 34")); // reduced motion: at once
        theme->setProperty("reducedMotion", false);
        d->setProperty("value", "EF 56");
        QVERIFY(d->property("decoding").toBool());
        QTRY_COMPARE_WITH_TIMEOUT(d->property("text").toString(), QStringLiteral("EF 56"), 3000);
        QVERIFY(!d->property("decoding").toBool());
        delete d;

        QQuickItem *an = make("Item { property HxAudioAnalyzer a: HxAudioAnalyzer { active: false } }");
        QObject *a = an->property("a").value<QObject *>();
        auto trackPeaks = [a](int n) {
            QList<float> r;
            QMetaObject::invokeMethod(a, "trackPeaks", Q_RETURN_ARG(QList<float>, r), Q_ARG(int, n));
            return r;
        };
        QVERIFY(trackPeaks(8).isEmpty()); // nothing loaded
        QMetaObject::invokeMethod(a, "loadDemo");
        QTRY_VERIFY_WITH_TIMEOUT(a->property("loaded").toBool(), 5000);
        const QList<float> peaks = trackPeaks(32);
        QCOMPARE(peaks.size(), 32);
        float top = 0;
        for (float v : peaks) top = std::max(top, v);
        QCOMPARE(top, 1.0f);
        delete an;
    }

    void chromeTokens() {
        QObject *eng = theme->property("engine").value<QObject *>();
        QVERIFY(eng);
        QMetaObject::invokeMethod(eng, "applyPreset", Q_ARG(QString, "HX"));
        QCOMPARE(theme->property("chrome").toString(), QStringLiteral("codex"));
        QCOMPARE(theme->property("titleBarHeight").toInt() + theme->property("space2").toInt(), 44);
        QCOMPARE(theme->property("windowButtonOpacity").toReal(), 1.0);
        QCOMPARE(theme->property("segmentStyle").toString(), QStringLiteral("plain"));
        QMetaObject::invokeMethod(eng, "applyPreset", Q_ARG(QString, "Vetta"));
        QCOMPARE(theme->property("chrome").toString(), QStringLiteral("vetta"));
        QCOMPARE(theme->property("titleBarHeight").toInt() + theme->property("space2").toInt(), 52);
        QCOMPARE(theme->property("titleContentOffset").toInt(), 7);
        QCOMPARE(theme->property("segmentStyle").toString(), QStringLiteral("track"));
        QMetaObject::invokeMethod(eng, "applyPreset", Q_ARG(QString, "HX"));

        QQuickItem *seg = make("SegmentedControl { style: 'plain'; model: ['本地', '工作树', '云端'] }");
        QVERIFY(seg);
        const auto kids = seg->childItems();
        QVERIFY(!kids.isEmpty() && !kids.first()->isVisible()); // no track
        delete seg;

        QTest::mouseMove(window, QPoint(630, 470)); // away from the rows (not hovered)
        QQuickItem *row = make("Column { property alias a: a; property alias b: b; width: 240\n"
                               "SidebarItem { id: a; width: 240; text: 'x'; iconName: 'message-circle-lines'; thread: true }\n"
                               "SidebarItem { id: b; width: 240; text: 'y'; iconName: 'folder' } }");
        QVERIFY(row);
        auto icon = [](QObject *o) { return o->findChild<QQuickItem *>(QStringLiteral("sidebarIcon"))->property("color").value<QColor>(); };
        QTRY_COMPARE(icon(row->property("a").value<QObject *>()), theme->property("glassLabelFaint").value<QColor>()); // after the colour Behavior
        QTRY_COMPARE(icon(row->property("b").value<QObject *>()), theme->property("glassLabel").value<QColor>());
        delete row;
    }
};

QTEST_MAIN(TestDataFx)
#include "tst_datafx.moc"
