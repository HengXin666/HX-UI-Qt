# hxui-gallery: every HxUi component in dark and light; --screenshot-dir D --screenshot-all writes PNGs.
qt_add_executable(hxui-gallery main.cpp shooter.h shooter.cpp switchbench.h imenv.h imenv.cpp)
set_target_properties(hxui-gallery PROPERTIES AUTOMOC ON)

qt_add_qml_module(hxui-gallery
    URI Gallery
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/OverviewPage.qml
        qml/ChartsPage.qml
        qml/ChartFxDemo.qml
        qml/ControlsPage.qml
        qml/TokensPage.qml
        qml/SkinsPage.qml
        qml/FileIconsPage.qml
        qml/DataPage.qml
        qml/FeedbackPage.qml
        qml/EditorPage.qml
        qml/UpdatePage.qml
        qml/IconsPage.qml
        qml/DesktopPage.qml
        qml/BrandsPage.qml
        qml/TopologyPage.qml
        qml/ViewerPage.qml
        qml/PlayerPage.qml
        qml/IslandPage.qml
        qml/AudioPage.qml
        qml/NoticesPage.qml
        qml/FilesPage.qml
        qml/ChecksPage.qml
        qml/TabsPage.qml
        qml/SplitPage.qml
        qml/TasksPage.qml
        qml/PreviewPage.qml
        qml/Demo.qml
        qml/LayoutPage.qml
        qml/ShellPage.qml
        qml/AppearancePage.qml
        qml/EffectsPage.qml
        qml/GalleryInspector.qml
        qml/GallerySidebar.qml
        qml/ReplicaPage.qml
        qml/LiquidGlassPage.qml
        qml/MotionPage.qml
        qml/ReplicaPorts.qml
        qml/PalettePage.qml
        qml/SearchPickerPage.qml
        qml/ToolbarPage.qml
        qml/MetricTimelinePage.qml
        qml/InspectorPage.qml
        qml/SettingsDemoPage.qml
        qml/DownloadsPage.qml
        qml/NewDownloadPage.qml
        qml/demo.js
        qml/shots.js
    RESOURCES
        assets/hx-pxy.png
        assets/hxloli-studio.png
        assets/photo-1.jpg assets/photo-2.jpg assets/photo-3.jpg assets/photo-4.jpg assets/photo-5.jpg assets/photo-6.jpg
        assets/photo-large.jpg
        assets/demo-wallpaper.png
        assets/releases-demo.json
)
target_link_libraries(hxui-gallery PRIVATE Qt6::Quick)
hxui_link(hxui-gallery)
