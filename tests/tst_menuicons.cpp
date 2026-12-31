// Menu entries with icons that are not Lucide strokes: a freedesktop theme icon (from a small test theme), an
// absolute file path, an image:// url, the Lucide fallback when the theme lacks a name, and the new Lucide names
// (scissors, clipboard-paste, undo-2, redo-2) plus their aliases.
#include <HxUi/HxUi.h>
#include <themeicons.h>

#include <QDir>
#include <QIcon>
#include <QImage>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTemporaryDir>
#include <QTest>

class TestMenuIcons : public QObject {
    Q_OBJECT
    QTemporaryDir themes_;
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QObject *menu_ = nullptr;

    QObject *call(const char *fn, QObject *m, int i) {
        QVariant out;
        QMetaObject::invokeMethod(win_.get(), fn, Q_RETURN_ARG(QVariant, out), Q_ARG(QVariant, QVariant::fromValue(m)),
                                  Q_ARG(QVariant, i));
        return out.value<QObject *>();
    }

private slots:
    void initTestCase() {
        // a one-icon theme: hxtest/16x16/apps/hx-test-app.png
        QVERIFY(themes_.isValid());
        const QString dir = themes_.path() + QStringLiteral("/hxtest");
        QVERIFY(QDir().mkpath(dir + QStringLiteral("/16x16/apps")));
        QFile index(dir + QStringLiteral("/index.theme"));
        QVERIFY(index.open(QIODevice::WriteOnly));
        index.write("[Icon Theme]\nName=hxtest\nDirectories=16x16/apps\n\n[16x16/apps]\nSize=16\nType=Fixed\n");
        index.close();
        QImage red(16, 16, QImage::Format_ARGB32);
        red.fill(Qt::red);
        QVERIFY(red.save(dir + QStringLiteral("/16x16/apps/hx-test-app.png")));
        QVERIFY(red.save(themes_.path() + QStringLiteral("/file-icon.png")));
        QIcon::setThemeSearchPaths({themes_.path()});
        QIcon::setThemeName(QStringLiteral("hxtest"));
        QVERIFY(QIcon::hasThemeIcon(QStringLiteral("hx-test-app")));

        engine_.rootContext()->setContextProperty(QStringLiteral("fileIcon"), themes_.path() + QStringLiteral("/file-icon.png"));
        // (kept out of the QML text below: moc reads a "//" in a raw string as a comment)
        engine_.rootContext()->setContextProperty(QStringLiteral("themeUrl"), QStringLiteral("image://hxui-theme/hx-test-app"));
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                width: 400; height: 300; visible: true
                function menuItem(m, i) { return m.itemAt(i); }
                function subMenu(m, i) { return m.menuAt(i); }
                Menu {
                    objectName: "menu"
                    model: [ { id: "theme", text: "主题图标", themeIcon: "hx-test-app", icon: "app-window" },
                             { id: "missing", text: "主题里没有", themeIcon: "no-such-icon-anywhere", icon: "app-window" },
                             { id: "file", text: "文件", icon: fileIcon },
                             { id: "url", text: "地址", icon: themeUrl },
                             { id: "cut", text: "剪切", icon: "scissors" },
                             { text: "打开方式", themeIcon: "hx-test-app", icon: "layers",
                               children: [ { id: "a", text: "A", themeIcon: "hx-test-app" } ] } ]
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        menu_ = win_->findChild<QObject *>(QStringLiteral("menu"));
        QVERIFY(menu_);
        // a popup opens only in an exposed window (CI runs under xvfb, where that takes a moment)
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QQuickWindow *>(win_.get())));
    }

    void sources() {
        using hxui::ThemeIcons;
        QCOMPARE(ThemeIcons::urlFor(QStringLiteral("/opt/x/x.png")), QStringLiteral("file:///opt/x/x.png"));
        QCOMPARE(ThemeIcons::urlFor(QStringLiteral("image://p/a b")), QStringLiteral("image://p/a b"));
        QCOMPARE(ThemeIcons::urlFor(QStringLiteral("qrc:/i.png")), QStringLiteral("qrc:/i.png"));
        QCOMPARE(ThemeIcons::urlFor(QStringLiteral("org.kde.dolphin")), QStringLiteral("image://hxui-theme/org.kde.dolphin"));
        QCOMPARE(ThemeIcons::urlFor(QString()), QString());
        ThemeIcons icons(nullptr);
        QCOMPARE(icons.source(QStringLiteral("no-such-icon-anywhere")), QString());
        QCOMPARE(icons.source(QStringLiteral("hx-test-app")), QStringLiteral("image://hxui-theme/hx-test-app"));
    }

    void entries() {
        QObject *theme = call("menuItem", menu_, 0);
        QCOMPARE(theme->property("iconSource").toString(), QStringLiteral("image://hxui-theme/hx-test-app"));
        QObject *missing = call("menuItem", menu_, 1);
        QCOMPARE(missing->property("iconSource").toString(), QString());
        QCOMPARE(missing->property("iconName").toString(), QStringLiteral("app-window"));
        QObject *file = call("menuItem", menu_, 2);
        QVERIFY(file->property("iconSource").toString().startsWith(QStringLiteral("file:///")));
        QCOMPARE(file->property("iconName").toString(), QString());
        QCOMPARE(call("menuItem", menu_, 3)->property("iconSource").toString(), QStringLiteral("image://hxui-theme/hx-test-app"));
        QCOMPARE(call("menuItem", menu_, 4)->property("iconName").toString(), QStringLiteral("scissors"));
        QCOMPARE(call("menuItem", menu_, 5)->property("iconSource").toString(), QStringLiteral("image://hxui-theme/hx-test-app"));
        QObject *sub = call("subMenu", menu_, 5);
        QVERIFY(sub);
        QCOMPARE(call("menuItem", sub, 0)->property("iconSource").toString(), QStringLiteral("image://hxui-theme/hx-test-app"));
    }

    void providerRenders() {
        auto *p = static_cast<QQuickImageProvider *>(engine_.imageProvider(QStringLiteral("hxui-theme")));
        QVERIFY(p);
        QSize size;
        const QImage img = p->requestImage(QStringLiteral("hx-test-app"), &size, QSize(32, 32));
        QVERIFY(!img.isNull());
        QCOMPARE(QColor(img.pixel(img.width() / 2, img.height() / 2)), QColor(Qt::red));
        QVERIFY(p->requestImage(QStringLiteral("no-such-icon-anywhere"), &size, QSize(16, 16)).isNull());
    }

    void imageShows() {
        // the row draws the image, loaded, and hides the Lucide stroke
        QMetaObject::invokeMethod(menu_, "open");
        QTRY_VERIFY(menu_->property("opened").toBool());
        QObject *theme = call("menuItem", menu_, 0);
        QQuickItem *row = qobject_cast<QQuickItem *>(theme);
        QQuickItem *image = nullptr;
        for (QQuickItem *c : row->findChildren<QQuickItem *>())
            if (c->inherits("QQuickImage") && c->isVisible())
                image = c;
        QVERIFY(image);
        QTRY_COMPARE(image->property("status").toInt(), 1); // Image.Ready
    }

    void newLucideNames() {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nQtObject { property var p: ['scissors', 'clipboard-paste', 'undo-2', "
                  "'redo-2', 'cut', 'paste', 'undo', 'redo', 'text-cursor-input', 'app-window'].map(n => Icons.path(n)) }",
                  QUrl());
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        for (const QVariant &v : o->property("p").toList())
            QVERIFY(!v.toString().isEmpty());
    }
};

QTEST_MAIN(TestMenuIcons)
#include "tst_menuicons.moc"
