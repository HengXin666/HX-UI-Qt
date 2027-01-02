#include "HxUi/HxUi.h"

#include "fonts.h"
#include "util.h"

#include <QFont>
#include <QQuickWindow>
#include <QSurfaceFormat>

namespace hxui {

void init(QGuiApplication &app) {
    // The sans family (the HX-UI stack's first installed one, else the platform default), then every installed
    // CJK / script / emoji / symbol family (fonts.h): an explicit list, not Qt's per-platform guess, so the AppImage
    // falls back the same way on every distro. The same families are registered per script, which covers Text items
    // that set their own font.family (QML has no font.families).
    fonts::loadBundled(); // the AppImage's Noto Sans CJK SC when the system has no CJK UI family
    fonts::registerFallbacks();
    const QStringList families = fonts::sansFamilies();
    if (!families.isEmpty()) {
        QFont f = app.font();
        f.setFamilies(families);
        f.setHintingPreference(QFont::PreferNoHinting);
        app.setFont(f);
    }
    // Default render type of every Text / Label / TextField (HxUtil::textRenderType, DESIGN.md "crispness"):
    // native glyphs on Linux/Windows stay one-pixel sharp at 1.5x / 1.7x where distance fields look soft.
    switch (HxUtil::textRenderType()) {
    case 1: QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering); break;
    case 2: QQuickWindow::setTextRenderType(QQuickWindow::CurveTextRendering); break;
    default: QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering); break;
    }
}

bool prepareTranslucency() {
    if (qEnvironmentVariable("HXUI_TRANSLUCENCY") == QLatin1String("0"))
        return false;
    QSurfaceFormat f = QSurfaceFormat::defaultFormat();
    f.setAlphaBufferSize(8);
    QSurfaceFormat::setDefaultFormat(f);
    QQuickWindow::setDefaultAlphaBuffer(true);
    return true;
}

QString version() { return HxUtil::version(); }

QString fontReport(const QStringList &samples) { return fonts::report(samples); }

} // namespace hxui
