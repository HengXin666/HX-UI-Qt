// Desktop pieces: the tray speed indicator (levels, sizes, hi-dpi, states differ, text) and RoundedImage's
// source handling.
#include <QtTest>

#include <desktop/trayindicator.h>
#include <roundedimage.h>

using hxui::TrayIndicator;

class TstDesktop : public QObject {
    Q_OBJECT
private slots:
    void levelsAreLogScale() {
        QCOMPARE(TrayIndicator::level(0), 0);
        QCOMPARE(TrayIndicator::level(1023), 0);
        QCOMPARE(TrayIndicator::level(1024), 1);
        QCOMPARE(TrayIndicator::level(64 * 1024), 2);
        QCOMPARE(TrayIndicator::level(1024 * 1024), 3);
        QCOMPARE(TrayIndicator::level(10 * 1024 * 1024), 4);
        QCOMPARE(TrayIndicator::level(1e12), 4);
        QCOMPARE(TrayIndicator::level(-5), 0);
    }

    void rendersAtSizeAndDpr() {
        const QImage one = TrayIndicator::render(1e6, 4e7, TrayIndicator::Busy, 22);
        QCOMPARE(one.size(), QSize(22, 22));
        const QImage two = TrayIndicator::render(1e6, 4e7, TrayIndicator::Busy, 22, 2.0);
        QCOMPARE(two.size(), QSize(44, 44));
        QCOMPARE(two.devicePixelRatio(), 2.0);
        QVERIFY(!TrayIndicator::icon(0, 0, TrayIndicator::Idle).availableSizes().isEmpty());
    }

    void statesLookDifferent() {
        const QImage busy = TrayIndicator::render(5e6, 5e6, TrayIndicator::Busy, 24);
        const QImage idle = TrayIndicator::render(5e6, 5e6, TrayIndicator::Idle, 24);
        const QImage slow = TrayIndicator::render(5e6, 5e6, TrayIndicator::Slow, 24);
        const QImage off = TrayIndicator::render(0, 0, TrayIndicator::Offline, 24);
        QVERIFY(busy != idle);
        QVERIFY(busy != slow);
        QVERIFY(idle != off);
        // more traffic lights more segments: more opaque pixels
        auto ink = [](const QImage &img) {
            qint64 sum = 0;
            for (int y = 0; y < img.height(); ++y)
                for (int x = 0; x < img.width(); ++x)
                    sum += qAlpha(img.pixel(x, y));
            return sum;
        };
        QVERIFY(ink(TrayIndicator::render(2e7, 2e7, TrayIndicator::Busy, 22)) > ink(TrayIndicator::render(2e3, 2e3, TrayIndicator::Busy, 22)));
        TrayIndicator::Style light;
        light.darkPanel = false;
        QVERIFY(TrayIndicator::render(5e6, 5e6, TrayIndicator::Busy, 24, 1.0, light) != busy);
    }

    void textForTooltip() {
        QCOMPARE(TrayIndicator::rateText(0), QStringLiteral("0 B/s"));
        QCOMPARE(TrayIndicator::rateText(1536), QStringLiteral("1.5 KB/s"));
        QCOMPARE(TrayIndicator::rateText(8.4 * 1024 * 1024), QStringLiteral("8.4 MB/s"));
        QCOMPARE(TrayIndicator::tooltip(1024, 2048, TrayIndicator::Busy), QStringLiteral("↑ 1.0 KB/s   ↓ 2.0 KB/s"));
        QCOMPARE(TrayIndicator::tooltip(1, 1, TrayIndicator::Offline), QStringLiteral("离线"));
        QCOMPARE(TrayIndicator::stateFromString(QStringLiteral("slow")), TrayIndicator::Slow);
    }

    void roundedImagePaths() {
        using hxui::RoundedImage;
        QCOMPARE(RoundedImage::localPath(QUrl(QStringLiteral("qrc:/icons/a.png"))), QStringLiteral(":/icons/a.png"));
        QCOMPARE(RoundedImage::localPath(QUrl::fromLocalFile(QStringLiteral("/tmp/a.png"))), QStringLiteral("/tmp/a.png"));
        QVERIFY(RoundedImage::localPath(QUrl(QStringLiteral("https://x/a.png"))).isEmpty());
        RoundedImage img;
        QSignalSpy ready(&img, &RoundedImage::readyChanged);
        QTemporaryDir dir;
        QImage px(8, 8, QImage::Format_ARGB32);
        px.fill(Qt::red);
        const QString file = dir.filePath(QStringLiteral("a.png"));
        QVERIFY(px.save(file));
        img.setSource(QUrl::fromLocalFile(file));
        QVERIFY(img.ready());
        QCOMPARE(ready.count(), 1);
        img.setSource(QUrl(QStringLiteral("file:///nope.png")));
        QVERIFY(!img.ready());
    }
};

QTEST_MAIN(TstDesktop)
#include "tst_desktop.moc"
