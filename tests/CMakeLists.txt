find_package(Qt6 REQUIRED COMPONENTS Test)

function(hxui_add_test name)
    qt_add_executable(${name} ${ARGN})
    set_target_properties(${name} PROPERTIES AUTOMOC ON)
    target_link_libraries(${name} PRIVATE Qt6::Test)
    add_test(NAME ${name} COMMAND ${name})
    set_tests_properties(${name} PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=0")
endfunction()

# HxUpdateCore, linked without HxUi: HxUpdater against a fake GitHub release on disk (file:// URLs); release notes
# (r9 < r10, ranges, merged summary, HxReleaseNotes with its cache); StateFile
# (version checks, corrupt / newer files refused, unknown keys kept, upgrade-downgrade-upgrade); the swap record,
# startup guard, rollback and health watch; SQLite migrations through QtSql and the sqlite3 C API
foreach(_t tst_updater tst_releasenotes tst_statefile tst_swapguard)
    hxui_add_test(${_t} ${_t}.cpp)
    target_link_libraries(${_t} PRIVATE HxUpdateCore)
endforeach()
find_package(Qt6 REQUIRED COMPONENTS Sql)
find_package(SQLite3)
hxui_add_test(tst_migrator tst_migrator.cpp)
target_link_libraries(tst_migrator PRIVATE HxUpdateCore Qt6::Sql)
if(SQLite3_FOUND)
    target_link_libraries(tst_migrator PRIVATE SQLite::SQLite3)
    target_compile_definitions(tst_migrator PRIVATE HXUI_TEST_SQLITE3=1)
endif()
# packaging/hx-appimage-install.sh with fake AppImages and a fake systemctl
add_test(NAME appimage_install
         COMMAND bash ${CMAKE_CURRENT_SOURCE_DIR}/test_appimage_install.sh ${PROJECT_SOURCE_DIR}/packaging/hx-appimage-install.sh)

if(HXUI_UPDATE_CORE_ONLY)
    return()
endif()

# charts: HxChartScale ticks / format, HxStats against known values, every chart with empty / one / NaN data, hit-testing,
# a line + bar chart in one row sharing plot top / baseline (pixels), the Sparkline fill stopping at its baseline
hxui_add_test(tst_charts tst_charts.cpp)
hxui_link(tst_charts)
target_include_directories(tst_charts PRIVATE ${PROJECT_SOURCE_DIR}/src/cpp)
set_tests_properties(tst_charts PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=1")

# data / audio effects: HxParticleField, ChartEffects on every chart, the audio pieces, the chrome tokens
hxui_add_test(tst_datafx tst_datafx.cpp)
hxui_link(tst_datafx)
target_include_directories(tst_datafx PRIVATE ${PROJECT_SOURCE_DIR}/src/cpp)

# pure helpers: avatar initials, byte formatting, version / checksum / asset name logic, curve tangents
# the gallery's input method environment: Wayland text-input first, the requested module as fallback, never xcb
hxui_add_test(tst_imenv tst_imenv.cpp ${PROJECT_SOURCE_DIR}/gallery/imenv.cpp)
target_include_directories(tst_imenv PRIVATE ${PROJECT_SOURCE_DIR}/gallery)
hxui_add_test(tst_util tst_util.cpp)
target_link_libraries(tst_util PRIVATE HxUi)

# the generated Theme singleton: values match tokens.json, skins, host brand override, reduced motion
hxui_add_test(tst_theme tst_theme.cpp)
hxui_link(tst_theme)
target_compile_definitions(tst_theme PRIVATE HXUI_TOKENS_JSON="${PROJECT_SOURCE_DIR}/tokens/hx-ui-tokens.json")

# the committed generated files are what the token / icon generators produce, the token copy is the locked HX-UI
# export (tokens/hx-ui.lock.json) and every tokens/platform-delta.json key still matches HX-UI
find_package(Python3 COMPONENTS Interpreter)
if(Python3_FOUND)
    add_test(NAME theme_generated_up_to_date
             COMMAND ${Python3_EXECUTABLE} ${PROJECT_SOURCE_DIR}/tools/gen_theme.py --check)
    # tools/hxui_tokens.py: tables from tokens + delta, drift reporting, spring token conversion
    add_test(NAME tst_token_lock COMMAND ${Python3_EXECUTABLE} ${PROJECT_SOURCE_DIR}/tests/tst_token_lock.py)
endif()

# HxThemeEngine: deterministic OKLab derivation, presets, hxui-theme-v1 import / export and validation, persistence
hxui_add_test(tst_themeengine tst_themeengine.cpp)
target_link_libraries(tst_themeengine PRIVATE HxUi)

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
hxui_add_test(tst_glass tst_glass.cpp)
hxui_link(tst_glass)
# vibrancy: prepareTranslucency's alpha default, opaque content / translucent sidebar, the material primitive
hxui_add_test(tst_translucency tst_translucency.cpp)
hxui_link(tst_translucency)

# media and viewer components: ZoomPanView, ThumbnailGrid, SeekBar + MediaControlBar, AutoHideOverlay; Toaster actions;
# PlayerBar with the Media* pieces; LyricsView; SegmentBar; file manager views (DetailList / ThumbnailGrid / Menu
# parts) and TaskPanel + PreviewOverlay
# effects: Ripple (pointer origin, cover radius, keyboard centre, cleanup, reduced motion) and ThemeTransition
# controls: LatencyPill quiet variant, ToggleSwitch knob placement on the first frame, CheckBox states and keys
# SearchPicker: placement beside its anchor, debounced search, keys over 10 000 rows, load more, empty / loading
# buttonapi: HX-UI variant / size names, the deprecated kind alias and the Badge / Banner / NoticeCard tone words
# toolbar: Toolbar's one Tab stop and arrows, PageHeader narrow mode, OptionSelect values, groups, keys, placement
foreach(_t tst_zoompanview tst_thumbnailgrid tst_explorerviews tst_seekbar tst_segmentbar tst_autohideoverlay tst_toaster tst_playerbar tst_lyricsview tst_taskpanel tst_controls tst_effects tst_searchpicker tst_toolbar
        tst_buttonapi)
    hxui_add_test(${_t} ${_t}.cpp)
    hxui_link(${_t})
endforeach()

# Metric / MetricGroup / Timeline (HX-UI 2.32): sparkPath and trendTone as HX-UI, columns, rails, live ring
hxui_add_test(tst_metric tst_metric.cpp)
hxui_link(tst_metric)

# NoticeHost: placement math (screens, scales, panels on every edge, removal, stacking), the ledger (handoff states,
# once-only resolution, keyboard, expiry), and the host + NoticeWindow on a two-screen offscreen desktop
foreach(_t tst_notice_placement tst_notice_ledger)
    hxui_add_test(${_t} ${_t}.cpp)
    target_link_libraries(${_t} PRIVATE HxUi)
endforeach()
hxui_add_test(tst_notice_host tst_notice_host.cpp)
hxui_link(tst_notice_host)
set_tests_properties(tst_notice_host PROPERTIES ENVIRONMENT
    "QT_QPA_PLATFORM=offscreen:configfile=${CMAKE_CURRENT_SOURCE_DIR}/tst_notice_host.json;HXUI_REDUCED_MOTION=1")

# IslandShape morph on SpringValue: no overshoot or jump, one stage, momentum kept on reversal, reduced motion
hxui_add_test(tst_islandshape tst_islandshape.cpp)
hxui_link(tst_islandshape)

# VerticalTabBar (keyboard, close, drag reorder, bound currentIndex) and SplitPane (minimums, drag, keys, reset, bound ratio)
foreach(_t tst_verticaltabbar tst_splitpane)
    hxui_add_test(${_t} ${_t}.cpp)
    hxui_link(${_t})
endforeach()

# Menu entries with theme icons, image files and urls (ThemeIcons), Lucide fallback; the menu's new Lucide names
hxui_add_test(tst_menuicons tst_menuicons.cpp)
hxui_link(tst_menuicons)

# FileIcon: VS Code file icon theme resolution (HX-UI file-icon-theme.ts), the bundled Material Icon Theme, a theme on disk
hxui_add_test(tst_fileicons tst_fileicons.cpp)
hxui_link(tst_fileicons)

# CommandPalette: HxFuzzy scoring and grouped ranking, filtering as you type, keyboard run / move / close
hxui_add_test(tst_commandpalette tst_commandpalette.cpp)
hxui_link(tst_commandpalette)
target_include_directories(tst_commandpalette PRIVATE ${PROJECT_SOURCE_DIR}/src/cpp)
set_tests_properties(tst_commandpalette PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=1")

# HxSmoothScroll: eased wheel notches that accumulate and clamp, 1:1 touchpad deltas, Shift sideways, nested views
# handing the wheel on at their edge, code / scroll bar moves winning, reduced motion jumping
hxui_add_test(tst_smoothscroll tst_smoothscroll.cpp)
hxui_link(tst_smoothscroll)

# icon centred on the visual centre of its text at fractional scales (1.6 and 1.7), device-pixel drawn sizes
hxui_add_test(tst_iconalign tst_iconalign.cpp)
hxui_link(tst_iconalign)
set_tests_properties(tst_iconalign PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=0;QT_SCALE_FACTOR=1.6")
add_test(NAME tst_iconalign_1_7 COMMAND tst_iconalign)
set_tests_properties(tst_iconalign_1_7 PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=0;QT_SCALE_FACTOR=1.7")

# sidebar collapse / expand at 1.6: nothing painted outside the window's rounded corners at any grabbed frame
hxui_add_test(tst_collapsecorners tst_collapsecorners.cpp)
hxui_link(tst_collapsecorners)
set_tests_properties(tst_collapsecorners PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=0;QT_SCALE_FACTOR=1.6")
# the vibrancy seam again at 1.7 (a joint that falls on half a device pixel)
add_test(NAME tst_collapsecorners_17 COMMAND tst_collapsecorners seamDark seamLight)
set_tests_properties(tst_collapsecorners_17 PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=0;QT_SCALE_FACTOR=1.7")

# Ripple on every clickable library control (walk of the module's types, exemptions listed), reduced motion,
# and the growing disc of a press on a wide Button at 1.6
hxui_add_test(tst_ripple tst_ripple.cpp)
hxui_link(tst_ripple)
target_compile_definitions(tst_ripple PRIVATE HXUI_QML_DIR="${PROJECT_SOURCE_DIR}/src/qml")
set_tests_properties(tst_ripple PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;HXUI_REDUCED_MOTION=0;QT_SCALE_FACTOR=1.6")

# HxAudioAnalyzer on the synthesised track: kick onsets within +-30 ms (precision / recall >= 0.9), bass on the kicks,
# intro vs drop, BPM, WAV decode, the push path, and the visualisers rendering differently on a kick and after it
hxui_add_test(tst_audio tst_audio.cpp)
hxui_link(tst_audio)

# middle-button autoscroll: proportional speed, click / Escape / release stop it, the cursor, items keep the middle button,
# a second click removes the marker, one session per app
hxui_add_test(tst_autoscroll tst_autoscroll.cpp)
hxui_link(tst_autoscroll)
# ContextMenuArea (right click selects and opens at the pointer, Menu key, text field menu) and cursor shapes
hxui_add_test(tst_contextmenu tst_contextmenu.cpp)
hxui_link(tst_contextmenu)

# effect primitives (GlassLens, PrismEdge, MergeGroup, Distortion, Reactive, WaterSurface, springs) and the controls
# wired to them: flat under HX / Frosted, on under Liquid Glass; spring math; water field; no QML warnings
hxui_add_test(tst_fx tst_fx.cpp)
hxui_link(tst_fx)
target_include_directories(tst_fx PRIVATE ${PROJECT_SOURCE_DIR}/src/cpp)

# interaction / transition primitives: SafeTriangle geometry and a Menu submenu surviving a diagonal, AnimatedContainer
# end sizes, MenuPopup / CommandPalette levels, ExpandTransition geometry, stacked Toaster, SnapGuides, no warnings
hxui_add_test(tst_motion tst_motion.cpp)
hxui_link(tst_motion)

hxui_add_test(tst_pagehost tst_pagehost.cpp)
hxui_link(tst_pagehost)
# download components: SegmentCells (segments / pieces onto cells), FileTreeModel (tri-state, sizes, checked files);
# TransferRow, FileTreeSelector, SegmentMap, SpeedGraph and DropZone in a window
hxui_add_test(tst_downloadmodels tst_downloadmodels.cpp)
target_link_libraries(tst_downloadmodels PRIVATE HxUi)
hxui_add_test(tst_downloadviews tst_downloadviews.cpp)
hxui_link(tst_downloadviews)

# TimePicker (steps, keys, popup chips, picked once per change) and WeekdayPicker (order, minimum, keys)
hxui_add_test(tst_pickers tst_pickers.cpp)
hxui_link(tst_pickers)

# Icon under the software scene graph: clipped by an ancestor's clip like every other item
hxui_add_test(tst_icon tst_icon.cpp)
hxui_link(tst_icon)
