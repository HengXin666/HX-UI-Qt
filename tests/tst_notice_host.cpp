// NoticeHost + NoticeStack + NoticeWindow on the offscreen platform with two screens (tst_notice_host.json):
// the window appears on the cursor's screen in its top-right corner, does not jump while up, a card button resolves
// once (a late island answer is ignored), deferred notices draw no card and no window, keyboard flags.
#include <HxUi/HxUi.h>
#include <notice/notice_handoff.h>
#include <notice/notice_host.h>

#include <QCursor>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QScreen>
#include <QSignalSpy>
#include <QTest>

using namespace hxui;

class TestNoticeHost : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> root_;
    NoticeHost *host_ = nullptr;
    ScriptedHandoff *island_ = nullptr;
    QQuickWindow *window_ = nullptr;

    static void collect(QQuickItem *item, const QString &text, QList<QQuickItem *> &out) {
        if (item->inherits("QQuickAbstractButton") && item->property("text").toString() == text && item->isVisible())
            out << item;
        for (QQuickItem *c : item->childItems())
            collect(c, text, out);
    }
    QList<QQuickItem *> buttons(const QString &text) const {
        QList<QQuickItem *> out;
        collect(window_->contentItem(), text, out);
        return out;
    }
    static QVariantMap approval(const QString &key) {
        return {{QStringLiteral("key"), key},
                {QStringLiteral("title"), QStringLiteral("需要授权")},
                {QStringLiteral("text"), QStringLiteral("pacman -Syu")},
                {QStringLiteral("actions"), QVariantList{QVariantMap{{QStringLiteral("id"), QStringLiteral("allow")},
                                                                     {QStringLiteral("label"), QStringLiteral("允许")},
                                                                     {QStringLiteral("style"), QStringLiteral("primary")}}}}};
    }

private slots:
    void initTestCase() {
        engine_.singletonInstance<QObject *>("HxUi", "Theme")->setProperty("reducedMotion", true);
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            QtObject { id: root // a Window declared inside an Item would become that item's child window
                property ScriptedHandoff island: ScriptedHandoff { available: false }
                property NoticeHost host: NoticeHost { handoff: root.island; handoffTimeout: 60 }
                property NoticeWindow window: NoticeWindow { host: root.host }
            })",
                  QUrl());
        root_.reset(c.create());
        QVERIFY2(root_, qPrintable(c.errorString()));
        host_ = qobject_cast<NoticeHost *>(root_->property("host").value<QObject *>());
        island_ = qobject_cast<ScriptedHandoff *>(root_->property("island").value<QObject *>());
        window_ = qobject_cast<QQuickWindow *>(root_->property("window").value<QObject *>());
        QVERIFY(host_ && island_ && window_);
        QCOMPARE(host_->window(), window_);
        QVERIFY(!window_->isVisible());
    }

    void appearsOnTheCursorScreenTopRight() {
        const auto screens = QGuiApplication::screens();
        if (screens.size() < 2)
            QSKIP("needs the two-screen offscreen config");
        QCursor::setPos(screens.at(1)->geometry().center()); // the user works on the second screen
        host_->post(approval("a"));
        QVERIFY(host_->windowWanted());
        QTRY_VERIFY(window_->isVisible());
        QCOMPARE(window_->screen(), screens.at(1));
        const QRect g = screens.at(1)->availableGeometry();
        QTRY_COMPARE(window_->x() + window_->width(), g.x() + g.width() - host_->margin());
        QCOMPARE(window_->y(), g.y() + host_->margin());
        QCOMPARE(host_->screenName(), screens.at(1)->name());
        QCOMPARE(host_->maxHeight(), g.height() - 2 * host_->margin());

        // the cursor moves to the other screen while the stack is up: it stays put
        QCursor::setPos(screens.at(0)->geometry().center());
        host_->post(approval("b"));
        QCOMPARE(window_->screen(), screens.at(1));
        QTRY_COMPARE(buttons(QStringLiteral("允许")).size(), 2);
        host_->withdraw("a");
        host_->withdraw("b");
        QTRY_VERIFY(!window_->isVisible());

        // shown again later: a fresh choice
        host_->post(approval("c"));
        QTRY_VERIFY(window_->isVisible());
        QCOMPARE(window_->screen(), screens.at(0));
        host_->withdraw("c");
        QTRY_VERIFY(!window_->isVisible());
    }

    void cardButtonResolvesOnce() {
        QSignalSpy resolved(host_, &NoticeHost::resolved);
        island_->setAvailable(true);
        island_->setProperty("autoAccept", false);
        host_->post(approval("x"));
        QCOMPARE(host_->stateOf("x"), QStringLiteral("offered"));
        QVERIFY(!host_->windowWanted());
        QTRY_COMPARE_WITH_TIMEOUT(host_->stateOf("x"), QStringLiteral("shown"), 1000); // island silent > 60 ms
        QTRY_VERIFY(window_->isVisible());
        QTRY_COMPARE(buttons(QStringLiteral("允许")).size(), 1);
        QMetaObject::invokeMethod(buttons(QStringLiteral("允许")).first(), "clicked");
        island_->answer("x", "deny");
        QCOMPARE(resolved.count(), 1);
        QCOMPARE(resolved.at(0).at(1).toString(), QStringLiteral("allow"));
        QTRY_VERIFY(!window_->isVisible());
        QVERIFY(island_->offered().isEmpty());
    }

    void deferredDrawsNothing() {
        island_->setAvailable(true);
        island_->setProperty("autoAccept", true);
        host_->post(approval("d"));
        QCOMPARE(host_->stateOf("d"), QStringLiteral("deferred"));
        QVERIFY(!host_->windowWanted());
        QTest::qWait(100);
        QVERIFY(!window_->isVisible());
        island_->open("d"); // "open" from the island
        QTRY_VERIFY(window_->isVisible());
        island_->setAvailable(false);
        host_->withdraw("d");
        QTRY_VERIFY(!window_->isVisible());
    }

    void keyboardOnlyForPasswordCards() {
        island_->setAvailable(false);
        host_->post(approval("k"));
        QTRY_VERIFY(window_->isVisible());
        QVERIFY(!host_->wantsKeyboard());
        if (!host_->layerShell())
            QVERIFY(window_->flags() & Qt::WindowDoesNotAcceptFocus);
        host_->update("k", {{QStringLiteral("keyboard"), true}});
        QVERIFY(host_->wantsKeyboard());
        if (!host_->layerShell())
            QVERIFY(!(window_->flags() & Qt::WindowDoesNotAcceptFocus));
        host_->resolve("k", "cancel");
        QVERIFY(!host_->wantsKeyboard());
        QTRY_VERIFY(!window_->isVisible());
    }

    void previewMatchesTheEngine() {
        const QVariantList screens{
            QVariantMap{{"name", "eDP-1"}, {"x", 0}, {"y", 0}, {"width", 1920}, {"height", 1200},
                        {"availableX", 0}, {"availableY", 50}, {"availableWidth", 1920}, {"availableHeight", 1150}},
            QVariantMap{{"name", "HDMI-A-3"}, {"x", 1920}, {"y", 0}, {"width", 2259}, {"height", 1271},
                        {"availableX", 1920}, {"availableY", 50}, {"availableWidth", 2259}, {"availableHeight", 1221},
                        {"primary", true}}};
        const QVariantMap r = NoticeHost::preview(screens, {{"cursorX", 100}, {"cursorY", 100}},
                                                  {QVariantMap{{"width", 404}, {"height", 200}}}, {});
        QCOMPARE(r.value("screen").toInt(), 0);
        const QVariantMap w = r.value("window").toMap();
        QCOMPARE(w.value("x").toInt(), 1920 - 12 - 404);
        QCOMPARE(w.value("y").toInt(), 62);
    }
};

QTEST_MAIN(TestNoticeHost)
#include "tst_notice_host.moc"
