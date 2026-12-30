# WIP: 文件管理器组件 (#31), 关机前保存 2026-12-31 01:20

代码都已写好, **未编译未测试** (容器负载过高, 构建没跑完)。

- u1 VerticalTabBar.qml, SplitPane.qml, gallery TabsPage/SplitPage, tests tst_verticaltabbar/tst_splitpane; 已登记进 src/tests/gallery CMakeLists
- u2 TaskPanel.qml, PreviewOverlay.qml, gallery TasksPage/PreviewPage, tests tst_taskpanel; **CMake 登记未合**, 见 wip/u2-shared.patch
- u3 DetailList/ThumbnailGrid/Menu 增强 + ItemViewKit, InlineRename, DetailListRow/Header, ThumbnailCell, cpp/modelscan, tests tst_explorerviews; 已登记
- gallery/qml/Main.qml 三份补丁未合: wip/u1-main-qml.patch, wip/u2-shared.patch (Main.qml 段), wip/u3-main-qml.patch; 截图页号要按合并顺序改

下一步: 合 u2 CMake 与三份 Main.qml 补丁 → 容器 -j2 构建 → ctest (tst_explorerviews tst_thumbnailgrid tst_taskpanel tst_verticaltabbar tst_splitpane) → gallery 双主题截图 → 版本 0.12.0 + CHANGELOG → PR Closes #31。
已知风险: u3 改名编辑框 y 位置与 overlay 表头; 右键到 TapHandler; u2 Popup 键盘焦点; ThumbnailGrid 的 Space 抢占 (预览要在宿主绑定)。
