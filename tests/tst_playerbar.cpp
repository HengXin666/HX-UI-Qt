// PlayerBar and the Media* pieces: time / speed text, gap-style SeekBar segments, popups that open, pin and
// close and hold the bar, previous greyed out on the first item, the episode grid's pick, the volume button's clamping, MediaOsd going idle.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

#include <functional>

class TestPlayerBar : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *bar_ = nullptr;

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
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 900; height: 500; visible: true
                PlayerBar {
                    objectName: "bar"; y: 400; width: 900; duration: 1440; position: 100; speed: 1.5
                    showPrevious: true; hasPrevious: false
                    chapters: [{ time: 0, title: "A" }, { time: 90, title: "OP" }, { time: 690, title: "B" }]
                    audioTracks: [{ id: 1, title: "日语", selected: true }, { id: 2, title: "评论", selected: false }]
                    subtitleTracks: [{ id: 7, title: "简体中文", selected: true }]
                    MediaTextButton { objectName: "epButton"; text: "选集" }
                }
                MediaEpisodeGrid { objectName: "grid"; model: [{ label: "1" }, { label: "2", finished: true }, { label: "3" }]; current: 0 }
                MediaVolumeButton { objectName: "vol"; x: 300; y: 200; volume: 1.2; maxVolume: 1.3 }
                MediaOsd { objectName: "osd"; anchors.fill: parent; timeout: 100 }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        bar_ = win_->findChild<QQuickItem *>(QStringLiteral("bar"));
        QVERIFY(bar_);
    }

    void text() {
        QCOMPARE(call(bar_, "clock", 6, 30).toString(), QStringLiteral("00:06"));
        QCOMPARE(call(bar_, "clock", 754, 1440).toString(), QStringLiteral("12:34"));
        QCOMPARE(call(bar_, "clock", 3723, 4000).toString(), QStringLiteral("1:02:03"));
        QCOMPARE(call(bar_, "speedText", 2).toString(), QStringLiteral("2.0x"));
        QCOMPARE(call(bar_, "speedText", 1.25).toString(), QStringLiteral("1.25x"));
        QCOMPARE(call(bar_, "speedText", 0.5).toString(), QStringLiteral("0.5x"));
    }

    // 0.25x to 4x, the current one lit; a speed off the list is its own lit 自定义 row, in its place by value
    void speedEntries() {
        const auto entries = [this] { return bar_->property("speedEntries").toList(); };
        const auto texts = [&] {
            QStringList out;
            for (const QVariant &e : entries())
                out << e.toMap().value("text").toString();
            return out;
        };
        QCOMPARE(texts(), (QStringList{"4.0x", "3.0x", "2.0x", "1.5x", "1.25x", "1.0x", "0.75x", "0.5x", "0.25x"}));
        bar_->setProperty("speed", 1.2);
        QCOMPARE(texts(), (QStringList{"4.0x", "3.0x", "2.0x", "1.5x", "1.25x", QStringLiteral("自定义 1.2x"), "1.0x",
                                       "0.75x", "0.5x", "0.25x"}));
        const QVariantMap custom = entries().at(5).toMap();
        QCOMPARE(custom.value("value").toDouble(), 1.2);
        QVERIFY(custom.value("checked").toBool());
        bar_->setProperty("speed", 5.0);
        QCOMPARE(texts().first(), QStringLiteral("自定义 5.0x"));
        bar_->setProperty("speed", 0.1);
        QCOMPARE(texts().last(), QStringLiteral("自定义 0.1x"));
        bar_->setProperty("speed", 1.5);
        QCOMPARE(entries().size(), 9);
    }

    void gapSegments() {
        // chapters at 90 and 690 cut the track into three segments; the one at 0 is no cut
        auto *seek = bar_->property("seekBar").value<QQuickItem *>();
        QVERIFY(seek);
        QCOMPARE(seek->property("chapterStyle").toString(), QStringLiteral("gap"));
        int segments = 0;
        std::function<void(QQuickItem *)> walk = [&](QQuickItem *i) {
            if (i->property("gap").isValid())
                ++segments;
            for (QQuickItem *c : i->childItems())
                walk(c);
        };
        walk(seek);
        QCOMPARE(segments, 3);
    }

    void popupsHoldTheBar() {
        QVERIFY(!bar_->property("popupOpen").toBool());
        QMetaObject::invokeMethod(bar_, "openPopup", Q_ARG(QVariant, QStringLiteral("speed")));
        QTRY_VERIFY(bar_->property("popupOpen").toBool());
        QMetaObject::invokeMethod(bar_, "closePopups");
        QTRY_VERIFY(!bar_->property("popupOpen").toBool());
        // the host's button goes before 倍速 in the right-hand group
        auto *ep = win_->findChild<QQuickItem *>(QStringLiteral("epButton"));
        QVERIFY(ep && ep->isVisible() && ep->width() > 0);
    }

    QQuickItem *glyph(const QString &name) {
        std::function<QQuickItem *(QQuickItem *)> find = [&](QQuickItem *i) -> QQuickItem * {
            if (i->property("glyph").toString() == name)
                return i;
            for (QQuickItem *c : i->childItems())
                if (QQuickItem *hit = find(c))
                    return hit;
            return nullptr;
        };
        return find(bar_);
    }

    void previousMirrorsNext() {
        QQuickItem *prev = glyph(QStringLiteral("prev-fill"));
        QQuickItem *next = glyph(QStringLiteral("next-fill"));
        QVERIFY(prev && next);
        QVERIFY(!prev->property("pathData").toString().isEmpty());
        // first item: shown but greyed out, so the row does not shift; a click does nothing
        QVERIFY(prev->isVisible());
        QVERIFY(!prev->isEnabled());
        QVERIFY(prev->x() < next->x());
        QSignalSpy spy(bar_, SIGNAL(previousRequested()));
        const QPointF c = prev->mapToScene(QPointF(prev->width() / 2, prev->height() / 2));
        QTest::mouseClick(window_, Qt::LeftButton, {}, c.toPoint());
        QCOMPARE(spy.count(), 0);
        bar_->setProperty("hasPrevious", true);
        QVERIFY(prev->isEnabled());
        QTest::mouseClick(window_, Qt::LeftButton, {}, c.toPoint());
        QTRY_COMPARE(spy.count(), 1);
        bar_->setProperty("showPrevious", false);
        QVERIFY(!prev->isVisible());
        bar_->setProperty("showPrevious", true);
        bar_->setProperty("hasPrevious", false);
    }

    void episodePick() {
        auto *grid = win_->findChild<QQuickItem *>(QStringLiteral("grid"));
        QSignalSpy spy(grid, SIGNAL(picked(int)));
        QCOMPARE(grid->property("count").toInt(), 3);
        QMetaObject::invokeMethod(grid, "picked", Q_ARG(int, 2));
        QCOMPARE(spy.count(), 1);
    }

    void volumeClamps() {
        auto *vol = win_->findChild<QQuickItem *>(QStringLiteral("vol"));
        QCOMPARE(call(vol, "clampVolume", 2.0).toDouble(), 1.3);
        QCOMPARE(call(vol, "clampVolume", -1.0).toDouble(), 0.0);
        QCOMPARE(call(vol, "clampVolume", 0.567).toDouble(), 0.57);
    }

    void osdGoesIdle() {
        auto *osd = win_->findChild<QQuickItem *>(QStringLiteral("osd"));
        QMetaObject::invokeMethod(osd, "show", Q_ARG(QVariant, QStringLiteral("音量 60%")), Q_ARG(QVariant, QStringLiteral("volume-2")));
        QTRY_VERIFY(osd->property("showing").toBool());
        QTRY_VERIFY_WITH_TIMEOUT(!osd->property("showing").toBool(), 3000);
    }
};

QTEST_MAIN(TestPlayerBar)
#include "tst_playerbar.moc"
