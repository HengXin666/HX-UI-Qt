#include "HxUi/HxUi.h"

#include "util.h"

#include <QFont>

namespace hxui {

void init(QGuiApplication &app) {
    const QString sans = HxUtil::sansFamily();
    if (!sans.isEmpty()) {
        QFont f = app.font();
        f.setFamilies({sans});
        f.setHintingPreference(QFont::PreferNoHinting);
        app.setFont(f);
    }
}

QString version() { return HxUtil::version(); }

} // namespace hxui
