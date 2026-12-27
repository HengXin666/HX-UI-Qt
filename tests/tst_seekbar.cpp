// SeekBar and MediaControlBar: keyboard steps, live drag seeking (shown position follows the drag), clamping;
// the control bar's track menus emit trackSelected(kind, id), menuOpen, and the new media icons exist.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

class TestSeekBar : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *seek_ = nullptr;
    QQuickItem *bar_ = nullptr;

    void key(int k, Qt::KeyboardModifiers m = Qt::NoModifier) { QTest::keyClick(window_, Qt::Key(k), m); }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 700; height: 300; visible: true
                SeekBar { objectName: "seek"; x: 0; y: 40; width: 400; duration: 100; position: 50
                          chapters: [{ time: 30, title: "OP" }, 60]; buffered: [{ start: 0, end: 70 }] }
                MediaControlBar {
                    objectName: "bar"; y: 120; width: 700; duration: 1440
                    audioTracks: [{ id: 1, title: "日语", lang: "jpn", selected: true }, { id: 2, title: "评论", selected: false }]
                    subtitleTracks: [{ id: 7, title: "简体中文", lang: "chs", selected: true }]
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        seek_ = win_->findChild<QQuickItem *>(QStringLiteral("seek"));
        bar_ = win_->findChild<QQuickItem *>(QStringLiteral("bar"));
        QVERIFY(seek_ && bar_);
    }

    void keyboardSteps() {
        QSignalSpy spy(seek_, SIGNAL(seekRequested(double)));
        seek_->forceActiveFocus();
        key(Qt::Key_Right);
        key(Qt::Key_Left, Qt::ShiftModifier);
        key(Qt::Key_Home);
        key(Qt::Key_End);
        seek_->setProperty("position", 2.0);
        key(Qt::Key_Left); // clamped at 0
        QCOMPARE(spy.count(), 5);
        const QList<double> want{55, 20, 0, 100, 0};
        for (int i = 0; i < want.size(); ++i)
            QCOMPARE(spy.at(i).at(0).toDouble(), want.at(i));
        seek_->setProperty("position", 50.0);
    }

    void dragSeeksLive() {
        QSignalSpy spy(seek_, SIGNAL(seekRequested(double)));
        const int y = 40 + int(seek_->height() / 2);
        QTest::mousePress(window_, Qt::LeftButton, Qt::NoModifier, QPoint(100, y));
        QVERIFY(seek_->property("pressed").toBool());
        QCOMPARE(spy.last().at(0).toDouble(), 25.0);
        QTest::mouseMove(window_, QPoint(300, y));
        QCOMPARE(spy.last().at(0).toDouble(), 75.0);
        QCOMPARE(seek_->property("shownPosition").toDouble(), 75.0); // the drag, not the stale position
        QTest::mouseMove(window_, QPoint(600, y));
        QCOMPARE(spy.last().at(0).toDouble(), 100.0);
        QTest::mouseRelease(window_, Qt::LeftButton, Qt::NoModifier, QPoint(600, y));
        QVERIFY(!seek_->property("pressed").toBool());
        QCOMPARE(seek_->property("shownPosition").toDouble(), 50.0);
    }

    void trackMenus() {
        QSignalSpy spy(bar_, SIGNAL(trackSelected(QString, QVariant)));
        QMetaObject::invokeMethod(bar_, "openMenu", Q_ARG(QVariant, QStringLiteral("subtitle")));
        QTRY_VERIFY(bar_->property("menuOpen").toBool());
        QStringList texts;
        QObject *off = nullptr, *chs = nullptr;
        for (QObject *o : win_->findChildren<QObject *>()) {
            if (!o->inherits("QQuickMenuItem"))
                continue;
            const QString t = o->property("text").toString();
            texts << t;
            if (t == QString::fromUtf8("关闭字幕"))
                off = o;
            if (t.startsWith(QString::fromUtf8("简体中文")))
                chs = o;
        }
        QVERIFY2(off && chs, qPrintable(texts.join(QLatin1String(" | "))));
        QVERIFY(chs->property("checked").toBool());
        QVERIFY(!off->property("checked").toBool());
        QMetaObject::invokeMethod(off, "triggered");
        QMetaObject::invokeMethod(chs, "triggered");
        QCOMPARE(spy.count(), 2);
        QCOMPARE(spy.at(0).at(0).toString(), QStringLiteral("subtitle"));
        QCOMPARE(spy.at(0).at(1).toInt(), -1);
        QCOMPARE(spy.at(1).at(1).toInt(), 7);
        QVERIFY(texts.contains(QString::fromUtf8("评论"))); // audio menu: title without a language
        QMetaObject::invokeMethod(bar_, "closeMenus");
        QTRY_VERIFY(!bar_->property("menuOpen").toBool());
    }

    void subtitleLoadEntry() {
        QSignalSpy spy(bar_, SIGNAL(subtitleLoadRequested()));
        bar_->setProperty("subtitleTracks", QVariantList());
        bar_->setProperty("subtitleLoadText", QString::fromUtf8("加载字幕…"));
        QMetaObject::invokeMethod(bar_, "openMenu", Q_ARG(QVariant, QStringLiteral("subtitle")));
        QTRY_VERIFY(bar_->property("menuOpen").toBool());
        QObject *load = nullptr;
        for (QObject *o : win_->findChildren<QObject *>())
            if (o->inherits("QQuickMenuItem") && o->property("text").toString() == QString::fromUtf8("加载字幕…"))
                load = o;
        QVERIFY(load);
        QVERIFY(load->property("visible").toBool());
        QMetaObject::invokeMethod(load, "triggered");
        QCOMPARE(spy.count(), 1);
        QMetaObject::invokeMethod(bar_, "closeMenus");
        QTRY_VERIFY(!bar_->property("menuOpen").toBool());
    }

    void mediaIconsBundled() {
        QObject *icons = engine_.singletonInstance<QObject *>("HxUi", "Icons");
        QVERIFY(icons);
        for (const char *name : {"volume-2", "volume-1", "volume-x", "captions", "audio-lines", "expand", "shrink",
                                 "image", "image-off", "zoom-in", "zoom-out"}) {
            QVariant path;
            QMetaObject::invokeMethod(icons, "path", Q_RETURN_ARG(QVariant, path), Q_ARG(QVariant, QString::fromLatin1(name)));
            QVERIFY2(!path.toString().isEmpty(), name);
        }
    }
};

QTEST_MAIN(TestSeekBar)
#include "tst_seekbar.moc"
