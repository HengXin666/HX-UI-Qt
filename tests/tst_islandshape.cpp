// IslandShape on SpringValue: one critically damped spring for width, height and radius. Grows with no overshoot
// and no jump, settles, keeps its speed when the target turns round mid-morph, moves width and height as one
// stage, and lands at once under reduced motion or animated: false.
#include <HxUi/HxUi.h>
#include <spring.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

using namespace hxui;

class TestIslandShape : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickItem *shape_ = nullptr;
    QList<QPair<qreal, qreal>> samples_; // (width, height) per animation tick

    void retarget(qreal w, qreal h) {
        shape_->setProperty("targetWidth", w);
        shape_->setProperty("targetHeight", h);
    }
    bool settle() { return QTest::qWaitFor([&] { return !shape_->property("morphing").toBool(); }, 3000); }

private slots:
    void stepFromRestReachesOnePercentAtSettleTimeWithoutOvershoot() {
        const double omega = spring::omegaFor(400);
        spring::State s{-300, 0};
        double prev = s.offset;
        for (int ms = 1; ms <= 400; ++ms) {
            const spring::State n = spring::advance({-300, 0}, omega, ms / 1000.0);
            QVERIFY2(n.offset <= 0, "crossed the target");
            QVERIFY(n.offset >= prev); // closes monotonically
            prev = n.offset;
            s = n;
        }
        QVERIFY(std::abs(s.offset) <= 3.0 + 1e-9); // 1 % of 300 at the settle time
        QVERIFY(std::abs(s.offset) > 2.9);
    }

    void advanceComposes() { // a move split at any tick is the same move: retargeting to the same target is a no-op
        const double omega = spring::omegaFor(400);
        const spring::State a = spring::advance(spring::advance({-200, 900}, omega, 0.07), omega, 0.11);
        const spring::State b = spring::advance({-200, 900}, omega, 0.18);
        QVERIFY(std::abs(a.offset - b.offset) < 1e-9);
        QVERIFY(std::abs(a.velocity - b.velocity) < 1e-9);
    }

    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 600; height: 400; visible: true; color: "white"
                IslandShape { objectName: "shape"; targetWidth: 120; targetHeight: 36; radius: targetHeight / 2 }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QWindow *>(win_.get())));
        shape_ = win_->findChild<QQuickItem *>(QStringLiteral("shape"));
        QVERIFY(shape_);
        QCOMPARE(shape_->width(), 120.0); // the first target is where it starts, not a move from 0
        QCOMPARE(shape_->property("morphing").toBool(), false);
        connect(qobject_cast<QQuickWindow *>(win_.get()), &QQuickWindow::afterAnimating, this,
                [this] { samples_.append({shape_->width(), shape_->height()}); });
    }

    void growsSmoothlyAsOneStage() {
        samples_.clear();
        retarget(420, 222);
        QVERIFY(shape_->property("morphing").toBool());
        QVERIFY(settle());
        QCOMPARE(shape_->width(), 420.0);
        QCOMPARE(shape_->height(), 222.0);
        QVERIFY(samples_.size() > 10);
        qreal maxJump = 0, prevW = 120;
        for (const auto &[w, h] : samples_) {
            QVERIFY2(w <= 420 && h <= 222, "overshoot");
            QVERIFY(w >= prevW);
            maxJump = std::max(maxJump, w - prevW);
            prevW = w;
            // width and height share one spring: the same fraction of their move at every tick (until each comes
            // to rest within a fraction of a pixel and lands)
            if (w < 419 && h < 221)
                QVERIFY2(std::abs((w - 120) / 300 - (h - 36) / 186) < 1e-6, qPrintable(QStringLiteral("%1 %2").arg(w).arg(h)));
        }
        // a 300 px move settling in 400 ms peaks at ω·300/e ≈ 1830 px/s: about 31 px per 16 ms tick, far under
        // what an ease-out of the same length jumps in its first frames
        QVERIFY2(maxJump < 45, qPrintable(QString::number(maxJump)));
    }

    void reversalKeepsMomentum() {
        retarget(120, 36);
        QVERIFY(settle());
        retarget(420, 36);
        QVERIFY(QTest::qWaitFor([&] { return shape_->width() > 250; }, 2000));
        const qreal turnAt = shape_->width();
        samples_.clear();
        retarget(120, 36);
        QVERIFY(QTest::qWaitFor([&] { return samples_.size() >= 3; }, 1000));
        // still moving out for the first frames after the turn, then back
        QVERIFY2(std::max({samples_[0].first, samples_[1].first, samples_[2].first}) > turnAt, "turned round in one frame");
        qreal peak = turnAt, prevW = turnAt, maxJump = 0;
        QVERIFY(settle());
        for (const auto &s : samples_) {
            peak = std::max(peak, s.first);
            maxJump = std::max(maxJump, std::abs(s.first - prevW));
            prevW = s.first;
        }
        QVERIFY(peak < 420);
        QVERIFY2(maxJump < 45, qPrintable(QString::number(maxJump)));
        QCOMPARE(shape_->width(), 120.0);
    }

    void notAnimatedLandsAtOnce() {
        shape_->setProperty("animated", false);
        retarget(300, 100);
        QCOMPARE(shape_->width(), 300.0);
        QCOMPARE(shape_->height(), 100.0);
        QCOMPARE(shape_->property("morphing").toBool(), false);
        shape_->setProperty("animated", true);
        retarget(120, 36);
        QVERIFY(settle());
    }

    void reducedMotionLandsAtOnce() {
        QObject *theme = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        QVERIFY(theme);
        theme->setProperty("reducedMotion", true);
        retarget(360, 80);
        QCOMPARE(shape_->width(), 360.0);
        QCOMPARE(shape_->height(), 80.0);
        QCOMPARE(shape_->property("morphing").toBool(), false);
        theme->setProperty("reducedMotion", false);
    }
};

QTEST_MAIN(TestIslandShape)
#include "tst_islandshape.moc"
