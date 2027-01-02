// FileIcons / FileIcon: VS Code file icon theme resolution as HX-UI file-icon-theme.ts (names, longest multi-part
// extension first, language ids through the extension table, default; folders and open folders; the light section;
// semantic kinds), the bundled Material Icon Theme complete in the resources, a theme loaded from disk, and the
// FileIcon item rendering its SVG.
#include <HxUi/HxUi.h>

#include "fileicons.h"

#include <QDir>
#include <QFile>
#include <QImageReader>
#include <QJsonDocument>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

using hxui::FileIcons;

class TestFileIcons : public QObject {
    Q_OBJECT
    static QJsonObject tiny() {
        return QJsonDocument::fromJson(R"({
            "file": "file", "folder": "folder", "folderExpanded": "folder-open",
            "fileNames": {"package.json": "npm", "readme.md": "readme"},
            "fileExtensions": {"ts": "ts", "d.ts": "dts", "md": "md"},
            "languageIds": {"python": "py", "shellscript": "sh"},
            "folderNames": {"src": "src"}, "folderNamesExpanded": {"src": "src-open"},
            "light": {"fileExtensions": {"ts": "ts_light"}},
            "iconDefinitions": {"file": {"iconPath": "./i/file.svg"}, "ts": {"iconPath": "./i/ts.svg"}}
        })").object();
    }

private slots:
    void resolutionOrder() {
        const QJsonObject t = tiny();
        auto r = [&](const QString &n, bool folder = false, bool open = false, bool light = false) {
            const auto m = FileIcons::resolveIcon(t, n, folder, open, light);
            return m.id + QLatin1Char('/') + m.match;
        };
        QCOMPARE(r(QStringLiteral("package.json")), QStringLiteral("npm/name"));
        QCOMPARE(r(QStringLiteral("/a/b/README.md")), QStringLiteral("readme/name")); // last segment, any case
        QCOMPARE(r(QStringLiteral("x.d.ts")), QStringLiteral("dts/extension"));       // the longer extension first
        QCOMPARE(r(QStringLiteral("x.ts")), QStringLiteral("ts/extension"));
        QCOMPARE(r(QStringLiteral("x.ts"), false, false, true), QStringLiteral("ts_light/extension"));
        QCOMPARE(r(QStringLiteral("run.py")), QStringLiteral("py/language"));         // EXT_LANGUAGE
        QCOMPARE(r(QStringLiteral("x.unknown")), QStringLiteral("file/default"));
        QCOMPARE(r(QStringLiteral("src/"), true), QStringLiteral("src/name"));
        QCOMPARE(r(QStringLiteral("src"), true, true), QStringLiteral("src-open/name"));
        QCOMPARE(r(QStringLiteral("other"), true), QStringLiteral("folder/default"));
        QCOMPARE(r(QStringLiteral("other"), true, true), QStringLiteral("folder-open/default"));
        QCOMPARE(FileIcons::extensionsOf(QStringLiteral(".env.local")), (QStringList{QStringLiteral("env.local"), QStringLiteral("local")}));
        QCOMPARE(FileIcons::languageOf(QStringLiteral("Makefile")), QStringLiteral("makefile"));
        // kinds probe representative names; an unknown kind falls back to the name
        QCOMPARE(FileIcons::resolveFileIcon(t, QStringLiteral("whatever"), false, false, false, QStringLiteral("readme")).id, QStringLiteral("readme"));
        QCOMPARE(FileIcons::resolveFileIcon(t, QStringLiteral("x.ts"), false, false, false, QStringLiteral("nope")).id, QStringLiteral("ts"));
        QCOMPARE(FileIcons::resolveFileIcon(t, QStringLiteral("x"), true, false, false, QStringLiteral("src")).id, QStringLiteral("src"));
    }

    void bundledMaterialTheme() {
        FileIcons icons;
        QVERIFY2(icons.error().isEmpty(), qPrintable(icons.error()));
        QVERIFY(icons.iconCount() > 1000);
        // every referenced icon is in the resources
        QFile f(QString::fromLatin1(FileIcons::builtinTheme));
        QVERIFY(f.open(QIODevice::ReadOnly));
        const QJsonObject defs = QJsonDocument::fromJson(f.readAll()).object()[QStringLiteral("iconDefinitions")].toObject();
        for (auto it = defs.begin(); it != defs.end(); ++it) {
            const QString p = it->toObject()[QStringLiteral("iconPath")].toString();
            QVERIFY2(QFile::exists(QStringLiteral(":/hxui/file-icons/material/") + p.mid(2)), qPrintable(p));
        }
        // common names on Material (the ids HX-UI's file-icon-check expects)
        auto id = [&](const QString &n, bool folder = false, bool open = false, bool light = false, const QString &kind = QString()) {
            return icons.resolve(n, folder, open, light, kind).value(QStringLiteral("id")).toString();
        };
        QCOMPARE(id(QStringLiteral("package.json")), QStringLiteral("nodejs"));
        QCOMPARE(id(QStringLiteral("main.ts")), QStringLiteral("typescript"));
        QCOMPARE(id(QStringLiteral("types.d.ts")), QStringLiteral("typescript-def"));
        QCOMPARE(id(QStringLiteral("main.py")), QStringLiteral("python"));
        QCOMPARE(id(QStringLiteral("README.md")), QStringLiteral("readme"));
        QCOMPARE(id(QStringLiteral("src"), true), QStringLiteral("folder-src"));
        QCOMPARE(id(QStringLiteral("src"), true, true), QStringLiteral("folder-src-open"));
        QCOMPARE(id(QStringLiteral("x.unknownext")), QStringLiteral("file"));
        QCOMPARE(id(QStringLiteral("x.toml"), false, false, true), QStringLiteral("toml_light"));
        QCOMPARE(id(QStringLiteral("anything"), false, false, false, QStringLiteral("package")), QStringLiteral("nodejs"));
        QCOMPARE(icons.source(QStringLiteral("main.ts")), QStringLiteral("qrc:/hxui/file-icons/material/icons/typescript.svg"));
    }

    void themeFromDisk() {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        QDir(dir.path()).mkpath(QStringLiteral("i"));
        QFile t(dir.filePath(QStringLiteral("theme.json")));
        QVERIFY(t.open(QIODevice::WriteOnly));
        t.write(QJsonDocument(tiny()).toJson());
        t.close();
        FileIcons icons;
        QSignalSpy changed(&icons, &FileIcons::themeChanged);
        icons.setTheme(t.fileName());
        QCOMPARE(changed.count(), 1);
        QVERIFY(icons.error().isEmpty());
        QCOMPARE(icons.source(QStringLiteral("a.ts")), QUrl::fromLocalFile(dir.filePath(QStringLiteral("i/ts.svg"))).toString());
        QCOMPARE(icons.source(QStringLiteral("package.json")), QString()); // id without a definition: nothing
        icons.setTheme(dir.filePath(QStringLiteral("missing.json")));
        QVERIFY(!icons.error().isEmpty());
        QCOMPARE(icons.source(QStringLiteral("a.ts")), QString());
        icons.setTheme(QString());
        QVERIFY(icons.error().isEmpty());
        QVERIFY(icons.source(QStringLiteral("a.ts")).startsWith(QLatin1String("qrc:/hxui/file-icons/material/")));
    }

    void fileIconItem() {
        QQmlEngine engine;
        QQmlComponent c(&engine);
        c.setData("import QtQuick\nimport HxUi\nFileIcon { name: \"package.json\"; size: 20 }", QUrl(QStringLiteral("fi.qml")));
        QScopedPointer<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        QCOMPARE(o->property("implicitWidth").toReal(), 20.0);
        QVERIFY(o->property("source").toUrl().toString().endsWith(QLatin1String("/nodejs.svg")));
        if (!QImageReader::supportedImageFormats().contains("svg"))
            QSKIP("no SVG image format plugin");
        QTRY_COMPARE(o->property("status").toInt(), 1); // Image.Ready
        // a light page takes the light variant
        QObject *theme = engine.singletonInstance<QObject *>("HxUi", "Theme");
        theme->setProperty("mode", QStringLiteral("light"));
        o->setProperty("name", QStringLiteral("Cargo.toml"));
        QVERIFY(o->property("source").toUrl().toString().endsWith(QLatin1String("_light.svg")));
        theme->setProperty("mode", QStringLiteral("dark"));
        QVERIFY(!o->property("source").toUrl().toString().endsWith(QLatin1String("_light.svg")));
    }
};

QTEST_MAIN(TestFileIcons)
#include "tst_fileicons.moc"
