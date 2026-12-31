// Registers HxUpdater (HxUpdateCore, no QML dependency) as the QML type HxUpdater of this module
#pragma once

#include "update/updater.h"

#include <QtQml/qqmlregistration.h>

namespace hxui {

struct HxUpdaterForeign {
    Q_GADGET
    QML_FOREIGN(hxui::HxUpdater)
    QML_NAMED_ELEMENT(HxUpdater)
};

} // namespace hxui
