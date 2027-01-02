// Interaction effects. Ripple: a press spawns a wave at the pointer that grows to the farthest corner, a keyboard
// press starts from the centre, rapid presses stack, the wave fades and is destroyed after release, reduced motion lands on the end state (ink while held),
// spawns none. ThemeTransition: the mode flips at once under a frozen frame, the overlay is gone after the reveal,
// and the reduced motion path cross-fades. With HXUI_FX_FRAMES=<dir> it also writes a frame sequence of the theme
// reveal (reveal-0..5.png, 0-500 ms) and of a button ripple (ripple-0..2.png) for eyeballing the motion.
#include <HxUi/HxUi.h>

#include <QDir>
#include <QElapsedTimer>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>
#include <cmath>

class TestEffects : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QString frames_ = qEnvironmentVariable("HXUI_FX_FRAMES");

    QQuickItem *item(const char *name) { return win_->findChild<QQuickItem *>(QString::fromLatin1(name)); }
    QObject *theme() { return win_->property("theme").value<QObject *>(); }
    QQuickItem *ripple(const char *button) {
        QQuickItem *b = item(button);
        for (QQuickItem *r : b->findChildren<QQuickItem *>())
            if (r->objectName() == QLatin1String("ripple"))
                return r;
        return nullptr;
    }
    static QList<QQuickItem *> waves(QQuickItem *ripple) {
        return ripple->childItems().first()->childItems(); // the layer holds one RippleWave per press
    }
    void shoot(const QString &name) {
        if (!frames_.isEmpty())
            window_->grabWindow().save(QDir(frames_).filePath(name));
    }
    // from script, so Theme's own reducedMotion binding is dropped rather than re-evaluated on the next mode change
    void setReduced(bool on) { QMetaObject::invokeMethod(win_.data(), "setReduced", Q_ARG(QVariant, on)); }

private slots:
    void initTestCase() {
        if (!frames_.isEmpty())
            QDir().mkpath(frames_);
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import QtQuick.Layouts
            import HxUi
            Window {
                width: 640; height: 400; visible: true; color: Theme.background
                property var theme: Theme
                function setReduced(on) { Theme.reducedMotion = on; }
                ColumnLayout {
                    x: 32; y: 32; width: 576; spacing: 16
                    Text { text: "Appearance"; color: Theme.textPrimary; font.pixelSize: Theme.fontTitle; font.weight: Font.DemiBold }
                    RowLayout {
                        spacing: 8
                        Button { objectName: "primary"; variant: "default"; text: "Install update"; implicitWidth: 180 }
                        Button { objectName: "secondary"; text: "Later" }
                        IconButton { iconName: "settings"; tip: "settings" }
                    }
                    SegmentedControl { model: ["Light", "Dark", "System"]; currentIndex: 1 }
                    InsetGroup {
                        Layout.fillWidth: true
                        SettingRow { title: "Launch at login"; ToggleSwitch { checked: true } }
                        SettingRow { divider: true; title: "Show in menu bar"; CheckBox { checked: true } }
                    }
                }
                ThemeTransition { objectName: "fx" }
            }
        )", QUrl(QStringLiteral("qrc:/tst_effects.qml")));
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.data());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        theme()->setProperty("mode", QStringLiteral("dark"));
        setReduced(false);
        QTest::qWait(50);
    }

    void rippleSpawnsAtPointerAndCovers() {
        QQuickItem *b = item("primary");
        QQuickItem *r = ripple("primary");
        QVERIFY(r);
        QCOMPARE(waves(r).size(), 0);
        const QPointF local(20, 10);
        QTest::mousePress(window_, Qt::LeftButton, {}, b->mapToScene(local).toPoint());
        QTRY_COMPARE(waves(r).size(), 1);
        QQuickItem *w = waves(r).first();
        const QPointF c = w->property("center").toPointF();
        const QPointF expect = r->mapFromItem(b, local);
        QVERIFY2(std::abs(c.x() - expect.x()) <= 1 && std::abs(c.y() - expect.y()) <= 1, "wave starts at the pointer");
        const qreal far = std::hypot(r->width() - c.x(), r->height() - c.y());
        QCOMPARE(qRound(w->property("target").toReal()), qRound(far));
        QTest::qWait(10);
        shoot(QStringLiteral("ripple-0.png")); // early: a small disc round the pointer
        QTest::qWait(40);
        shoot(QStringLiteral("ripple-1.png"));
        QTRY_VERIFY(w->property("rippleRadius").toReal() >= far - 1); // it grows to cover the whole control
        shoot(QStringLiteral("ripple-2.png"));
        QVERIFY(w->property("held").toBool());
        QTest::mouseRelease(window_, Qt::LeftButton, {}, b->mapToScene(local).toPoint());
        QVERIFY(!w->property("held").toBool());
        QTRY_COMPARE_WITH_TIMEOUT(waves(r).size(), 0, 2000); // faded and destroyed
    }

    void rapidPressesStack() {
        QQuickItem *b = item("secondary");
        QQuickItem *r = ripple("secondary");
        for (int i = 0; i < 3; ++i)
            QTest::mouseClick(window_, Qt::LeftButton, {}, b->mapToScene(QPointF(8 + 10 * i, 12)).toPoint());
        QVERIFY(waves(r).size() >= 2);
        QTRY_COMPARE_WITH_TIMEOUT(waves(r).size(), 0, 2000);
    }

    void keyboardRipplesFromCentre() {
        QQuickItem *b = item("secondary");
        QQuickItem *r = ripple("secondary");
        b->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyPress(window_, Qt::Key_Space);
        QTRY_COMPARE(waves(r).size(), 1);
        const QPointF c = waves(r).first()->property("center").toPointF();
        QVERIFY(std::abs(c.x() - r->width() / 2) <= 1 && std::abs(c.y() - r->height() / 2) <= 1);
        QTest::keyRelease(window_, Qt::Key_Space);
        QTRY_COMPARE_WITH_TIMEOUT(waves(r).size(), 0, 2000);
    }

    // reduced motion lands on the end state: the press inks the whole control at once (a mis-detected setting
    // must not hide the feedback), and the ink is gone on release
    void reducedMotionRippleLandsOnEnd() {
        setReduced(true);
        QQuickItem *b = item("secondary");
        QQuickItem *r = ripple("secondary");
        QTest::mousePress(window_, Qt::LeftButton, {}, b->mapToScene(QPointF(10, 10)).toPoint());
        QTRY_COMPARE(waves(r).size(), 1);
        QQuickItem *w = waves(r).first();
        QTRY_VERIFY(w->property("rippleRadius").toDouble() >= std::hypot(r->width() - 10, r->height() - 10) - 1);
        QTRY_VERIFY(w->property("alpha").toDouble() > 0.1);
        QTest::mouseRelease(window_, Qt::LeftButton, {}, b->mapToScene(QPointF(10, 10)).toPoint());
        QTRY_COMPARE(waves(r).size(), 0);
        setReduced(false);
    }

    void themeRevealFlipsAndCleansUp() {
        QQuickItem *fx = item("fx");
        QQuickItem *host = window_->contentItem();
        const int kids = host->childItems().size();
        QSignalSpy done(fx, SIGNAL(finished()));
        QVERIFY(QMetaObject::invokeMethod(fx, "toggle", Q_ARG(QVariant, 600), Q_ARG(QVariant, 40)));
        QCOMPARE(theme()->property("mode").toString(), QStringLiteral("light")); // flipped at once, under the still
        QVERIFY(fx->property("running").toBool());
        QCOMPARE(host->childItems().size(), kids + 1); // the cover lies over the content
        QElapsedTimer t;
        t.start();
        for (int i = 0; i < 6; ++i) {
            while (t.elapsed() < i * 100)
                QTest::qWait(5);
            shoot(QStringLiteral("reveal-%1.png").arg(i));
        }
        QTRY_COMPARE_WITH_TIMEOUT(done.size(), 1, 2000);
        QVERIFY(!fx->property("running").toBool());
        QCOMPARE(host->childItems().size(), kids); // overlay removed
    }

    void themeRevealReducedMotionCrossFades() {
        setReduced(true);
        QQuickItem *fx = item("fx");
        QSignalSpy done(fx, SIGNAL(finished()));
        QVERIFY(QMetaObject::invokeMethod(fx, "toggle", Q_ARG(QVariant, QVariant()), Q_ARG(QVariant, QVariant())));
        QCOMPARE(theme()->property("mode").toString(), QStringLiteral("dark"));
        QVERIFY(fx->property("running").toBool());
        QQuickItem *still = nullptr;
        for (QQuickItem *c : fx->findChildren<QQuickItem *>())
            if (QByteArray(c->metaObject()->className()).contains("RevealImage"))
                still = c;
        QVERIFY(still);
        QVERIFY2(still->property("revealRadius").toReal() < 0, "no circle: the whole still fades (Theme.durCrossFade)");
        QVERIFY(still->parentItem()->opacity() <= 1.0);
        QTRY_VERIFY_WITH_TIMEOUT(still->parentItem()->opacity() < 1.0, 1000); // fading, not revealing
        QTRY_COMPARE_WITH_TIMEOUT(done.size(), 1, 1000);
        setReduced(false);
    }
};

QTEST_MAIN(TestEffects)
#include "tst_effects.moc"
