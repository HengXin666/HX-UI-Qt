// Pure helpers: avatar initial and colour bucket, byte formatting, axis ticks, semver / SHA256SUMS / asset names,
// and the monotone tangents behind Sparkline's smooth curve.
#include "sparkline.h"
#include "update/version.h"
#include "util.h"

#include <QTest>

using hxui::HxUtil;
using namespace hxui::update;

class TestUtil : public QObject {
    Q_OBJECT
private slots:
    void initial_data() {
        QTest::addColumn<QString>("name");
        QTest::addColumn<QString>("initial");
        QTest::newRow("latin") << "heng" << "H";
        QTest::newRow("cjk") << "东方 Project" << "东";
        QTest::newRow("kana") << "ヨスガノソラ" << "ヨ";
        QTest::newRow("emoji first") << "🎵 miku" << "M";
        QTest::newRow("zwj emoji") << "👩‍💻Dev" << "D";
        QTest::newRow("flag") << "🇯🇵 Tokyo" << "T";
        QTest::newRow("symbols and spaces") << "  ★☆ (alice)" << "A";
        QTest::newRow("digit") << "42 club" << "4";
        QTest::newRow("accented") << "élan" << "É";
        QTest::newRow("combining") << QString::fromUtf8("e\u0301tude") << QString::fromUtf8("E\u0301");
        QTest::newRow("enclosed emoji letter") << "Ⓜ️ metro" << "M";
        QTest::newRow("emoji only") << "🌸🌸" << "";
        QTest::newRow("empty") << "" << "";
    }
    void initial() {
        QFETCH(QString, name);
        QFETCH(QString, initial);
        QCOMPARE(HxUtil::initialOf(name), initial);
    }

    void bucketIsStable() {
        QCOMPARE(HxUtil::bucketOf(QStringLiteral("Heng_Xin"), 5), HxUtil::bucketOf(QStringLiteral("Heng_Xin"), 5));
        for (const QString &n : {QStringLiteral("a"), QStringLiteral("东方"), QString()}) {
            const int b = HxUtil::bucketOf(n, 5);
            QVERIFY(b >= 0 && b < 5);
        }
        QCOMPARE(HxUtil::bucketOf(QStringLiteral("x"), 0), 0);
    }

    void formatDuration() {
        QCOMPARE(HxUtil::formatDuration(0), QStringLiteral("0:00"));
        QCOMPARE(HxUtil::formatDuration(65.9), QStringLiteral("1:05"));
        QCOMPARE(HxUtil::formatDuration(599), QStringLiteral("9:59"));
        QCOMPARE(HxUtil::formatDuration(3723), QStringLiteral("1:02:03"));
        QCOMPARE(HxUtil::formatDuration(245, 4800), QStringLiteral("0:04:05"));
        QCOMPARE(HxUtil::formatDuration(-3), QStringLiteral("0:00"));
        QCOMPARE(HxUtil::formatDuration(qQNaN()), QStringLiteral("0:00"));
        QCOMPARE(HxUtil::formatDuration(qInf()), QStringLiteral("0:00"));
    }
    void formatBytes() {
        QCOMPARE(HxUtil::formatBytes(512), QStringLiteral("512 B"));
        QCOMPARE(HxUtil::formatBytes(1536), QStringLiteral("1.5 KB"));
        QCOMPARE(HxUtil::formatBytes(248.9 * 1048576), QStringLiteral("249 MB"));
        QCOMPARE(HxUtil::formatBytes(29.0 * 1048576), QStringLiteral("29.0 MB"));
    }
    void formatSpeed() {
        QCOMPARE(HxUtil::formatSpeed(0), QStringLiteral("0 B/s"));
        QCOMPARE(HxUtil::formatSpeed(900), QStringLiteral("900 B/s"));
        QCOMPARE(HxUtil::formatSpeed(1536), QStringLiteral("1.5 KB/s"));
        QCOMPARE(HxUtil::formatSpeed(12.34 * 1048576), QStringLiteral("12.3 MB/s"));
        QCOMPARE(HxUtil::formatSpeed(-5), QStringLiteral("0 B/s"));
        QCOMPARE(HxUtil::formatSpeed(qQNaN()), QStringLiteral("0 B/s"));
    }
    void formatEta() {
        QCOMPARE(HxUtil::formatEta(0), QStringLiteral("0 秒"));
        QCOMPARE(HxUtil::formatEta(41.2), QStringLiteral("42 秒"));
        QCOMPARE(HxUtil::formatEta(200), QStringLiteral("3 分 20 秒"));
        QCOMPARE(HxUtil::formatEta(3900), QStringLiteral("1 时 05 分"));
        QCOMPARE(HxUtil::formatEta(93600), QStringLiteral("1 天 2 时"));
        QCOMPARE(HxUtil::formatEta(-1), QStringLiteral("—"));
        QCOMPARE(HxUtil::formatEta(qInf()), QStringLiteral("—"));
        QCOMPARE(HxUtil::etaSeconds(25, 125, 10), 10.0);
        QCOMPARE(HxUtil::etaSeconds(200, 125, 10), 0.0);
        QCOMPARE(HxUtil::etaSeconds(25, 125, 0), -1.0);
        QCOMPARE(HxUtil::etaSeconds(25, 0, 10), -1.0);
    }
    void fileKind_data() {
        QTest::addColumn<QString>("name");
        QTest::addColumn<QString>("kind");
        QTest::newRow("video") << "[字幕组] 第01話.MKV" << "video";
        QTest::newRow("mpeg-ts") << "live.ts" << "video";
        QTest::newRow("audio") << "music/01 - song.flac" << "audio";
        QTest::newRow("image") << "壁纸.webp" << "image";
        QTest::newRow("tar.gz") << "qt-everywhere-6.8.2.tar.gz" << "archive";
        QTest::newRow("document") << "手册.pdf" << "document";
        QTest::newRow("app") << "HXLoLi_Studio-1.0-x86_64.AppImage" << "app";
        QTest::newRow("disc") << "debian-13.iso" << "disc";
        QTest::newRow("torrent") << "ubuntu.torrent" << "torrent";
        QTest::newRow("no extension") << "README" << "file";
        QTest::newRow("dot file") << ".bashrc" << "file";
        QTest::newRow("dot in folder") << "v1.2/README" << "file";
        QTest::newRow("trailing dot") << "name." << "file";
    }
    void fileKind() {
        QFETCH(QString, name);
        QFETCH(QString, kind);
        QCOMPARE(HxUtil::fileKind(name), kind);
    }

    void niceTicks() {
        using L = QList<qreal>;
        QCOMPARE(HxUtil::niceTicks(900), (L{0, 500, 1000}));
        QCOMPARE(HxUtil::niceTicks(73), (L{0, 20, 40, 60, 80}));
        QCOMPARE(HxUtil::niceTicks(100), (L{0, 50, 100}));
        QCOMPARE(HxUtil::niceTicks(0.37), (L{0, 0.1, 0.2, 0.3, 0.4}));
        QCOMPARE(HxUtil::niceTicks(0), (L{0, 1}));
        QCOMPARE(HxUtil::niceTicks(59, 5), (L{0, 20, 40, 60}));
        // bytes: steps are nice in KB / MB, never 1.5 MB
        QCOMPARE(HxUtil::niceTicks(5200, 5, 1024), (L{0, 2048, 4096, 6144}));
        QCOMPARE(HxUtil::niceTicks(1010, 5, 1024), (L{0, 512, 1024}));
        for (qreal m : {1.0, 3.3, 47.0, 999.0, 12345.0, 0.004}) {
            const L t = HxUtil::niceTicks(m);
            QVERIFY2(t.size() >= 3 && t.size() <= 5, qPrintable(QString::number(m)));
            QVERIFY(t.last() >= m);
        }
    }

    void versions() {
        QVERIFY(isNewer(QStringLiteral("1.2.0"), QStringLiteral("1.1.9")));
        QVERIFY(isNewer(QStringLiteral("v1.2.0"), QStringLiteral("1.2.0-rc.2")));
        QVERIFY(isNewer(QStringLiteral("1.2.0-rc.10"), QStringLiteral("1.2.0-rc.2")));
        QVERIFY(!isNewer(QStringLiteral("1.2.0"), QStringLiteral("1.2.0")));
        QVERIFY(!isNewer(QStringLiteral("garbage"), QStringLiteral("1.0.0")));
        QCOMPARE(versionFromTag(QStringLiteral("hx-pxy-v1.2.0"), QStringLiteral("hx-pxy-v")), QStringLiteral("1.2.0"));
        QCOMPARE(versionFromTag(QStringLiteral("studio-v1.2.0"), QStringLiteral("hx-pxy-v")), QString());
        QCOMPARE(versionFromTag(QStringLiteral("v1.2.0"), QStringLiteral("v")), QStringLiteral("v1.2.0"));
    }

    void sums() {
        const QByteArray text = QByteArray(64, 'A') + "  App-1.0.0.AppImage\n" + QByteArray(64, 'b') +
                                " *SHA256SUMS.sig\nnot a line\n";
        const auto m = parseSha256Sums(text);
        QCOMPARE(m.size(), 2);
        QCOMPARE(m.value(QStringLiteral("App-1.0.0.AppImage")), QByteArray(64, 'a'));
    }

    void assetNames() {
        QCOMPARE(assetName(QStringLiteral("HXLoLi_Studio-{version}-{arch}.AppImage"), QStringLiteral("1.2.0")),
                 QStringLiteral("HXLoLi_Studio-1.2.0-%1.AppImage").arg(releaseArch()));
        QCOMPARE(targetFileName(QStringLiteral("HXLoLi_Studio-1.0.0-x86_64.AppImage"), QStringLiteral("1.0.0"),
                                QStringLiteral("1.2.0")),
                 QStringLiteral("HXLoLi_Studio-1.2.0-x86_64.AppImage"));
        QCOMPARE(targetFileName(QStringLiteral("studio.AppImage"), QStringLiteral("1.0.0"), QStringLiteral("1.2.0")),
                 QStringLiteral("studio.AppImage"));
    }

    void monotoneTangentsDoNotOvershoot() {
        const QList<qreal> xs{0, 1, 2, 3, 4}, ys{0, 0, 5, 10, 10};
        const auto m = hxui::Sparkline::monotoneTangents(xs, ys);
        QCOMPARE(m.size(), 5);
        QCOMPARE(m[1], 0.0); // flat before the rise: no dip below 0
        QCOMPARE(m[3], 0.0); // flat after: no bump above 10
        QCOMPARE(m[2], 5.0); // steady rise keeps its slope
        // a peak gets a flat tangent, so the curve does not overshoot it
        QCOMPARE(hxui::Sparkline::monotoneTangents(xs, {0, 4, 8, 4, 0})[2], 0.0);
    }
    void finiteRunsSplitAtGaps() {
        using Runs = QList<QPair<qsizetype, qsizetype>>;
        const qreal gap = qQNaN();
        QCOMPARE(hxui::Sparkline::finiteRuns({1, 2, 3}), (Runs{{0, 3}}));
        QCOMPARE(hxui::Sparkline::finiteRuns({gap, 1, 2, gap, gap, 3, gap}), (Runs{{1, 3}, {5, 6}}));
        QCOMPARE(hxui::Sparkline::finiteRuns({gap, gap}), Runs{});
        QCOMPARE(hxui::Sparkline::finiteRuns({}), Runs{});
    }
};

QTEST_MAIN(TestUtil)
#include "tst_util.moc"
