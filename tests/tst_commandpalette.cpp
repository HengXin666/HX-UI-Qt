// CommandPalette and its matcher: HxFuzzy scoring (contiguous > word starts > scattered, no match, CJK), grouped
// ranking, and the palette itself in a window: filtering as you type, Down / Enter runs the right action, a
// disabled item does not run, Esc closes.
#include <HxUi/HxUi.h>
#include <fuzzy.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

using hxui::HxFuzzy;

class TestCommandPalette : public QObject {
    Q_OBJECT
private slots:
    void scoring() {
        QCOMPARE(HxFuzzy::match(QStringLiteral("xyz"), QStringLiteral("Toggle theme")), -1);
        QCOMPARE(HxFuzzy::match(QString(), QStringLiteral("anything")), 0);
        const int prefix = HxFuzzy::match(QStringLiteral("tog"), QStringLiteral("Toggle theme"));
        const int inner = HxFuzzy::match(QStringLiteral("the"), QStringLiteral("Toggle theme"));
        const int scattered = HxFuzzy::match(QStringLiteral("tgth"), QStringLiteral("Toggle theme"));
        QVERIFY(prefix > inner);
        QVERIFY(inner > scattered);
        QVERIFY(scattered > 0);
        // word starts beat the same letters mid-word
        QVERIFY(HxFuzzy::match(QStringLiteral("ts"), QStringLiteral("toggle sidebar"))
                > HxFuzzy::match(QStringLiteral("ts"), QStringLiteral("nightstand")));
        QList<int> pos;
        QVERIFY(HxFuzzy::match(QStringLiteral("tt"), QStringLiteral("Toggle theme"), &pos) > 0);
        QCOMPARE(pos, (QList<int>{0, 7}));
        QVERIFY(HxFuzzy::match(QStringLiteral("主题"), QStringLiteral("切换主题")) > 0);
        QVERIFY(HxFuzzy::match(QStringLiteral("切主"), QStringLiteral("切换主题")) > 0);
    }

    void ranking() {
        const QVariantList items{
            QVariantMap{{"title", "按钮"}, {"group", "页面"}, {"keywords", "button"}},
            QVariantMap{{"title", "外观"}, {"group", "页面"}, {"keywords", "theme appearance"}},
            QVariantMap{{"title", "Toggle theme"}, {"group", "命令"}},
            QVariantMap{{"title", "Sidebar"}, {"group", "命令"}},
        };
        const QStringList fields{"title", "keywords", "group"};
        QCOMPARE(HxFuzzy::rank(items, QString(), fields, "group").size(), 4);
        const QVariantList r = HxFuzzy::rank(items, QStringLiteral("theme"), fields, "group");
        QCOMPARE(r.size(), 2);
        // the title hit ranks above the keyword hit, and its group comes first
        QCOMPARE(r.at(0).toMap().value("title").toString(), QStringLiteral("Toggle theme"));
        QCOMPARE(r.at(0).toMap().value("matches").toList().size(), 5);
        QCOMPARE(r.at(1).toMap().value("title").toString(), QStringLiteral("外观"));
        // every word must match
        QCOMPARE(HxFuzzy::rank(items, QStringLiteral("toggle side"), fields).size(), 0);
        QCOMPARE(HxFuzzy::rank(items, QStringLiteral("页面 but"), fields).size(), 1);
    }

    void palette() {
        QQmlEngine engine;
        QQmlComponent c(&engine);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 800; height: 600; visible: true
                property string ran: ""
                property alias palette: p
                CommandPalette {
                    id: p
                    model: [
                        { group: "页面", title: "按钮", keywords: "button", action: () => ran = "button" },
                        { group: "页面", title: "外观", keywords: "theme", action: () => ran = "appearance" },
                        { group: "命令", title: "切换主题", keywords: "theme", action: () => ran = "toggle" },
                        { group: "命令", title: "重置主题", keywords: "reset theme", enabled: false, action: () => ran = "reset" }
                    ]
                }
            })",
                  QUrl());
        QScopedPointer<QObject> root(c.create());
        QVERIFY2(root, qPrintable(c.errorString()));
        auto *win = qobject_cast<QQuickWindow *>(root.get());
        QVERIFY(QTest::qWaitForWindowExposed(win));
        QObject *p = root->property("palette").value<QObject *>();
        QVERIFY(p);

        QMetaObject::invokeMethod(p, "open", Q_ARG(QVariant, QString()));
        QTRY_VERIFY(p->property("opened").toBool());
        QCOMPARE(p->property("results").toList().size(), 4);

        for (const char ch : {'t', 'h', 'e', 'm', 'e'})
            QTest::keyClick(win, ch);
        QCOMPARE(p->property("query").toString(), QStringLiteral("theme"));
        QVariantList r = p->property("results").toList();
        QCOMPARE(r.size(), 3);
        QCOMPARE(p->property("currentIndex").toInt(), 0);

        // Enter runs the first match; the palette closes
        const QString first = r.at(0).toMap().value("title").toString();
        QTest::keyClick(win, Qt::Key_Return);
        QTRY_VERIFY(!p->property("visible").toBool());
        QCOMPARE(root->property("ran").toString(), first == QStringLiteral("外观") ? QStringLiteral("appearance") : QStringLiteral("toggle"));

        // a disabled item is shown but never selected or run; the palette stays open
        root->setProperty("ran", QString());
        QMetaObject::invokeMethod(p, "open", Q_ARG(QVariant, QStringLiteral("重置")));
        QTRY_VERIFY(p->property("opened").toBool());
        QCOMPARE(p->property("results").toList().size(), 1);
        QTest::keyClick(win, Qt::Key_Return);
        QCOMPARE(root->property("ran").toString(), QString());
        QVERIFY(p->property("visible").toBool());
        QMetaObject::invokeMethod(p, "trigger", Q_ARG(QVariant, 0));
        QCOMPARE(root->property("ran").toString(), QString());
        QTest::keyClick(win, Qt::Key_Escape);
        QTRY_VERIFY(!p->property("visible").toBool());

        QMetaObject::invokeMethod(p, "open", Q_ARG(QVariant, QString()));
        QTRY_VERIFY(p->property("opened").toBool());
        QTest::keyClick(win, Qt::Key_Down);
        QTest::keyClick(win, Qt::Key_Down);
        QCOMPARE(p->property("currentIndex").toInt(), 2);
        QTest::keyClick(win, Qt::Key_Down); // skips the disabled last row and wraps to the first
        QCOMPARE(p->property("currentIndex").toInt(), 0);
        QTest::keyClick(win, Qt::Key_Up); // wraps backwards past it too
        QCOMPARE(p->property("currentIndex").toInt(), 2);
        QTest::keyClick(win, Qt::Key_Home); // ignored by the list, no crash
        QTest::keyClick(win, Qt::Key_Escape);
        QTRY_VERIFY(!p->property("visible").toBool());
    }
};

QTEST_MAIN(TestCommandPalette)
#include "tst_commandpalette.moc"
