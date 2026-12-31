// Registers HxUpdater and HxReleaseNotes (HxUpdateCore, no QML dependency) as QML types of this module
#pragma once

#include "update/release_feed.h"
#include "update/updater.h"

#include <QtQml/qqmlregistration.h>

namespace hxui {

struct HxUpdaterForeign {
    Q_GADGET
    QML_FOREIGN(hxui::HxUpdater)
    QML_NAMED_ELEMENT(HxUpdater)
};

struct HxReleaseNotesForeign {
    Q_GADGET
    QML_FOREIGN(hxui::HxReleaseNotes)
    QML_NAMED_ELEMENT(HxReleaseNotes)
};

} // namespace hxui
