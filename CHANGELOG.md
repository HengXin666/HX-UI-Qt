# Changelog

All notable changes to HX-UI-Qt. Versions follow semver; consumers pin a tag.

## 0.2.1

- `SpeedBar` / `SpeedBarContent`: `upColor` / `downColor` (arrows and graph, default chart1 / chart2) and
  `tintedText` (coloured digits, idle rate dimmed, >= 1 MB/s DemiBold).
- `DataTable` column `badge(value, rowData) -> tone`: the cell shows its text as a Badge.
- `AreaChart.stacked`: series drawn on top of each other, the top edge is the total (直连 / 代理 split);
  each band is laid on `stackBase` (default `Theme.card`, via the new `Sparkline.fillBase`) so bands keep their colour.
- `PopupSurface` (menus, dialogs, toasts) draws flat without its shadow on the software scene graph, where the
  layer effect made the whole card vanish. Gallery speed-bar examples wrap instead of overflowing the card.

## 0.2.0

- Fonts: `hxui::init` registers installed CJK (微软雅黑 first), Thai, colour emoji and symbol fonts as per-script
  fallbacks, so node names with flags, kana, hangul and symbols render; `hxui::fontReport()` and
  `HxUtil.missingGlyphs` count tofu.
- `Avatar` draws local pictures through a CPU-painted `RoundedImage` instead of a `MultiEffect` mask (fixes a blank
  avatar on some GPUs).
- `TrayIndicator` (C++): tray icon readable at 22 px, upload/download columns on a log scale, idle/busy/slow/offline,
  dark/light, hi-DPI; exact rates in `tooltip()`; `image://hxtray` provider.
- `SpeedBar` / `SpeedBarContent`: frameless always-on-top floating speed window, draggable, remembered position,
  optional click-through and opacity.
- Gallery page 「桌面」; eight more Lucide icons.

## 0.1.0

First release.

- QML module `HxUi` (static library + plugin, `HxUi::HxUi`, `hxui_link()`), consumable with FetchContent or
  `add_subdirectory`; `<HxUi/HxUi.h>` imports the plugin and `hxui::init()` picks the HX-UI font.
- `Theme` generated from HX-UI tokens 2.8.0: dark and light palettes, HX-UI skins, host `brandOverride` with
  automatic ink, derived desktop values, durations that drop to 0 under reduced motion.
- Shell: `AppWindow` (frameless, title bar, edge resize, rounded frame and shadow, built-in toasts),
  `TitleBar`, `Sidebar`, `SidebarSection`, `SidebarItem`, `Page`, `ScrollBar`.
- Components: `Card`, `PopupSurface`, `StatTile`, `Sparkline` (C++, monotone cubic), `AreaChart`, `Button`,
  `IconButton`, `ToggleSwitch`, `SegmentedControl`, `TextField`, `SearchField`, `Badge`, `Tag`, `Avatar`,
  `Tooltip`, `Toaster`, `Dialog`, `ConfirmDialog`, `Menu`, `MenuItem`, `MenuSeparator`, `ProgressBar`,
  `Spinner`, `EmptyState`, `Banner`, `CodeEditor`, `DataTable` (+ `TableRowsModel`), `SelectableTile`,
  `Collapsible`, `KeyValueRow`, `Icon` with 108 Lucide icons.
- `HxUpdater`: HXLoLi Studio's GitHub-Release AppImage updater, generalised (repository, asset pattern, tag
  prefix with release-list lookup, checksum file name, test URL variable, QSettings preferences, restart),
  and the `UpdateStatus` row.
- Added for hx-pxy's client (all generic): `TabBar`, `SettingRow`, `StatusLine`; `ListTableModel` (C++) and
  `DataTable.sourceModel` to show a live list model without resets, action columns (`cellAction`), right click
  (`rowMenuRequested`) and non-sortable columns; `IconButton.busy`; `Collapsible.leading`, `autoToggle` /
  `toggled(want)` for model-held state and `headerPadding`; `Card.fillContent`; `Page.scrollable: false` for
  table and log pages.
- `HxUpdater` install side: `$APPIMAGE` resolved through symlinks, `stableLink` (an install script's symlink
  next to the AppImage is repointed), `{config}` / `{data}` / `{home}` in `desktopFiles`, `installed(old, new)`,
  and `startDetachedClean()` (restart without the old mount's `LD_LIBRARY_PATH`, `APPDIR`, ...).
- `hxui-gallery` with `--screenshot-dir D --screenshot-all`; Qt Test suite; CI on Ubuntu with Qt 6.8.
