// hxui-gallery: shows every HxUi component. Options:
//   --theme dark|light       start in this theme (default: dark)
//   --page N                 start on page N
//   --screenshot-dir DIR     with --screenshot-all: render every page in dark and light (plus the open
//   --screenshot-all         dialog, menu and toasts) to DIR/<theme>-<NN>-<name>.png, then quit.
//                            Runs under Xvfb or QT_QPA_PLATFORM=offscreen; motion is reduced so each shot is
//                            the final state. HXUI_SHOT_FILTER=word,word shoots only matching files.
//   --qml FILE               load FILE instead of the gallery (component experiments)
//   --bench-switch N         time N rounds of page switches on the real window, print frame times, quit
//                            (switchbench.h); --bench-grab DIR also saves the frames of one switch
#include "imenv.h"
#include "shooter.h"
#include "switchbench.h"

#include <HxUi/HxUi.h>
#include <desktop/trayindicator.h>

#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QStandardItemModel>
#include <QTimer>

int main(int argc, char *argv[]) {
    // text fields get the compositor's input method over Wayland text-input (fcitx5 plugin as fallback), never X11
    const hxgallery::ImEnvDecision ime = hxgallery::applyImEnvironment();
    QGuiApplication app(argc, argv);
    for (const auto &[name, value] : ime.set) // the platform is chosen; processes the gallery starts pick their own
        if (name == "QT_QPA_PLATFORM")
            qunsetenv(name.constData());
    QGuiApplication::setApplicationName(QStringLiteral("hxui-gallery"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("HX-UI Qt"));
    QGuiApplication::setApplicationVersion(hxui::version());
    QGuiApplication::setOrganizationName(QStringLiteral("HXLoLi"));

    QCommandLineParser cli;
    cli.addHelpOption();
    const QCommandLineOption themeOpt(QStringLiteral("theme"), QStringLiteral("dark or light"), QStringLiteral("theme"),
                                      QStringLiteral("dark"));
    const QCommandLineOption pageOpt(QStringLiteral("page"), QStringLiteral("start page"), QStringLiteral("n"),
                                     QStringLiteral("0"));
    const QCommandLineOption dirOpt(QStringLiteral("screenshot-dir"), QStringLiteral("where to write shots"),
                                    QStringLiteral("dir"));
    const QCommandLineOption allOpt(QStringLiteral("screenshot-all"), QStringLiteral("shoot every page and quit"));
    const QCommandLineOption qmlOpt(QStringLiteral("qml"), QStringLiteral("load this QML file instead (debugging)"),
                                    QStringLiteral("file"));
    const QCommandLineOption benchOpt(QStringLiteral("bench-switch"), QStringLiteral("time page switches"), QStringLiteral("rounds"));
    const QCommandLineOption grabOpt(QStringLiteral("bench-grab"), QStringLiteral("save one switch's frames"), QStringLiteral("dir"));
    cli.addOptions({themeOpt, pageOpt, dirOpt, allOpt, qmlOpt, benchOpt, grabOpt});
    cli.process(app);

    const bool shooting = cli.isSet(allOpt) && cli.isSet(dirOpt);
    if (shooting)
        qputenv("HXUI_REDUCED_MOTION", "1"); // every Behavior lands on its end state at once

    hxui::init(app);
    hxui::prepareTranslucency(); // before the first window: the sidebar's vibrancy needs an alpha channel

    QQmlApplicationEngine engine;
    hxui::TrayIndicator::registerProvider(&engine);
    // a small folder tree for TreeList on the 文件 page
    QStandardItemModel demoTree;
    auto *home = new QStandardItem(QStringLiteral("hx"));
    for (const char *dir : {"Pictures", "Documents", "Downloads", "Music", "Videos"}) {
        auto *item = new QStandardItem(QString::fromUtf8(dir));
        if (qstrcmp(dir, "Pictures") == 0) {
            for (const char *sub : {"2026", "东京", "壁纸"})
                item->appendRow(new QStandardItem(QString::fromUtf8(sub)));
            item->child(1)->appendRow(new QStandardItem(QStringLiteral("夜景")));
        }
        home->appendRow(item);
    }
    demoTree.appendRow(home);
    engine.rootContext()->setContextProperty(QStringLiteral("demoTree"), &demoTree);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); },
                     Qt::QueuedConnection);
    engine.setInitialProperties({{QStringLiteral("startTheme"), cli.value(themeOpt)},
                                 {QStringLiteral("page"), cli.value(pageOpt).toInt()},
                                 {QStringLiteral("shooting"), shooting}});
    if (cli.isSet(qmlOpt))
        engine.load(QUrl::fromLocalFile(cli.value(qmlOpt)));
    else
        engine.loadFromModule("Gallery", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());

    if (shooting) {
        auto *shooter = new Shooter(window, cli.value(dirOpt), &app);
        QObject::connect(shooter, &Shooter::finished, &app, [](int failures) { QCoreApplication::exit(failures ? 2 : 0); });
        shooter->start();
    }
    // dev only, for checking motion on a real desktop: HXUI_GALLERY_PAGES="3,12,5" with HXUI_GALLERY_STEP_MS=1500
    // switches the gallery to each page in turn (as a sidebar click would), then stays on the last one
    const QStringList devPages = qEnvironmentVariable("HXUI_GALLERY_PAGES").split(u',', Qt::SkipEmptyParts);
    const int stepMs = qEnvironmentVariableIntValue("HXUI_GALLERY_STEP_MS");
    for (int i = 0; i < devPages.size(); ++i) {
        const int n = devPages.at(i).trimmed().toInt();
        QTimer::singleShot((i + 1) * (stepMs > 0 ? stepMs : 1500), window, [window, n] { window->setProperty("page", n); });
    }
    if (cli.isSet(benchOpt)) {
        window->setTitle(QStringLiteral("HX-UI Gallery (page switch bench)"));
        new SwitchBench(window, cli.value(benchOpt).toInt(), cli.value(grabOpt));
    }
    return app.exec();
}
