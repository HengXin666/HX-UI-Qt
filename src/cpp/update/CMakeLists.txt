# HxUpdateCore (HxUi::UpdateCore): the updater without UI, on Qt6::Core and Qt6::Network only, so daemons link it
# without Qt Quick. The HxUi QML module links it and registers HxUpdater for QML.
qt_add_library(HxUpdateCore STATIC
    updater.h updater.cpp updater_prefs.cpp
    release_notes.h release_notes.cpp
    release_feed.h release_feed.cpp
    version.h version.cpp
    github.h github.cpp
    installer.h installer.cpp
    swap_guard.h swap_guard.cpp
    state_file.h state_file.cpp
    sqlite_migrator.h sqlite_migrator.cpp
    sqlops_qtsql.h sqlops_sqlite3.h
)
set_target_properties(HxUpdateCore PROPERTIES AUTOMOC ON POSITION_INDEPENDENT_CODE ON)
# consumers include "update/<name>.h"
target_include_directories(HxUpdateCore PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/..>)
target_link_libraries(HxUpdateCore PUBLIC Qt6::Core Qt6::Network)
add_library(HxUi::UpdateCore ALIAS HxUpdateCore)

# the shared AppImage install script, for a consumer's release job to ship next to its AppImage
set(HXUI_APPIMAGE_INSTALL_SCRIPT "${PROJECT_SOURCE_DIR}/packaging/hx-appimage-install.sh"
    CACHE INTERNAL "path of hx-appimage-install.sh")
