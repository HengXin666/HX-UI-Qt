// Charts: HxChartScale tick / domain / format maths, HxStats against known values (numpy / R results), every chart
// component instantiated with empty, one-point and NaN data without a QML warning, and hit-testing that maps a
// position to the right point / bar / slice / cell; a LineChart (two series, legend) beside a single-series BarChart
// (no legend) in one RowLayout share the plot's top and baseline in pixels, and a Sparkline's area fill stops at its
// baseline instead of staining the padding under it.
#include "chartscale.h"
#include "stats.h"

#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <cmath>

using hxui::HxChartScale;
using hxui::HxStats;

namespace {
QStringList g_warnings;
QtMessageHandler g_prev = nullptr;
void collect(QtMsgType t, const QMessageLogContext &c, const QString &m) {
    if (t != QtDebugMsg && t != QtInfoMsg)
        g_warnings << m;
    if (g_prev)
        g_prev(t, c, m);
}
bool near(double a, double b, double eps = 1e-9) { return std::abs(a - b) <= eps * std::max(1.0, std::abs(b)); }
} // namespace

class TestCharts : public QObject {
    Q_OBJECT
    QQmlEngine *engine = nullptr;
    QQuickWindow *window = nullptr;

    QQuickItem *make(const QByteArray &qml) {
        QQmlComponent c(engine);
        c.setData("import QtQuick\nimport HxUi\n" + qml, QUrl(QStringLiteral("qrc:/tst_charts.qml")));
        QObject *o = c.create();
        if (!o)
            qWarning() << c.errorString();
        auto *it = qobject_cast<QQuickItem *>(o);
        if (it) {
            // in a shown window, so layouts polish and the plot gets its size
            it->setParentItem(window->contentItem());
            QTest::qWait(30);
        }
        return it;
    }

private slots:
    void initTestCase() {
        engine = new QQmlEngine(this);
        window = new QQuickWindow;
        window->resize(640, 480);
        window->show();
        QVERIFY(QTest::qWaitForWindowExposed(window));
        g_prev = qInstallMessageHandler(collect);
    }
    void cleanupTestCase() {
        qInstallMessageHandler(g_prev);
        delete window;
    }

    void ticks() {
        QCOMPARE(HxChartScale::linearTicks(0, 1, 10), (QList<double>{0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1}));
        QCOMPARE(HxChartScale::linearTicks(0, 100, 5), (QList<double>{0, 20, 40, 60, 80, 100}));
        QCOMPARE(HxChartScale::linearTicks(-7, 13, 4), (QList<double>{-5, 0, 5, 10}));
        QCOMPARE(HxChartScale::linearTicks(3, 3, 5), QList<double>{3});
        QVERIFY(HxChartScale::linearTicks(NAN, 1, 5).isEmpty());
        QCOMPARE(HxChartScale::tickStep(0, 10, 5), 2.0);
        QCOMPARE(HxChartScale::niceDomain(3.2, 97.5, 5), (QList<double>{0, 100}));
        QCOMPARE(HxChartScale::niceDomain(0.201, 0.968, 10), (QList<double>{0.2, 1.0}));
        QCOMPARE(HxChartScale::niceDomain(5, 5, 5), (QList<double>{4.4, 5.6}));
        // bytes: steps of whole MB, not 1.91 MB
        QCOMPARE(HxChartScale::niceDomain(0, 11.4e6, 5, 1024), (QList<double>{0, 12 * 1048576.0}));
        QCOMPARE(HxChartScale::linearTicks(0, 4 * 1048576.0, 4, 1024), (QList<double>{0, 1048576, 2097152, 3145728, 4194304}));
        QCOMPARE(HxChartScale::logTicks(1, 1000), (QList<double>{1, 10, 100, 1000}));
        QCOMPARE(HxChartScale::logTicks(1, 50), (QList<double>{1, 2, 5, 10, 20, 50}));
        const QList<double> t = HxChartScale::timeTicks(0, 60e3, 6);
        QCOMPARE(t.size(), 7);
        QCOMPARE(t[1] - t[0], 10e3);
        QVERIFY(near(HxChartScale::linear(5, 0, 10, 100, 0), 50));
        QVERIFY(near(HxChartScale::log(100, 1, 10000, 0, 1), 0.5));
    }

    void format() {
        QCOMPARE(HxChartScale::format(1234.6), QStringLiteral("1,235"));
        QCOMPARE(HxChartScale::format(0.5), QStringLiteral("0.5"));
        QCOMPARE(HxChartScale::format(1500, "si"), QStringLiteral("1.5K"));
        QCOMPARE(HxChartScale::format(2.5e6, "si"), QStringLiteral("2.5M"));
        QCOMPARE(HxChartScale::format(123456, "zh"), QStringLiteral("12.3万"));
        QCOMPARE(HxChartScale::format(3.2e8, "zh"), QStringLiteral("3.2亿"));
        QCOMPARE(HxChartScale::format(1536, "bytes"), QStringLiteral("1.5 KB"));
        QCOMPARE(HxChartScale::format(5 * 1073741824.0, "bytes"), QStringLiteral("5 GB"));
        QCOMPARE(HxChartScale::format(512, "bytes/s"), QStringLiteral("512 B/s"));
        QCOMPARE(HxChartScale::format(42.345, "%"), QStringLiteral("42.3%"));
        QCOMPARE(HxChartScale::format(0.1234, "ratio"), QStringLiteral("12.3%"));
        QCOMPARE(HxChartScale::format(8.26, "ms"), QStringLiteral("8.3 ms"));
        QCOMPARE(HxChartScale::format(2500, "ms"), QStringLiteral("2.5 s"));
        QCOMPARE(HxChartScale::format(NAN), QStringLiteral("—"));
    }

    void stats() {
        const QList<double> v{2, 4, 4, 4, 5, 5, 7, 9};
        QCOMPARE(HxStats::mean(v), 5.0);
        QCOMPARE(HxStats::median(v), 4.5);
        QVERIFY(near(HxStats::variance(v), 32.0 / 7)); // sample variance (R var())
        QVERIFY(near(HxStats::stddev(v), std::sqrt(32.0 / 7)));
        QCOMPARE(HxStats::quantile({1, 2, 3, 4}, 0.25), 1.75); // numpy.percentile linear
        QCOMPARE(HxStats::quantile({1, 2, 3, 4}, 0.9), 3.7);
        QCOMPARE(HxStats::min({3, NAN, -1}), -1.0);
        QCOMPARE(HxStats::max({3, NAN, -1}), 3.0);
        QCOMPARE(HxStats::count({1, NAN, INFINITY, 2}), 2);
        QVERIFY(std::isnan(HxStats::mean({})));
        QVERIFY(std::isnan(HxStats::variance({1})));
        QCOMPARE(HxStats::percentChange(50, 75), 50.0);
        QVERIFY(std::isnan(HxStats::percentChange(0, 1)));
        QCOMPARE(HxStats::movingAverage({1, 2, 3, 4, 5}, 3), (QList<double>{1, 1.5, 2, 3, 4}));
        const QList<double> e = HxStats::ema({10, 20, 30}, 0.5);
        QCOMPARE(e, (QList<double>{10, 15, 22.5}));
        QCOMPARE(HxStats::normalize({0, 5, 10}), (QList<double>{0, 0.5, 1}));
        QCOMPARE(HxStats::normalize({3, 3}), (QList<double>{0.5, 0.5}));
        const QList<double> z = HxStats::zScore({1, 2, 3});
        QVERIFY(near(z[0], -1) && near(z[2], 1));
    }

    void regression() {
        const QVariantMap f = HxStats::linearRegression({1, 2, 3, 4, 5}, {2, 4, 5, 4, 5});
        QVERIFY(near(f["slope"].toDouble(), 0.6));
        QVERIFY(near(f["intercept"].toDouble(), 2.2));
        QVERIFY(near(f["r2"].toDouble(), 0.6));
        QCOMPARE(f["n"].toInt(), 5);
        QVERIFY(near(HxStats::correlation({1, 2, 3}, {2, 4, 6}), 1));
        QVERIFY(near(HxStats::correlation({1, 2, 3}, {6, 4, 2}), -1));
        QVERIFY(std::isnan(HxStats::correlation({1, 2, 3}, {5, 5, 5})));
        QVERIFY(std::isnan(HxStats::linearRegression({1}, {1})["slope"].toDouble()));
    }

    void histogram() {
        QList<double> v;
        for (int i = 0; i < 100; ++i)
            v << i;
        // FD: IQR 49.5, n 100 → width 2·49.5/100^(1/3) ≈ 21.3 → ceil(99 / 21.3) = 5 bins
        QCOMPARE(HxStats::binCount(v), 5);
        const QVariantList h = HxStats::histogram(v, 0);
        int total = 0;
        for (const QVariant &b : h)
            total += b.toMap()["count"].toInt();
        QCOMPARE(total, 100);
        QCOMPARE(h.first().toMap()["x0"].toDouble(), 0.0);
        QVERIFY(h.last().toMap()["x1"].toDouble() >= 99);
        QCOMPARE(HxStats::histogram({7, 7, 7}).size(), 1);
        QVERIFY(HxStats::histogram({}).isEmpty());
        QCOMPARE(HxStats::binCount({1}), 1);
    }

    void box() {
        const QVariantMap b = HxStats::boxStats({1, 2, 3, 4, 5, 6, 7, 8, 9, 100});
        QCOMPARE(b["median"].toDouble(), 5.5);
        QCOMPARE(b["q1"].toDouble(), 3.25);
        QCOMPARE(b["q3"].toDouble(), 7.75);
        QCOMPARE(b["hi"].toDouble(), 9.0);
        QCOMPARE(b["lo"].toDouble(), 1.0);
        QCOMPARE(b["outliers"].toList(), QVariantList{100.0});
        QVERIFY(HxStats::boxStats({NAN}).isEmpty());
    }

    void instantiate_data() {
        QTest::addColumn<QByteArray>("qml");
        const QList<QPair<const char *, QByteArray>> data{
            {"empty", "[]"}, {"one", "[4]"}, {"nan", "[NaN, 3, NaN, null, 5]"}};
        for (const auto &[name, d] : data) {
            const QByteArray n(name);
            QTest::newRow("line " + n) << "LineChart { width: 300; series: [{ name: 'a', values: " + d + " }, { name: 'b', values: " + d + " }]; curve: 'step'; area: true }";
            QTest::newRow("bar " + n) << "BarChart { width: 300; categories: ['x', 'y']; series: [{ name: 'a', values: " + d + " }]; stacked: true }";
            QTest::newRow("hbar " + n) << "BarChart { width: 300; horizontal: true; categories: ['x']; series: [{ name: 'a', values: " + d + " }] }";
            QTest::newRow("donut " + n) << "DonutChart { slices: (" + d + ").map((v, i) => ({ name: 'n' + i, value: v })) }";
            QTest::newRow("hist " + n) << "Histogram { width: 300; values: " + d + " }";
            QTest::newRow("scatter " + n) << "ScatterChart { width: 300; regression: true; series: [{ name: 's', points: (" + d + ").map((v, i) => ({ x: i, y: v })) }] }";
            QTest::newRow("heat " + n) << "Heatmap { width: 300; rows: ['a']; columns: ['b', 'c']; values: [" + d + "] }";
            QTest::newRow("calendar " + n) << "Heatmap { width: 300; mode: 'calendar'; days: " + d + " }";
            QTest::newRow("gauge " + n) << "RadialGauge { value: (" + d + ")[0] ?? NaN }";
            QTest::newRow("radar " + n) << "RadarChart { width: 300; axes: ['a', 'b', 'c']; series: [{ name: 'a', values: " + d + " }] }";
            QTest::newRow("box " + n) << "BoxPlot { width: 300; groups: [{ name: 'g', values: " + d + " }] }";
        }
    }
    void instantiate() {
        QFETCH(QByteArray, qml);
        g_warnings.clear();
        QQuickItem *it = make(qml);
        QVERIFY(it);
        QCoreApplication::processEvents();
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join(QLatin1Char('\n'))));
        delete it;
    }

    void hitTesting() {
        g_warnings.clear();
        QQuickItem *line = make("LineChart { width: 400; height: 200; series: [{ name: 'a', values: [1, 2, 3, 4, 5] }]; axes: false }");
        QVERIFY(line);
        QVariant r;
        QMetaObject::invokeMethod(line, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 0.0));
        QCOMPARE(r.toInt(), 0);
        QMetaObject::invokeMethod(line, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 399.0));
        QCOMPARE(r.toInt(), 4);
        QMetaObject::invokeMethod(line, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 210.0));
        QCOMPARE(r.toInt(), 2);
        QMetaObject::invokeMethod(line, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, -5.0));
        QCOMPARE(r.toInt(), -1);
        delete line;

        QQuickItem *bar = make("BarChart { width: 400; categories: ['a', 'b', 'c', 'd']; series: [{ values: [1, 2, 3, 4] }] }");
        QVERIFY(bar);
        QMetaObject::invokeMethod(bar, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 1.0), Q_ARG(QVariant, 10.0));
        QCOMPARE(r.toInt(), 0);
        delete bar;

        QQuickItem *donut = make("DonutChart { size: 100; slices: [{ value: 1 }, { value: 1 }, { value: 2 }] }");
        QVERIFY(donut);
        // 12 → 3 o'clock is slice 0 (25%), 3 → 6 is slice 1, the left half slice 2; the hole is nothing
        QMetaObject::invokeMethod(donut, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 90.0), Q_ARG(QVariant, 40.0));
        QCOMPARE(r.toInt(), 0);
        QMetaObject::invokeMethod(donut, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 90.0), Q_ARG(QVariant, 60.0));
        QCOMPARE(r.toInt(), 1);
        QMetaObject::invokeMethod(donut, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 5.0), Q_ARG(QVariant, 50.0));
        QCOMPARE(r.toInt(), 2);
        QMetaObject::invokeMethod(donut, "indexAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 50.0), Q_ARG(QVariant, 50.0));
        QCOMPARE(r.toInt(), -1);
        delete donut;

        QQuickItem *heat = make("Heatmap { width: 300; cell: 10; gap: 2; rows: ['a', 'b']; columns: ['x', 'y', 'z']; values: [[1, 2, 3], [4, 5, 6]] }");
        QVERIFY(heat);
        QMetaObject::invokeMethod(heat, "cellAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 26.0), Q_ARG(QVariant, 14.0));
        QCOMPARE(r.toMap()["row"].toInt(), 1);
        QCOMPARE(r.toMap()["col"].toInt(), 2);
        QMetaObject::invokeMethod(heat, "cellAt", Q_RETURN_ARG(QVariant, r), Q_ARG(QVariant, 11.0), Q_ARG(QVariant, 1.0));
        QCOMPARE(r.toMap()["row"].toInt(), -1); // in the gap
        delete heat;
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join(QLatin1Char('\n'))));
    }
    // the red rows in column x of img between y0 and y1: {first, last}, or {-1, -1}
    static QPair<int, int> redSpan(const QImage &img, int x, int y0, int y1) {
        int first = -1, last = -1;
        for (int y = y0; y < y1; ++y) {
            const QColor c = img.pixelColor(x, y);
            if (c.red() > 150 && c.green() < 90 && c.blue() < 90) {
                if (first < 0)
                    first = y;
                last = y;
            }
        }
        return {first, last};
    }
    void plotsAlignInRow() {
        g_warnings.clear();
        // line: one series pinned at the top of its scale, one on the floor; bar: one bar filling its scale. Both red
        // on black, so the red in each chart's middle column runs from its plot top to its plot baseline.
        QQuickItem *row = make("import QtQuick.Layouts\nRectangle { width: 620; height: 300; color: 'black'\n"
            "  property alias line: line; property alias bar: bar\n"
            "  RowLayout { x: 10; y: 10; width: 600; spacing: 20\n"
            "    LineChart { id: line; Layout.fillWidth: true; Layout.preferredWidth: 1; yMin: 0; yMax: 100; chartHeight: 150\n"
            "      series: [{ name: 'top', values: [100, 100, 100, 100], color: 'red' },"
            "               { name: 'floor', values: [0, 0, 0, 0], color: 'red' }] }\n"
            "    BarChart { id: bar; Layout.fillWidth: true; Layout.preferredWidth: 1; chartHeight: 150; categories: ['a']\n"
            "      series: [{ name: 'n', values: [10], color: 'red' }] } } }");
        QVERIFY(row);
        auto *line = row->property("line").value<QQuickItem *>();
        auto *bar = row->property("bar").value<QQuickItem *>();
        QVERIFY(line && bar);
        QTRY_VERIFY(line->width() > 200 && bar->width() > 200);
        QTest::qWait(100); // the enter animation (reduced motion: at once) and a frame
        const QImage img = window->grabWindow();
        const qreal dpr = img.devicePixelRatio();
        const auto mid = [&](QQuickItem *it) { return int(it->mapToScene(QPointF(it->width() / 2, 0)).x() * dpr); };
        const QPair<int, int> l = redSpan(img, mid(line), 0, int(300 * dpr)), b = redSpan(img, mid(bar), 0, int(300 * dpr));
        QVERIFY2(l.first >= 0 && b.first >= 0, "no chart drawn");
        const QByteArray why = QByteArray("line plot y ") + QByteArray::number(l.first) + ".." + QByteArray::number(l.second)
            + ", bar plot y " + QByteArray::number(b.first) + ".." + QByteArray::number(b.second);
        // the line's 1.5 px stroke straddles the edge by a pixel; a missing legend row moves the bar by ~13 px
        QVERIFY2(std::abs(l.first - b.first) <= int(std::ceil(dpr)) + 1, why.constData());
        QVERIFY2(std::abs(l.second - b.second) <= int(std::ceil(dpr)) + 1, why.constData());
        delete row;

        // a flat Sparkline at its top with an opaque fill: the rows under its baseline (the bottom pad) stay black
        QQuickItem *spark = make("Rectangle { width: 120; height: 60; color: 'black'\n"
            "  Sparkline { x: 10; y: 10; width: 100; height: 40; values: [10, 10, 10]; minValue: 0; maxValue: 10\n"
            "    exactScale: true; fillOpacity: 1; color: 'red'; lineWidth: 2 } }");
        QVERIFY(spark);
        QTest::qWait(50);
        const QImage s = window->grabWindow();
        const qreal sd = s.devicePixelRatio();
        // pad = lineWidth + 1 = 3: the baseline is at y 10 + 40 - 3 = 47; 48 .. 49 is padding
        for (int y = int(48 * sd); y < int(50 * sd); ++y)
            for (int x = int(20 * sd); x < int(100 * sd); x += 7)
                QVERIFY2(s.pixelColor(x, y).red() < 8, qPrintable(QStringLiteral("fill under the baseline at %1,%2").arg(x).arg(y)));
        QVERIFY(s.pixelColor(int(60 * sd), int(40 * sd)).red() > 20); // the fill itself is there
        delete spark;
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join(QLatin1Char('\n'))));
    }
};

QTEST_MAIN(TestCharts)
#include "tst_charts.moc"
