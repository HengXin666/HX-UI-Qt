// The gallery's input method: on Wayland Qt's own text-input comes first, the requested module (fcitx) is
// the fallback, X11 is never chosen (gallery/imenv.h)
#include <QtTest>

#include "imenv.h"

using namespace hxgallery;

class TstImEnv : public QObject {
    Q_OBJECT
    static QString valueOf(const ImEnvDecision &d, const QByteArray &name, bool *found = nullptr) {
        for (const auto &[n, v] : d.set)
            if (n == name) {
                if (found) *found = true;
                return v;
            }
        if (found) *found = false;
        return {};
    }
    static ImEnvInput plasma(int qt) {
        ImEnvInput in;
        in.waylandDisplay = QStringLiteral("wayland-0");
        in.sessionType = QStringLiteral("wayland");
        in.imModule = QStringLiteral("fcitx");
        in.qtVersion = qt;
        return in;
    }
private slots:
    void ownersSessionQt610() {
        // the owner's Plasma: QT_IM_MODULE=fcitx, no fcitx plugin in the AppImage
        const ImEnvDecision d = decideImEnvironment(plasma(QT_VERSION_CHECK(6, 10, 1)));
        QVERIFY(d.wayland);
        QCOMPARE(d.mode, QStringLiteral("wayland;fcitx"));
        QCOMPARE(valueOf(d, "QT_IM_MODULES"), QStringLiteral("wayland;fcitx"));
        QCOMPARE(valueOf(d, "QT_QPA_PLATFORM"), QStringLiteral("wayland"));
        bool touched = true;
        valueOf(d, "QT_IM_MODULE", &touched);
        QVERIFY(!touched); // the fallback still reads it
    }
    void xcbIsNeverChosenOnWayland() {
        ImEnvInput in = plasma(QT_VERSION_CHECK(6, 10, 0));
        in.qpaPlatform = QStringLiteral("xcb");
        const ImEnvDecision d = decideImEnvironment(in);
        QVERIFY(d.wayland);
        QCOMPARE(valueOf(d, "QT_QPA_PLATFORM"), QStringLiteral("wayland"));
    }
    void explicitWaylandPlatformKept() {
        ImEnvInput in = plasma(QT_VERSION_CHECK(6, 8, 0));
        in.qpaPlatform = QStringLiteral("wayland");
        const ImEnvDecision d = decideImEnvironment(in);
        bool touched = true;
        valueOf(d, "QT_QPA_PLATFORM", &touched);
        QVERIFY(!touched);
        QCOMPARE(d.mode, QStringLiteral("wayland;fcitx"));
    }
    void noImModuleMeansWaylandOnly() {
        ImEnvInput in = plasma(QT_VERSION_CHECK(6, 8, 0));
        in.imModule.clear();
        QCOMPARE(decideImEnvironment(in).mode, QStringLiteral("wayland"));
    }
    void existingListWithWaylandRespected() {
        ImEnvInput in = plasma(QT_VERSION_CHECK(6, 9, 0));
        in.imModules = QStringLiteral("fcitx;wayland");
        const ImEnvDecision d = decideImEnvironment(in);
        QCOMPARE(d.mode, QStringLiteral("fcitx;wayland"));
        QVERIFY(d.set.size() == 1); // only the platform
    }
    void existingListWithoutWaylandGetsItFirst() {
        ImEnvInput in = plasma(QT_VERSION_CHECK(6, 9, 0));
        in.imModules = QStringLiteral("ibus");
        QCOMPARE(decideImEnvironment(in).mode, QStringLiteral("wayland;ibus;fcitx"));
    }
    void oldQtWithoutPluginDropsModule() {
        const ImEnvDecision d = decideImEnvironment(plasma(QT_VERSION_CHECK(6, 6, 0)));
        QCOMPARE(d.mode, QStringLiteral("wayland"));
        bool touched = false;
        const QString v = valueOf(d, "QT_IM_MODULE", &touched);
        QVERIFY(touched);
        QVERIFY(v.isNull()); // unset: Qt's wayland plugin then uses text-input
    }
    void oldQtWithPluginKeepsIt() {
        ImEnvInput in = plasma(QT_VERSION_CHECK(6, 5, 3));
        in.requestedPluginPresent = true;
        const ImEnvDecision d = decideImEnvironment(in);
        QCOMPARE(d.mode, QStringLiteral("fcitx"));
        QCOMPARE(d.set.size(), 1);
    }
    void offscreenUntouched() {
        ImEnvInput in = plasma(QT_VERSION_CHECK(6, 10, 0));
        in.qpaPlatform = QStringLiteral("offscreen");
        const ImEnvDecision d = decideImEnvironment(in);
        QVERIFY(!d.wayland);
        QVERIFY(d.set.isEmpty());
    }
    void noDisplayUntouched() {
        ImEnvInput in;
        in.imModule = QStringLiteral("fcitx");
        in.qtVersion = QT_VERSION_CHECK(6, 10, 0);
        QVERIFY(decideImEnvironment(in).set.isEmpty());
    }
};

QTEST_GUILESS_MAIN(TstImEnv)
#include "tst_imenv.moc"
