find_package(Qt6 REQUIRED COMPONENTS Test)

function(hxui_add_test name)
    qt_add_executable(${name} ${ARGN})
    set_target_properties(${name} PROPERTIES AUTOMOC ON)
    target_link_libraries(${name} PRIVATE Qt6::Test)
    add_test(NAME ${name} COMMAND ${name})
    set_tests_properties(${name} PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=0")
endfunction()

# HxUpdater against a fake GitHub release on disk (file:// URLs)
hxui_add_test(tst_updater tst_updater.cpp)
target_link_libraries(tst_updater PRIVATE HxUi)

# pure helpers: avatar initials, byte formatting, version / checksum / asset name logic, curve tangents
hxui_add_test(tst_util tst_util.cpp)
target_link_libraries(tst_util PRIVATE HxUi)

# the generated Theme singleton: values match tokens.json, skins, host brand override, reduced motion
hxui_add_test(tst_theme tst_theme.cpp)
hxui_link(tst_theme)
target_compile_definitions(tst_theme PRIVATE HXUI_TOKENS_JSON="${PROJECT_SOURCE_DIR}/tokens/hx-ui-tokens.json")

# the committed generated files are what the token / icon generators produce
find_package(Python3 COMPONENTS Interpreter)
if(Python3_FOUND)
    add_test(NAME theme_generated_up_to_date
             COMMAND ${Python3_EXECUTABLE} ${PROJECT_SOURCE_DIR}/tools/gen_theme.py --check)
endif()

# font fallback lists, tofu counting, QML font.families from Theme
hxui_add_test(tst_fonts tst_fonts.cpp)
hxui_link(tst_fonts)

# tray speed indicator renderer and RoundedImage
hxui_add_test(tst_desktop tst_desktop.cpp)
target_link_libraries(tst_desktop PRIVATE HxUi)

# brand marks: keyword matching (zh aliases, whole words, longest wins), table, fallback glyph; generated header
hxui_add_test(tst_brands tst_brands.cpp)
target_link_libraries(tst_brands PRIVATE HxUi)
if(Python3_FOUND)
    add_test(NAME brands_generated_up_to_date
             COMMAND ${Python3_EXECUTABLE} ${PROJECT_SOURCE_DIR}/tools/gen_brands.py --check)
endif()
# TopologyGraph layout: stable slots, folding, heights ∝ value, no overlap, fewer crossings
hxui_add_test(tst_topology tst_topology.cpp)
target_link_libraries(tst_topology PRIVATE HxUi)

# Sidebar collapse in an AppWindow: one content relayout per toggle, render-thread slide, reduced motion
hxui_add_test(tst_sidebar tst_sidebar.cpp)
hxui_link(tst_sidebar)

# media and viewer components: ZoomPanView, ThumbnailGrid, SeekBar + MediaControlBar, AutoHideOverlay; Toaster actions
foreach(_t tst_zoompanview tst_thumbnailgrid tst_seekbar tst_autohideoverlay tst_toaster)
    hxui_add_test(${_t} ${_t}.cpp)
    hxui_link(${_t})
endforeach()
