# HX-UI-Qt: the Qt Quick counterpart of HX-UI (@hx/ui). One QML module `HxUi` + C++ helpers.
# Consumers: add_subdirectory() or FetchContent, then link HxUi::HxUi (see README).
cmake_minimum_required(VERSION 3.21)
project(HxUiQt VERSION 0.25.0 LANGUAGES CXX
    DESCRIPTION "Qt Quick component library sharing HX-UI design tokens")

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# ON builds only HxUpdateCore (HxUi::UpdateCore) on Qt6::Core + Network, for daemons built without Qt Quick
option(HXUI_UPDATE_CORE_ONLY "Build only the UI-independent updater core" OFF)
if(HXUI_UPDATE_CORE_ONLY)
    set(_hxui_qt_components Core Network)
else()
    # ShaderTools: qsb compiles the effect shaders (ThemeTransition) at build time
    set(_hxui_qt_components Core Gui Network Qml Quick QuickControls2 ShaderTools)
endif()

# Qt targets a consumer has not found yet: created here, promoted to global below so the consumer sees them
set(_hxui_new_qt_targets "")
foreach(_qt IN LISTS _hxui_qt_components)
    if(NOT TARGET Qt6::${_qt})
        list(APPEND _hxui_new_qt_targets Qt6::${_qt})
    endif()
endforeach()
find_package(Qt6 6.8 REQUIRED COMPONENTS ${_hxui_qt_components})

if(PROJECT_IS_TOP_LEVEL)
    qt_standard_project_setup(REQUIRES 6.8)
else()
    # QTP0001 is declared by Qt6Qml, so a core-only build (no Qml found) must not name it
    if(NOT HXUI_UPDATE_CORE_ONLY)
        qt_policy(SET QTP0001 NEW)
    endif()
    # the consumer links HxUi, so it must see the Qt targets HxUi links even if it never found them itself
    foreach(_t IN LISTS _hxui_new_qt_targets)
        set_target_properties(${_t} PROPERTIES IMPORTED_GLOBAL TRUE)
    endforeach()
endif()

option(HXUI_BUILD_GALLERY "Build the hxui-gallery demo app" ${PROJECT_IS_TOP_LEVEL})
option(HXUI_BUILD_TESTS "Build the Qt Test suite" ${PROJECT_IS_TOP_LEVEL})

if(HXUI_UPDATE_CORE_ONLY)
    add_subdirectory(src/cpp/update)
else()
    add_subdirectory(src)
endif()

if(HXUI_BUILD_GALLERY AND NOT HXUI_UPDATE_CORE_ONLY)
    add_subdirectory(gallery)
endif()

if(HXUI_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()
