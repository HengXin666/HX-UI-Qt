// Ripple on every clickable control. walk(): each QML type of the module is created bare in a window; every
// AbstractButton in it, and every MouseArea / TapHandler parent that shows a pointing-hand cursor, must have a
// Ripple (objectName "ripple") in its subtree (a MouseArea's: its parent's subtree). Types that cannot be created
// bare are checked in source: a file with a click surface names a Ripple. Exemptions are listed with a reason.
// reducedMotion(): a press still inks under reduced motion. frames(): a wide Button at the window's scale
// (QT_SCALE_FACTOR 1.6), pressed off-centre, grabbed at three manually driven animation times: the ink disc grows
// from the press point (HXUI_FRAMES_DIR saves the frames).
#include <HxUi/HxUi.h>

#include <QAnimationDriver>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QImage>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QRegularExpression>
#include <QTest>
#include <functional>

// components with a click surface that carries no ripple on purpose
// (a key matches the created type or the component the click surface sits in, e.g. SeekBar inside PlayerBar)
static const QHash<QString, QString> kExempt = {
    {"ColorPicker", "2D saturation / hue drag surface: the marker follows the press"},
    {"SeekBar", "scrubber: the knob follows the press (also inside MediaControlBar, PlayerBar)"},
};

class ManualDriver : public QAnimationDriver {
public:
    qint64 t = 0;
    qint64 elapsed() const override { return t; }
    void step(int ms) { t += ms; advance(); }
};

class TestRipple : public QObject {
    Q_OBJECT
    QQmlEngine engine_;

    static QStringList types() {
        QStringList out;
        QDirIterator it(QStringLiteral(HXUI_QML_DIR), {QStringLiteral("*.qml")});
        while (it.hasNext())
            out << QFileInfo(it.next()).baseName();
        out.sort();
        return out;
    }
    static bool hasRipple(QQuickItem *root) {
        if (!root)
            return false;
        if (root->objectName() == QLatin1String("ripple"))
            return true;
        for (QQuickItem *c : root->childItems())
            if (hasRipple(c))
                return true;
        return false;
    }

private slots:
    void walk() {
        QStringList missing, bare;
        int checked = 0;
        for (const QString &t : types()) {
            if (t == QLatin1String("Ripple") || (kExempt.contains(t) && !qEnvironmentVariableIsSet("HXUI_NO_EXEMPT")))
                continue;
            QQmlComponent c(&engine_);
            c.setData(QStringLiteral("import QtQuick\nimport HxUi\nWindow { width: 600; height: 400; %1 { } }").arg(t).toUtf8(), QUrl());
            QScopedPointer<QObject> o(c.isReady() ? c.create() : nullptr);
            if (!o) { // check the source instead
                QFile f(QStringLiteral(HXUI_QML_DIR "/%1.qml").arg(t));
                f.open(QIODevice::ReadOnly);
                const QString src = QString::fromUtf8(f.readAll());
                const bool click = src.contains(QRegularExpression(QStringLiteral("AbstractButton \\{|PointingHandCursor")));
                if (click && !src.contains(QLatin1String("Ripple")))
                    missing << t + QStringLiteral(" (source)");
                bare << t;
                continue;
            }
            auto *win = qobject_cast<QQuickWindow *>(o.get());
            std::function<void(QQuickItem *)> visit = [&](QQuickItem *it) {
                const QString cls = QString::fromLatin1(it->metaObject()->className());
                bool click = it->inherits("QQuickAbstractButton");
                QQuickItem *scope = it;
                if (!click && it->inherits("QQuickMouseArea") && it->cursor().shape() == Qt::PointingHandCursor) {
                    click = true;
                    scope = it->parentItem();
                }
                const QString owner = QString::fromLatin1(it->parentItem() ? it->parentItem()->metaObject()->className() : "").section(QLatin1Char('_'), 0, 0);
                if (click && kExempt.contains(owner) && !qEnvironmentVariableIsSet("HXUI_NO_EXEMPT"))
                    click = false;
                if (click) {
                    ++checked;
                    if (!hasRipple(scope))
                        missing << t + QStringLiteral(" / ") + cls.section(QLatin1Char('_'), 0, 0) + QStringLiteral(" in ")
                                       + QString::fromLatin1(it->parentItem() ? it->parentItem()->metaObject()->className() : "-").section(QLatin1Char('_'), 0, 0);
                }
                for (QQuickItem *ch : it->childItems())
                    visit(ch);
            };
            visit(win->contentItem());
        }
        qInfo("clickables checked live: %d; checked in source (not creatable bare): %s", checked, qPrintable(bare.join(QLatin1String(", "))));
        qInfo("exempt: %s", qPrintable(QStringList(kExempt.keys()).join(QLatin1String(", "))));
        missing.removeDuplicates();
        QVERIFY2(missing.isEmpty(), qPrintable(missing.join(QLatin1String("; "))));
    }

    void reducedMotion() {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nWindow { width: 300; height: 100; visible: true; property var th: Theme\n"
                  "Button { objectName: 'b'; text: 'press'; width: 200 } }",
                  QUrl());
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        QObject *th = o->property("th").value<QObject *>();
        const QVariant was = th->property("reducedMotion");
        th->setProperty("reducedMotion", true);
        auto *win = qobject_cast<QQuickWindow *>(o.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        auto *b = o->findChild<QQuickItem *>("b");
        QQuickItem *rip = b->findChild<QQuickItem *>("ripple");
        QVERIFY(rip);
        QTest::mousePress(win, Qt::LeftButton, {}, b->mapToScene(QPointF(30, 10)).toPoint());
        QTRY_COMPARE(rip->property("waves").toInt(), 1);
        QTest::mouseRelease(win, Qt::LeftButton, {}, b->mapToScene(QPointF(30, 10)).toPoint());
        th->setProperty("reducedMotion", was);
    }

    void frames() {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nWindow { width: 420; height: 90; visible: true; color: Theme.background\n"
                  "Button { objectName: 'b'; x: 20; y: 24; width: 380; text: '保存设置 Save'; iconName: 'check' } }",
                  QUrl());
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        auto *win = qobject_cast<QQuickWindow *>(o.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        QTest::qWait(300); // let hover / intro animations settle before taking over the clock
        auto *b = o->findChild<QQuickItem *>("b");
        QQuickItem *rip = b->findChild<QQuickItem *>("ripple");
        QVERIFY(rip);
        ManualDriver drv;
        drv.install();
        const QPoint at = b->mapToScene(QPointF(70, b->height() * 0.35)).toPoint(); // off-centre, left
        QTest::mousePress(win, Qt::LeftButton, {}, at);
        QCOMPARE(rip->property("waves").toInt(), 1);
        QQuickItem *layer = rip->childItems().first();
        const QString dir = qEnvironmentVariable("HXUI_FRAMES_DIR");
        if (!dir.isEmpty())
            QDir().mkpath(dir);
        double last = -1;
        int i = 0, now = 0;
        const QList<int> times = {60, 130, 240};
        for (int ms : times) {
            for (; now < ms; now += 10) { // 10 ms ticks, as frames would
                drv.step(10);
                QCoreApplication::processEvents();
            }
            QQuickItem *w = layer->childItems().first();
            const double r = w->property("rippleRadius").toDouble(), a = w->property("alpha").toDouble();
            if (qEnvironmentVariableIsSet("HXUI_RIPPLE_DEBUG")) {
                for (QQuickItem *a = w; a; a = a->parentItem())
                    qInfo("  %s vis %d op %.2f %gx%g at %g,%g z %g clip %d", a->metaObject()->className(), a->isVisible(), a->opacity(), a->width(), a->height(), a->x(), a->y(), a->z(), a->clip());
            }
            qInfo("t=%d ms: radius %.1f px, ink alpha %.3f, centre %.0f,%.0f", ms, r, a,
                  w->property("center").toPointF().x(), w->property("center").toPointF().y());
            QVERIFY(r > last);
            last = r;
            QCOMPARE(w->width(), rip->width()); // the wave covers the control (it once came out 0 x 0)
            const QImage img = win->grabWindow();
            if (!dir.isEmpty())
                img.save(QStringLiteral("%1/ripple-%2ms.png").arg(dir).arg(ms, 3, 10, QLatin1Char('0')));
            if (i == 0) { // inked at the press point, not yet at the far end of the button
                const double dpr = win->effectiveDevicePixelRatio();
                const QPoint in = (QPointF(at) * dpr).toPoint();
                const QPoint out = (b->mapToScene(QPointF(b->width() - 6, b->height() / 2)) * dpr).toPoint();
                const int di = qGray(img.pixel(in)), dout = qGray(img.pixel(out));
                qInfo("  grey at press %d, at far end %d", di, dout);
                QVERIFY(std::abs(di - dout) >= 6);
            }
            ++i;
        }
        QVERIFY(qAbs(layer->childItems().first()->property("alpha").toDouble() - 0.16) < 0.03);
        QTest::mouseRelease(win, Qt::LeftButton, {}, at);
        drv.uninstall();
    }
};

QTEST_MAIN(TestRipple)
#include "tst_ripple.moc"
