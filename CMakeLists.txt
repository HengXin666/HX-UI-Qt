# HX-UI-Qt: the Qt Quick counterpart of HX-UI (@hx/ui). One QML module `HxUi` + C++ helpers.
# Consumers: add_subdirectory() or FetchContent, then link HxUi::HxUi (see README).
cmake_minimum_required(VERSION 3.21)
project(HxUiQt VERSION 0.12.0 LANGUAGES CXX
    DESCRIPTION "Qt Quick component library sharing HX-UI design tokens")

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Qt targets a consumer has not found yet: created here, promoted to global below so the consumer sees them
set(_hxui_new_qt_targets "")
foreach(_qt Core Gui Network Qml Quick QuickControls2)
    if(NOT TARGET Qt6::${_qt})
        list(APPEND _hxui_new_qt_targets Qt6::${_qt})
    endif()
endforeach()
find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Network Qml Quick QuickControls2)

if(PROJECT_IS_TOP_LEVEL)
    qt_standard_project_setup(REQUIRES 6.8)
else()
    qt_policy(SET QTP0001 NEW)
    # the consumer links HxUi, so it must see the Qt targets HxUi links even if it never found them itself
    foreach(_t IN LISTS _hxui_new_qt_targets)
        set_target_properties(${_t} PROPERTIES IMPORTED_GLOBAL TRUE)
    endforeach()
endif()

option(HXUI_BUILD_GALLERY "Build the hxui-gallery demo app" ${PROJECT_IS_TOP_LEVEL})
option(HXUI_BUILD_TESTS "Build the Qt Test suite" ${PROJECT_IS_TOP_LEVEL})

add_subdirectory(src)

if(HXUI_BUILD_GALLERY)
    add_subdirectory(gallery)
endif()

if(HXUI_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()
