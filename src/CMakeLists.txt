# The HxUi QML module: a static library (backing target HxUi + plugin HxUiplugin).
# HxUi::HxUi links both; the consumer's main.cpp includes <HxUi/HxUi.h> to import the plugin.

set(HXUI_QML
    qml/AppWindow.qml qml/AreaChart.qml qml/ChartFrame.qml qml/ChartLegend.qml qml/LineChart.qml qml/BarChart.qml qml/DonutChart.qml
    qml/Histogram.qml qml/ScatterChart.qml qml/Heatmap.qml qml/RadialGauge.qml qml/RadarChart.qml qml/BoxPlot.qml
    qml/ChatMessage.qml qml/DisclosureRow.qml qml/InlineRuns.qml qml/TreeGuideList.qml
    qml/Composer.qml qml/TerminalPanel.qml qml/StatusDots.qml qml/GroupLabel.qml qml/ServiceCard.qml qml/Avatar.qml qml/Badge.qml qml/Banner.qml qml/Button.qml
    qml/Card.qml qml/ShadowLayers.qml qml/ShellSheet.qml qml/ResizeEdges.qml qml/ChartTooltip.qml qml/CodeEditor.qml qml/Collapsible.qml qml/ContextMenuArea.qml qml/ConfirmDialog.qml qml/DataTable.qml qml/DetailList.qml
    qml/Dialog.qml qml/EmptyState.qml qml/FocusRing.qml qml/Icon.qml qml/IconButton.qml
    qml/KeyValueRow.qml qml/Menu.qml qml/MenuItem.qml qml/MenuSeparator.qml qml/Page.qml qml/PathBar.qml
    qml/PopupSurface.qml qml/ProgressBar.qml qml/ScrollBar.qml qml/ScrollArea.qml qml/SearchField.qml qml/SegmentBar.qml qml/SegmentedControl.qml
    qml/SelectableTile.qml qml/SettingRow.qml qml/SpeedBar.qml qml/SpeedBarContent.qml qml/Sidebar.qml qml/SidebarItem.qml qml/SidebarSection.qml qml/Spinner.qml
    qml/StatTile.qml qml/StatusLine.qml qml/TabBar.qml qml/TreeList.qml qml/Tag.qml qml/TextField.qml qml/TitleBar.qml qml/Toaster.qml qml/ToggleSwitch.qml
    qml/Tooltip.qml qml/UpdateStatus.qml qml/UpdateBanner.qml qml/ReleaseNotesView.qml qml/ReleaseCompareView.qml qml/MarkdownLabel.qml
    qml/BrandIcon.qml qml/LatencyPill.qml
    qml/TopologyGraph.qml qml/TopologyLink.qml qml/TopologyNode.qml
    qml/ChainFlow.qml qml/CheckBox.qml qml/CheckCard.qml
    qml/ZoomPanView.qml qml/ThumbnailGrid.qml qml/SeekBar.qml qml/MediaControlBar.qml qml/AutoHideOverlay.qml
    qml/IslandShape.qml qml/LevelBars.qml qml/GlyphButton.qml qml/MenuPopup.qml qml/MenuPopupRow.qml
    qml/ItemViewKit.qml qml/InlineRename.qml qml/DetailListRow.qml qml/DetailListHeader.qml qml/ThumbnailCell.qml
    qml/NoticeCard.qml qml/NoticeStack.qml qml/NoticeWindow.qml
    qml/MediaScrim.qml qml/MediaOsd.qml qml/MediaPopup.qml qml/MediaTextButton.qml qml/MediaOptionList.qml
    qml/MediaEpisodeGrid.qml qml/MediaVolumeButton.qml qml/MediaUpNextChip.qml qml/MediaTopBar.qml qml/PlayerBar.qml qml/LyricsView.qml
    qml/VerticalTabBar.qml qml/SplitPane.qml
    qml/WorkbenchTabs.qml qml/TitleBarButton.qml qml/SidebarSwitcher.qml qml/SidebarUserRow.qml
    qml/TaskPanel.qml qml/PreviewOverlay.qml
    qml/Section.qml qml/Inset.qml qml/InsetGroup.qml qml/Divider.qml qml/Stack.qml qml/Workbench.qml qml/Slider.qml
    qml/CommandPalette.qml qml/Inspector.qml qml/SettingsPage.qml qml/SettingsSection.qml qml/SettingsGroup.qml
    qml/ColorPicker.qml qml/ColorField.qml qml/ThemePresetCard.qml qml/ThemePreview.qml qml/ThemeShare.qml qml/ThemeEditor.qml
    qml/Ripple.qml qml/ThemeTransition.qml qml/Glass.qml qml/ContentPlane.qml qml/VibrancyPlane.qml qml/LiquidSurface.qml qml/LiquidGlass.qml
    qml/SpectrumBars.qml qml/CircularSpectrum.qml qml/Oscilloscope.qml qml/BeatPulse.qml
    qml/SpringBehavior.qml qml/GlassLens.qml qml/PrismEdge.qml qml/MergeGroup.qml qml/Distortion.qml qml/Reactive.qml
    qml/WaterSurface.qml qml/ButtonGroup.qml qml/HoldButton.qml
    qml/AnimatedContainer.qml qml/PageHost.qml qml/Staged.qml qml/SafeTriangle.qml qml/SnapGuides.qml qml/SplitGrip.qml qml/ExpandTransition.qml
    qml/Genie.qml qml/MorphPill.qml qml/Keycaps.qml qml/CommandPaletteRow.qml qml/SearchPicker.qml qml/SearchPickerRow.qml
    qml/SegmentMap.qml qml/SegmentTable.qml qml/SegmentLegend.qml qml/SpeedGraph.qml qml/TransferRow.qml qml/FileTreeSelector.qml qml/DropZone.qml
    qml/TimePicker.qml qml/WeekdayPicker.qml
    qml/Toolbar.qml qml/ToolbarButton.qml qml/ToolbarSeparator.qml qml/ToolbarSpacer.qml qml/PageHeader.qml qml/OptionSelect.qml qml/OptionSelectRow.qml
    generated/Theme.qml generated/Icons.qml
)
# FileIcon (VS Code file icon themes, HX-UI 2.28)
list(APPEND HXUI_QML qml/FileIcon.qml)
# data / audio effects (ChartEffects on every chart; the X list's audio pieces)
list(APPEND HXUI_QML qml/ChartEffects.qml qml/HarmonicWaves.qml qml/ConcentricRings.qml qml/WaveformSeekBar.qml qml/DecodeText.qml)
# HX-UI 2.32 metric and timeline
list(APPEND HXUI_QML qml/Metric.qml qml/MetricGroup.qml qml/Timeline.qml)
set_source_files_properties(generated/Theme.qml generated/Icons.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(generated/Theme.qml PROPERTIES QT_RESOURCE_ALIAS Theme.qml)
set_source_files_properties(generated/Icons.qml PROPERTIES QT_RESOURCE_ALIAS Icons.qml)
foreach(f IN LISTS HXUI_QML)
    if(f MATCHES "^qml/")
        get_filename_component(n "${f}" NAME)
        set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS ${n})
    endif()
endforeach()

add_subdirectory(cpp/update)

qt_add_library(HxUi STATIC)
set_target_properties(HxUi PROPERTIES AUTOMOC ON POSITION_INDEPENDENT_CODE ON)

qt_add_qml_module(HxUi
    URI HxUi
    VERSION 1.0
    QML_FILES ${HXUI_QML}
    SOURCES
        cpp/util.h cpp/util.cpp cpp/util_transfer.cpp
        cpp/modelscan.h cpp/modelscan.cpp
        cpp/brands.h cpp/brands.cpp generated/brands_data.h
        cpp/fonts.h cpp/fonts.cpp
        cpp/roundedimage.h cpp/roundedimage.cpp
        cpp/themeicons.h cpp/themeicons.cpp
        cpp/fileicons.h cpp/fileicons.cpp
        cpp/desktop/trayindicator.h cpp/desktop/trayindicator.cpp
        cpp/backdropblur.h cpp/backdropblur.cpp
        cpp/wallpaper.h cpp/wallpaper.cpp
        cpp/glassbackdrop.h cpp/glassbackdrop.cpp
        cpp/sparkline.h cpp/sparkline.cpp
        cpp/particlefield.h cpp/particlefield.cpp cpp/wavelayers.h cpp/wavelayers.cpp
        cpp/chartscale.h cpp/chartscale.cpp
        cpp/stats.h cpp/stats.cpp
        cpp/segmentcells.h cpp/segmentcells.cpp
        cpp/filetreemodel.h cpp/filetreemodel.cpp
        cpp/spring.h cpp/spring.cpp
        cpp/waterfield.h cpp/waterfield.cpp
        cpp/effects.h cpp/effects.cpp
        cpp/smoothscroll.h cpp/smoothscroll.cpp cpp/autoscroll.h cpp/autoscroll.cpp
        cpp/fuzzy.h cpp/fuzzy.cpp
        cpp/topology_layout.h cpp/topology_layout.cpp
        cpp/tablemodel.h cpp/tablemodel.cpp
        cpp/listtablemodel.h cpp/listtablemodel.cpp
        cpp/update_qml.h
        cpp/notice/notice_placement.h cpp/notice/notice_placement.cpp
        cpp/notice/notice_handoff.h
        cpp/notice/notice_ledger.h cpp/notice/notice_ledger.cpp
        cpp/notice/notice_host.h cpp/notice/notice_host.cpp cpp/notice/notice_shell.cpp
        cpp/audio/spectrum_core.h cpp/audio/spectrum_core.cpp
        cpp/audio/audio_decode.h cpp/audio/audio_decode.cpp
        cpp/audio/audioanalyzer.h cpp/audio/audioanalyzer.cpp
        cpp/audio/spectrumitem.h cpp/audio/spectrumitem.cpp
        cpp/theme/oklab.h cpp/theme/oklab.cpp cpp/theme/seedtheme.h cpp/theme/seedtheme.cpp
        cpp/theme/themeengine.h cpp/theme/themeengine.cpp generated/theme_presets.h
        cpp/hxui.cpp
        generated/theme_fonts.h
        ${PROJECT_SOURCE_DIR}/include/HxUi/HxUi.h
    IMPORTS QtQuick QtQuick.Controls.Basic QtQuick.Layouts QtQuick.Shapes QtQuick.Effects QtQuick.Window QtCore
    NO_PLUGIN_OPTIONAL
    OUTPUT_DIRECTORY ${PROJECT_BINARY_DIR}/qml/HxUi
)

# FileIcon's default theme: Material Icon Theme (MIT, third_party/material-icon-theme, tools/gen_file_icons.py),
# at qrc:/hxui/file-icons/material/{material-icons.json,icons/<id>.svg}
file(GLOB _hxui_file_icons RELATIVE ${PROJECT_SOURCE_DIR}/third_party/material-icon-theme
     ${PROJECT_SOURCE_DIR}/third_party/material-icon-theme/icons/*.svg)
list(TRANSFORM _hxui_file_icons PREPEND ${PROJECT_SOURCE_DIR}/third_party/material-icon-theme/)
qt_add_resources(HxUi "hxui_file_icons"
    PREFIX "/hxui/file-icons/material"
    BASE ${PROJECT_SOURCE_DIR}/third_party/material-icon-theme
    FILES ${PROJECT_SOURCE_DIR}/third_party/material-icon-theme/material-icons.json ${_hxui_file_icons}
)

# effect shaders (ThemeTransition under RHI), at qrc:/qt/qml/HxUi/shaders/<name>.frag.qsb
qt_add_shaders(HxUi "hxui_shaders"
    PREFIX "/qt/qml/HxUi"
    FILES shaders/reveal.frag shaders/liquidglass.frag shaders/lens.frag shaders/prism.frag shaders/merge.frag
          shaders/warp.frag shaders/water.frag
)

# Genie.qml's warp (a GridMesh vertex shader), at qrc:/qt/qml/HxUi/shaders/genie.{vert,frag}.qsb
qt_add_shaders(HxUi "hxui_motion_shaders"
    PREFIX "/qt/qml/HxUi"
    FILES shaders/genie.vert shaders/genie.frag
)

# ChartEffects' light (reveal sweep + hover glow)
qt_add_shaders(HxUi "hxui_datafx_shaders"
    PREFIX "/qt/qml/HxUi"
    FILES shaders/chartfx.frag
)

target_compile_definitions(HxUi PRIVATE HXUI_VERSION="${PROJECT_VERSION}")
target_include_directories(HxUi
    PUBLIC
        $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/cpp>
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/generated
        ${CMAKE_CURRENT_SOURCE_DIR}/cpp/notice
        ${CMAKE_CURRENT_SOURCE_DIR}/cpp/theme
        ${CMAKE_CURRENT_SOURCE_DIR}/cpp/audio
        ${PROJECT_SOURCE_DIR}/third_party/dr_libs
)
target_link_libraries(HxUi PUBLIC HxUpdateCore Qt6::Core Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick Qt6::QuickControls2)

# HxAudioAnalyzer.attachPlayer() taps a QMediaPlayer through QAudioBufferOutput when Qt Multimedia is installed
# (optional; without it the analyzer takes PCM pushed by the app, or decodes WAV / MP3 / FLAC itself)
option(HXUI_MULTIMEDIA "use Qt6::Multimedia for HxAudioAnalyzer.attachPlayer when found" ON)
if(HXUI_MULTIMEDIA AND NOT TARGET Qt6::Multimedia)
    find_package(Qt6 QUIET COMPONENTS Multimedia)
endif()
if(HXUI_MULTIMEDIA AND TARGET Qt6::Multimedia)
    target_link_libraries(HxUi PRIVATE Qt6::Multimedia)
    target_compile_definitions(HxUi PRIVATE HXUI_HAS_MULTIMEDIA=1)
    message(STATUS "HxUi: HxAudioAnalyzer.attachPlayer uses Qt Multimedia")
endif()

# AppWindow asks KWin to blur the desktop behind its translucent sidebar when KF6::WindowSystem is installed
# (optional; without it HxBackdropBlur.available is false and the sidebar stays an opaque tint)
option(HXUI_KWINDOWEFFECTS "use KF6::WindowSystem (KWindowEffects) for sidebar blur when found" ON)
if(HXUI_KWINDOWEFFECTS AND NOT TARGET KF6::WindowSystem)
    find_package(KF6WindowSystem QUIET)
    if(KF6WindowSystem_FOUND)
        set_target_properties(KF6::WindowSystem PROPERTIES IMPORTED_GLOBAL TRUE)
    endif()
endif()
if(HXUI_KWINDOWEFFECTS AND TARGET KF6::WindowSystem)
    target_link_libraries(HxUi PRIVATE KF6::WindowSystem)
    target_compile_definitions(HxUi PRIVATE HXUI_HAS_KWINDOWEFFECTS=1)
    message(STATUS "HxUi: AppWindow sidebar blur uses KF6WindowSystem ${KF6WindowSystem_VERSION}")
endif()

# NoticeHost places its window as a layer-shell surface on Wayland when LayerShellQt is installed (optional; without
# it the notices are a frameless tool window, which a Wayland compositor positions itself)
option(HXUI_LAYER_SHELL "use LayerShellQt for NoticeHost on Wayland when found" ON)
if(HXUI_LAYER_SHELL AND NOT TARGET LayerShellQt::Interface)
    find_package(LayerShellQt QUIET)
    if(LayerShellQt_FOUND)
        # the static HxUi carries the link to every target linking it (tests, gallery, consumers), which must see it
        set_target_properties(LayerShellQt::Interface PROPERTIES IMPORTED_GLOBAL TRUE)
    endif()
endif()
if(HXUI_LAYER_SHELL AND TARGET LayerShellQt::Interface)
    target_link_libraries(HxUi PRIVATE LayerShellQt::Interface)
    target_compile_definitions(HxUi PRIVATE HXUI_LAYER_SHELL=1)
    # setActivateOnShow arrived after layer-shell-qt 6.3
    include(CheckCXXSourceCompiles)
    get_target_property(_ls_inc LayerShellQt::Interface INTERFACE_INCLUDE_DIRECTORIES)
    get_target_property(_qt_inc Qt6::Gui INTERFACE_INCLUDE_DIRECTORIES)
    get_target_property(_qtc_inc Qt6::Core INTERFACE_INCLUDE_DIRECTORIES)
    set(CMAKE_REQUIRED_INCLUDES ${_ls_inc} ${_qt_inc} ${_qtc_inc})
    set(CMAKE_REQUIRED_FLAGS "-std=c++20 -fPIC")
    check_cxx_source_compiles("#include <LayerShellQt/Window>
        void f(LayerShellQt::Window *w) { w->setActivateOnShow(false); }
        int main() { return 0; }" HXUI_LAYER_SHELL_ACTIVATE_ON_SHOW)
    unset(CMAKE_REQUIRED_INCLUDES)
    unset(CMAKE_REQUIRED_FLAGS)
    if(HXUI_LAYER_SHELL_ACTIVATE_ON_SHOW)
        target_compile_definitions(HxUi PRIVATE HXUI_LAYER_SHELL_ACTIVATE_ON_SHOW=1)
    endif()
    message(STATUS "HxUi: NoticeHost uses LayerShellQt ${LayerShellQt_VERSION}")
endif()

# One target for consumers: library + its static QML plugin.
add_library(HxUiQt INTERFACE)
target_link_libraries(HxUiQt INTERFACE HxUi HxUiplugin)
add_library(HxUi::HxUi ALIAS HxUiQt)

# hxui_link(<target>): link HxUi::HxUi into an app. With a shared Qt it also turns off the QML import
# scan that a static QML plugin would otherwise trigger (it only warns about Qt's own plugins there).
function(hxui_link target)
    target_link_libraries(${target} PRIVATE HxUi::HxUi)
    get_target_property(_qt_core_type Qt6::Core TYPE)
    if(_qt_core_type STREQUAL "SHARED_LIBRARY")
        set_target_properties(${target} PROPERTIES QT_QML_MODULE_NO_IMPORT_SCAN ON)
    endif()
endfunction()
