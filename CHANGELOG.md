# Changelog

All notable changes to HX-UI-Qt. Versions follow semver; consumers pin a tag.

## Unreleased

Button and tone words renamed to HX-UI / HX-UI-KT's names (`docs/api-parity.md`). Rename only: every word draws as
before and the gallery screenshots are identical; no HX-UI styling is adopted.

- `Button`, `IconButton`, `TitleBarButton`, `HoldButton`: `kind` is renamed `variant`. Renamed words: `primary` ->
  `default`; Button `danger` -> `destructive-secondary`; IconButton `filled` -> `default`, `danger` ->
  `destructive-ghost`; TitleBarButton `filled` -> `secondary`; HoldButton `primary` / `danger` -> `default` /
  `destructive`. Button's default stays `secondary`. `Button.size` takes `default` (same as `md`).
- Tones: `Badge` `muted | brand | info | success | warning | destructive` (default `muted`), `Banner` and `NoticeCard`
  `info | success | warning | destructive`. Old words: `neutral` -> `muted`, `danger` / `error` -> `destructive`.
  `NoticeCard` action `style` also takes a Button variant.
- Deprecated (since 0.31), removed in 0.32: `kind` and the old tone words still work, with one `console.warn` per instance
  naming the new word. The word in effect: `resolvedVariant` / `resolvedTone`.
- In-repo uses, the gallery and tests use the new words. Tests: tst_buttonapi (new words never warn, the alias
  mapping and its one warning).

Button and tone words renamed to HX-UI / HX-UI-KT's names (`docs/api-parity.md`). Rename only: every word draws as
before and the gallery screenshots are identical; no HX-UI styling is adopted.

- `Button`, `IconButton`, `TitleBarButton`, `HoldButton`: `kind` is renamed `variant`. Renamed words: `primary` ->
  `default`; Button `danger` -> `destructive-secondary`; IconButton `filled` -> `default`, `danger` ->
  `destructive-ghost`; TitleBarButton `filled` -> `secondary`; HoldButton `primary` / `danger` -> `default` /
  `destructive`. Button's default stays `secondary`. `Button.size` takes `default` (same as `md`).
- Tones: `Badge` `muted | brand | info | success | warning | destructive` (default `muted`), `Banner` and `NoticeCard`
  `info | success | warning | destructive`. Old words: `neutral` -> `muted`, `danger` / `error` -> `destructive`.
  `NoticeCard` action `style` also takes a Button variant.
- Deprecated, removed in 0.30: `kind` and the old tone words still work, with one `console.warn` per instance
  naming the new word. The word in effect: `resolvedVariant` / `resolvedTone`.
- In-repo uses, the gallery and tests use the new words. Tests: tst_buttonapi (new words never warn, the alias
  mapping and its one warning).

- Charts in a row line up: `LineChart` / `BarChart` keep the legend row when the legend is hidden (a single series),
  so a line chart with a legend beside a one-series bar chart share their plot top and baseline (they were 13 px
  apart in ChartEffects). New `legendSpace` (default true); `legendSpace: false` collapses the row as before.
  `ChartLegend.rowHeight` is one line of entries.
- `Sparkline`'s area fill closes on its baseline (minValue) instead of the item's bottom, so the padding the charts
  outset it by is no longer tinted under the 0 axis.
- `TopologyLink`'s flowing dots run only while the link is visible and reduced motion is off (they ran on a page
  PageHost had cached and hidden when the link was used outside TopologyGraph); under reduced motion no dots.

## 0.30.0

Scrolling, for HX-MiteMite (its pages scrolled slowly, took no middle button, and showed no bar). Existing uses
keep their behaviour except the two defaults noted.

- `ScrollArea`: a Flickable for any content (children go into a body as wide as the area) with `HxSmoothScroll`,
  middle-button autoscroll and vertical / horizontal `ScrollBar`s in one item; `horizontal` also scrolls sideways,
  `autoHideBars` brings back bars that show only while scrolling. Gallery: 布局原语 has a ScrollArea demo. Test:
  tst_smoothscroll scrollArea*.
- `HxSmoothScroll.acceleration` (default on): a notch within 90 ms of the last one in the same direction moves
  farther, 0.5 notch more per notch of the streak, up to 4 notches; high-resolution wheels count in fractions of a
  notch, a pause or a turn ends the streak, the touchpad stays 1:1. Default change: fast spins go farther than
  before. Tests: fastNotchesAccelerate, slowNotchesStayOneNotch.
- `ScrollBar` stays shown (quieter, 0.6 opacity) while the content overflows, and brightens while the view moves
  or the bar is hovered. Default change: bars used to hide at rest; `autoHide: true` keeps that.
- `SettingsPage`'s section list has a scroll bar.

## 0.29.0

HX-UI 2.33.0 tokens and components (#70). 0.27.0 and 0.28.0 were never tagged; their changes ship in this release
and are folded in below as they were.

### HX-UI 2.33.0 tokens (#71)

HX-UI tokens 2.8.0 → 2.33.0 (#70). `tokens/hx-ui-tokens.json` is HX-UI 2.33.0's `dist/tokens.json`; the colours of
the default theme and the six accent skins did not change, so existing apps look the same. Everything below is new
and opt-in.

- Seed skin (HX-UI 2.32 / 2.33 `data-skin="seed"`): `Theme.skin: "seed"` derives every colour from 14 seeds per mode;
  `Theme.seeds` takes `{dark: {...}, light: {...}}` (or one set for both), each either the three inputs
  `{bg, fg, accent}` or any of the 14 seeds by HX-UI's names; `Theme.seedContrast` 0..1 as `--hx-contrast`.
  `src/cpp/theme/seedtheme.cpp` is a line-for-line port of HX-UI `src/hooks/seed-theme.ts` (formula hx-ui-seed/2),
  exposed as `HxThemeEngine.seedTokens / seedsFrom3 / seedPalette`; the chart series use HX-UI 2.33's fixed
  categorical palette (a near-grey accent gives way to its indigo, `Theme.chart1`).
- Type scale: `Theme.textDisplay / textTitle / textHeading / textBody / textSmall / textMicro` (HX-UI 2.30, px) with
  `trackingDisplay / trackingTitle` (em; `Theme.tracking(em, px)` for `font.letterSpacing`).
- Base UI size: `Theme.fontSize` (HX-UI 2.32 `--hx-font-size`): 0 keeps today's sizes; set, `fontCaption` …
  `fontDisplay` all move by the same difference.
- `Theme.radius3xl` (28), `Theme.durSettle` (400, 0 under reduced motion), `Theme.blurGlass` (18),
  `Theme.shadowSoft / shadowFloat` (layer lists per theme).
- Window material (HX-UI 2.32 `data-material`): `Theme.shellMaterial` flat / paper / glass / relief / solid gives
  `Theme.shell` (sheet gap, radii, blurs, alphas, shadows of that level, `Theme.shadowLayers()`); `Card` takes its
  radius from it while set. Unset (default) nothing changes.
- New colour tokens read as Theme colours: `canvas`, `codeBg`, `spectrum1` … `spectrum7`.
- Gallery: new page HX-UI 令牌 (seed skin with its default and a near-grey accent, chart palette, materials, base
  size, type scale, radii, blur, shadows); shots tokens-seed, tokens-seed-grey. Tests: tst_theme checks every seed
  token against tokens.json's `seed.derived` (both modes), the seed skin on Theme, the type scale, base size,
  material, radius 3xl, settle, blur and shadows.

### HX-UI 2.33.0 components

- Material skins quiet and multica (#73): `Theme.skin: "quiet" | "multica"` lays `tokens.json` `skins.<name>` over the
  theme's palette (accent, link and charts stay the theme's; shadows from `shadow.skins`). What tokens cannot carry is
  `SKIN_MATERIAL` in tools/gen_theme.py (capsule controls, card / popup / dialog radii, inner highlight, wells, segment
  thumb, switch knob, multica's surface edge / hover / tooltip), read through `Theme.controlPill`,
  `Theme.skinValue(key, fallback)` and `Theme.skinShadow(key)` by Button, TextField, ToggleSwitch, SegmentedControl,
  Badge, Card, PopupSurface, Dialog, Menu, MenuItem, SearchPicker and Tooltip. New `ShadowLayers` draws HX-UI
  box-shadow layers. The default skin is unchanged. Gallery: 皮肤 page, shots skins-quiet / skins-multica. Test:
  tst_theme materialSkins.
- `FileIcon` / `FileIcons` (#74): VS Code file icon themes as in HX-UI 2.28 (fileNames, then fileExtensions longest
  first, then languageIds; folderNames(Expanded); the `light` section on a light theme; semantic kinds).
  `FileIcons.theme` loads any icon theme JSON from disk; the default is the bundled Material Icon Theme 5.41.0 (MIT,
  1199 SVGs in third_party/material-icon-theme/, `qrc:/hxui/file-icons/material/`, see NOTICE). Rendered through Qt's
  svg image plugin (no new link dependency). Gallery: 文件图标 page. Test: tst_fileicons.
- Window material in `AppWindow` (#75): with `Theme.shellMaterial` set, the sidebar sits on the shell floor
  (`Theme.canvas`) and the title bar, content and workbench float in a new `ShellSheet` with the material's gap,
  radius, edge, top highlight and shadow (`ShellSheet.Rim` trims the content corners). `AppWindow.sheetGap: 0` gives
  HX-UI's flat look. Card takes `--hx-elevation-card`, PopupSurface `--hx-elevation-float`. Edge grips moved to
  `ResizeEdges`. Unset, the layout is unchanged. Not yet: paper's noise, glass's translucent sheet and popup blur over
  a wallpaper, clipping content to the sheet radius. Gallery: 皮肤 page 窗口材质 row, shots
  shell-material-{flat,relief,solid,quiet}. Test: tst_sidebar shellMaterialSheet.
- `Toolbar` (+ `ToolbarButton`, `ToolbarSeparator`, `ToolbarSpacer`, #72, HX-UI 2.32 toolbar.tsx): one Tab stop for
  the bar; Left / Right (Up / Down vertical), Home / End, wrapping, across buttons and segmented controls, nested rows
  included; a search field keeps its own Tab stop and arrows; variants default / outline / muted (`fill` =
  `--hx-toolbar-bg`). `SegmentedControl` now passes Left at the first / Right at the last option on to its parent.
- `PageHeader` (#72, HX-UI 2.31 page-header.tsx): title (heading level 1-3), subtitle, `leading`, actions that never
  shrink, narrow mode under 640 px (`subtitleNarrow: "hide"`), `sticky` with a 72 % fill over a `Theme.blurGlass`
  blur of the `backdrop`.
- `OptionSelect` (+ `OptionSelectRow`, #72, HX-UI 2.31 option-select.tsx): an options array whose values keep their
  type (`""` is an option, `null` is none, `1` ≠ `"1"`), groups in first-seen order, disabled options, type-ahead
  (`textValue`), sizes sm / md / lg, icon, placeholder, opens upward without room below. Not ported: `ToolbarLink`,
  `position: "item-aligned"`, form `required`.
- Gallery: 工具条与页头 page, shot toolbar-option-select. Test: tst_toolbar.
- `Metric` (#76, HX-UI 2.32 metric.tsx / metric-model.ts): label (+ icon), mono value + unit + sparkline, delta with
  arrow, hint; `variant` card | plain, `size` sm | default | lg, `tone`, `trend` + `invert` + `deltaTone`,
  `sparkColor` (`--hx-metric-spark`); `sparkPath` gives the same strings as HX-UI's checks. `MetricGroup`: auto-fill
  equal columns of at least `minColumnWidth` (160), gap `Theme.space3`, a row shares its height.
- `Timeline` (#76, HX-UI 2.32 timeline.tsx): items { title, text, time, who, tone, iconName, live }, `density`,
  `timePosition` end | start, `toneLabels`, `dotColor` / `railColor`; the live ring pulses (off under reduced
  motion). Icon arrow-down-right. Gallery: 指标与时间线 page, shot metric-timeline-alt. Test: tst_metric.

### HX-IDM upstream (#58, was 0.28.0)

Parts HX-IDM had to build or patch locally, upstreamed (HengXin666/HX-IDM#1, #57). `Sidebar.appIconRound` from the
same batch already shipped in 0.26.0. All additions are opt-in; existing
uses look and behave as before unless noted.

- `SegmentMap.highlight` (a segment index, -1 none) boxes that segment at its true byte offsets (begin / total of
  the width, the scale the cells are stretched to; kept inside the map, overhangs the bar by 3 px), and read-only
  `hoverIndex` is the segment under the pointer, found from the pointer's byte offset rather than the cell's start.
  Bars of segments only (`rows: 1`); -1 for pieces. `segmentAt(offset)` is public. For linking a map with a
  segment table.
- `SegmentTable`: one row per segment (connection), columns # / 起始 / 已下载 / 长度 / 速度 / 状态 (`segments: [{ begin,
  end, done, state, speed }]`, end < 0 reads 未知). 状态 is coloured text from `stateNames` in SegmentMap's state
  colours; `label` / `speedLabel` format bytes and speeds; column widths are properties. `highlight` lights a row,
  read-only `hoverRow` is the row under the pointer: bind them to a SegmentMap's `hoverIndex` / `highlight` and
  hovering either side shows the other. Every row is laid out (no inner scroll).
- `SegmentLegend`: one legend shared by the maps of a view: 已下载 / 正在写入 / 较慢 / 失败 / 未下载 / 部分写入 for
  segments (较慢 and 失败 only while a segment is in that state, `adaptive: false` for all), 已有 / 部分 / 缺少
  for pieces (`pieces: true`). `partial` explains the lighter cells where a segment starts or stops inside a cell.
- Gallery: 下载 has a SegmentTable linked with its SegmentMap and a SegmentLegend; the downloads-hover shot pins
  segment 4 on both. Tests: tst_downloadviews segmentTable, segmentLegend.
- `TimePicker`: a time of day (24 h) on an outline Button showing HH:MM; the popup has an hour grid and a row of
  `minuteChoices` (a current minute not among them is added). Up / Down step by `step` minutes (wrapping at
  midnight), PageUp / PageDown by an hour, Space / Enter open, Esc closes and gives focus back; `picked(hour,
  minute)` fires once per change, never for a host write. `set(h, m)` normalises, `stepBy(min)`, `open()`.
- `WeekdayPicker`: days of the week as chips (0 = 周日 … 6 = 周六, as cron counts), Monday first (`firstDay: 0` for
  Sunday first), `days` kept in display order, at least `minimum` days on (default 1), `picked(days)` per toggle.
- Gallery: 按钮与输入 has a 定时下载 row with both; new shot time-picker (popup open). Test: tst_pickers.
- `TransferRow` says only what the host knows: `statusText` / `statusTone` replace the tag's words and tone (the
  built-in 连接中 is only a default), `sizeText` replaces the size line, `indeterminateBar: false` leaves an empty
  track instead of the running bar while the size is unknown (default `true`, as before), `extraActions` holds the
  host's own buttons (shown before pause / folder / more, same fade), `defaultActions: false` drops the built-in
  three. Its strings now go through qsTr. Gallery: a 解析链接 row, 复制链接 on every row. Test: transferRowHonest.
- `FileTreeModel.sortOrder`: `FoldersFirst` (default, as before) or `LargestFirst`: every level by size, largest
  first, a folder by the total under it and mixed with the files (ties keep the input order), so the biggest file
  of a torrent is on top. Switching re-sorts in place (layoutChanged with persistent indexes: open folders, the
  current row and checks stay). `FileTreeSelector.sortBySize` sets it. Gallery: 新建下载 has a 文件夹在前 / 最大的在前
  switch. Tests: tst_downloadmodels sortLargestFirst, tst_downloadviews fileTreeSelector.

Fixed

- `Icon` under the software scene graph (offscreen screenshots, `QT_QUICK_BACKEND=software`, machines without a GPU)
  painted even when it lay wholly outside an ancestor's `clip` (hover buttons of rows scrolled out of a list showed
  through). Cause, in Qt 6.8: a Shape draws through a `QSGRenderNode`; `QSGSoftwareRenderableNode::renderNode` does
  not skip a render node whose dirty region the clip has emptied and passes that empty region as its clip, and the
  Shape's software renderer treats an empty clip region as no clip. A node partly inside was clipped correctly. On
  the software backend the icon is now drawn by a `Canvas` (an image node, clipped normally; repainted only when
  name, size, colour or stroke change); GPU backends keep the Shape. `softwareFallback` says which is used.
  Test: tst_icon (a software-backend window: nothing drawn below the clip, the inside icon and the visible half of a
  straddling one drawn, recolour repaints).

### SearchPicker (#69, was 0.27.0)

`SearchPicker` (#68): the anchored, searchable floating list hx-pxy built for itself in its rule topology page
(TargetPicker: Popup + PopupSurface + SearchField + LatencyPill), made generic so apps pin it instead of copying it.

- Opens beside its anchor (`openAt(item)`): below when `preferredHeight` fits, else on the roomier side with a shorter
  list (never under `minimumHeight`), left or right edges lined up (`edge`), clamped `margin` from the window; `place()`
  is the same placement without opening, `upward` says which side it took.
- Search line with a debounced `searchChanged(text)` (`debounce` ms, 0 = every key) for a server-side query; opening
  clears it (and says so when it held text); `setQuery(text)` types into it.
- Model-driven, virtualised `ListView` (QAbstractItemModel / ListModel, or a JS array without sections): `textRole`,
  `sectionRole` section headers, the current row's check mark by `keyRole == currentKey` or a bool `currentRole`;
  10 000 rows make only the rows in view.
- Up / Down / PageUp / PageDown move, Enter picks the highlighted row (the first when none is), Esc closes, a click
  picks; `picked(index, row)` with the row's roles.
- `loadMore()` when the list reaches its end while `hasMore` (not while `loading`, also when Down runs past the last
  row); a spinner row at the end while more is coming; `loading` with nothing yet shows a spinner, nothing found an
  `EmptyState` (`emptyText`, or `errorText` with an alert icon).
- Slots: `leading` / `trailing` per row (a `property var row` / `property bool current` on the slot's root is fed the
  row, e.g. a LatencyPill), `header` / `footer` above the search line and below the list.
- Gallery: 搜索选择 page, 10 000 rows behind a fake paged server; shots search-picker-open / -up / -empty in both themes.
  Tests: tst_searchpicker (placement, debounce, keys over 10 000 rows, load more, empty / loading).

## 0.26.0

Theme switches, the blur switch and typing in the gallery (#64, closes #63):

- One snapshot per theme change: `Theme.restyling` (generated by tools/gen_theme.py) zeroes every `dur*` while
  `ThemeTransition` applies a change under its frozen frame, so per-item `Behavior on color` land at once and only the
  wave / cross-fade moves. New `ThemeTransition.crossFade(change)`; ThemeEditor presets, material, density, motion,
  translucency and reset go through it, as do the gallery palette's commands and 应用外壳's 半透明侧栏.
- Gallery inspector builds its rows once per change (`Qt.callLater`) instead of once per changed Theme value (~15x).
- Blur switch: `vibrancy` needs a real compositor blur (`HxBackdropBlur.available`, or `HXUI_FORCE_BLUR=1`, which now
  holds on every re-check and works without KWindowEffects). `backdropBlur` defaults on: compositor blur, else the
  wallpaper-sampled glass; off = opaque tint. The window is never left see-through.
- Sidebar / content divider 12 % ink in light, 8 % in dark (was 7 / 5.5).
- Typing: gallery/imenv (as HX-Island #103) asks for `QT_IM_MODULES=wayland;fcitx` on Wayland and pins the wayland
  platform; the gallery AppImage bundles fcitx5-qt's plugin built with `ENABLE_X11=OFF`, xcb and its files are
  stripped, the smoke test checks the `[ime]` line. tst_imenv.
- tools/bench-theme.qml (`hxui-gallery --qml tools/bench-theme.qml`).

Download components on the modern UI (for HX-IDM's move onto it; ported from feat/download-components, #39, which
was never released on top of 0.16.0):

- `SegmentMap` (segments / pieces onto cells, `HxSegmentCells`), `SpeedGraph` (on AreaChart, so it carries
  ChartEffects), `TransferRow`, `FileTreeSelector` (tri-state over `HxFileTreeModel`, smooth scroll from TreeList),
  `DropZone`; `HxUtil.formatSpeed / formatEta / etaSeconds / fileKind`; icons file-archive, file-play, file-code,
  file-image, magnet, disc, file-down, arrow-down-to-line.
- `Sidebar.appIconRound` (default true): false shows an app icon that is already a rounded square without the circle
  crop (HX-IDM reached into the header Avatar for this).
- Gallery: 下载 and 新建下载 pages. Tests: tst_downloadmodels, tst_downloadviews, tst_util's new helpers.

Updater: no more exhausted GitHub API quota (#62):

"GitHub 接口达到访问次数上限" in the apps: the unauthenticated API allows 60 requests an hour per exit IP, the owner's
proxy exit is shared (`/rate_limit` read 0 of 60 left), and `HxReleaseNotes` (更新日志) asked `/releases` on every
refresh. Fixed in HxUpdateCore; no API change for consumers.

- `HxReleaseNotes`: page 1 is asked with `If-None-Match` (a 304 costs no quota); a rate-limited answer falls back to
  `github.com/<o>/<r>/releases.atom` (no API quota) merged over the cache, with the reset time in the message.
- `HxUpdater`: releases.atom, then the `releases/latest` redirect, then the API; a feed that failed because nothing
  answered stops at 网络不通 instead of spending the API quota. The API is kept for pinned URLs, tokens and monorepo
  prefixes.
- Both remember a rate-limited answer (`Retry-After`, else `X-RateLimit-Reset`) in `$XDG_CACHE_HOME/hxui/github-api.json`,
  shared by every HX app behind the same exit IP, and do not ask the API again before then.
- Messages tell 网络不通 (no server answered) from the quota ("GitHub API 额度用完 …, HH:mm 后恢复") and other HTTP errors.
- `HXUI_GITHUB_BASE` points github.com and the API (`<base>/api`) at a mock; tests/mock_github.h is that mock.

## 0.25.0 (modern-ui, phase 1)

- `Icon` beside text centres on half the font's unrounded cap height (`HxUtil.capHeight`) instead of FontMetrics'
  pixel-rounded `tightBoundingRect("H")`, which put icons up to 0.6 px high at 1.6 / 1.7 with Noto Sans / Noto
  Sans CJK SC (tst_iconalign on CI: worst -0.61 px).
- `PageHost`: keyed pages with a Codex-like switch (crossfade + 12 px rise, direction from `order`, render-thread
  animators, Theme.durBase / easeOut, reduced motion instant). New pages incubate asynchronously, `incubateBudget` ms a
  frame (`HxUtil.incubateFor`), and get two frames at opacity 0 before motion starts; the last `cacheSize` pages stay
  alive hidden; `transitioning` gates heavy work. The gallery's page area uses it (owner desktop: worst frame per
  switch median 62 -> 13 ms, switches with a frame > 20 ms 31/32 -> 4/32, new page moving 44 ms after the click;
  `hxui-gallery --bench-switch N`). A Page inside a PageHost skips its own entry fade.
- `Staged`: a Loader for a heavy block of a page that builds it after the switch has settled, stage n 2n frames later
  (asynchronously), so a page shows its first screen at once and fills in below; synchronous (at once) in a PageHost
  with `asynchronous: false`.
  Gallery: 图标 builds its wall in blocks of 48, 应用外壳 and 自动更新 stage their lower sections, 命令面板 makes its
  file palette on first open (CI AppImage, offscreen, 8 switches each,
  median worst frame: 图标 19.1 -> 12.5 ms, 应用外壳 21.9 -> 19.9, 命令面板 27.6 -> 24.9, 自动更新 33.7 -> 16.6).

Effect primitives (shader / glass / motion), opt-in, on under the liquid material; HX / Frosted / Vetta stay flat:

- Theme spring tokens `springSnappy / springSmooth / springBouncy / springGentle` ({ settle, ratio, spring, damping },
  settle 0 under reduced motion; tools/gen_theme.py SPRINGS). `SpringValue` gains `dampingRatio` (underdamped,
  overshoot + ring inside the settle envelope), `preset` and `snap()`. `SpringBehavior` (a Behavior on a Theme spring).
- Theme switches `liquidFx` (material liquid), `rippleStyle` (ink | distort), `lensFx`, `prismFx`, `mergeFx`.
- `GlassLens` (shaders/lens.frag: magnify + rim refraction + RGB split of any source rect): SegmentedControl thumb,
  TabBar `lens: true`, Slider knob, Sidebar's selection (springs from row to row, refracting the rows).
- `PrismEdge` (shaders/prism.frag: chromatic liquid-metal rim): SegmentedControl, ButtonGroup's current button.
- `MergeGroup` (shaders/merge.frag: SDF smooth union of up to six capsules): SegmentedControl's liquid thumb (fast
  lead + slow trailing drop), ToggleSwitch's liquid knob, ButtonGroup. New `ButtonGroup` (pressed widens and squares,
  neighbours give room, total width kept).
- `Distortion` (shaders/warp.frag, a layer effect only while active): press waves and a bulge. Ripple `mode`
  "distort" (Theme.rippleStyle): a light wave on press, a stronger one on release the longer it was held (or the
  pointer pressure).
- `WaterSurface` on `HxWaterField` (CPU ping-pong height field, drop() / wake() / beat; stops when calm; GPU:
  shaders/water.frag refracts a backdrop, software: sheen): Card and LiquidSurface `water: true`, `beat`.
- `Reactive` (level -> spring -> scale, glow, bulge): Button / IconButton `level`.
- Menu `liquid` (LiquidGlass surface, springs out of its trigger, `origin`); MenuPopup springs under liquidFx;
  Slider's elastic track (bent under the held knob, springs back); `HoldButton` (hold to confirm, rising liquid).
- Gallery page 特效; tests/tst_fx.cpp.

Interaction / transition primitives (gallery 交互过渡):

- AnimatedContainer: any content; its size springs to the content's implicit size (Theme.easeSpring, durBase) and
  slide(±1) plays a level change. MenuPopup unfolds submenus level by level with it; CommandPalette items take
  `children` (drill in with Enter, back with Backspace / Esc, a breadcrumb chip) and the panel's height follows.
- SafeTriangle: a submenu stays open while the pointer heads for it diagonally; built into Menu (so ContextMenuArea),
  MenuItem ignores hover while aiming.
- SnapGuides (magnetic edges / centres with accent guides; SplitPane `snapRatios`) and SplitGrip (the divider look:
  hairline, glowing bar on hover, brand while dragged; SplitPane draws with it, any SplitView takes it as `handle`).
- ExpandTransition: anchor-origin morph, as a Popup enter / exit or an in-place geometry morph. Dialog and
  CommandPalette take `motion: "expand"` + `origin`; SearchField's new `expandedWidth` / `filters` / `suggestions`
  panel grows out of the field; MorphPill is a glass capsule that morphs into a panel (a live chart) and back.
- Genie: the macOS minimise as a popup enter / exit (ShaderEffect + GridMesh vertex shader, shaders/genie.vert);
  Dialog / CommandPalette `motion: "genie"`, or Theme.popupMotion for all of them. Software renderer: scale fallback.
  tools/genie_emu.py renders its frames in numpy.
- Toaster `stacked: true`: toasts pile behind the newest and spring open into the list under the pointer.
- Keycaps and CommandPaletteRow split out of CommandPalette. tests/tst_motion.

Data and audio effects (the X list #9-#11) and the last Codex gaps:

- `ChartEffects`: one effect layer every chart carries (LineChart, AreaChart, BarChart, Histogram, ScatterChart,
  BoxPlot, DonutChart, RadialGauge, RadarChart, Heatmap; a Sparkline takes it by hand): a crosshair whose dot snaps
  onto the nearest mark and glides along the curve with a value pill, a light sweep that inks the marks in when first
  shown (shader `chartfx.frag`, GPU only), hover glow near the pointer, and a particle morph (`HxParticleField`,
  C++) when the data is swapped (a live series ticking never morphs). Each part switches per chart
  (`effects.particles: false`) and for every chart through Theme (`chartCrosshair`, `chartReveal`, `chartHoverGlow`,
  `chartParticles`). Nothing runs while idle; reduced motion lands on the end state.
- Audio: `HarmonicWaves` (layered harmonic waves on bass / mid / treble, `HxWaveLayers`), `ConcentricRings`
  (activity rings, static or live from the analyzer), `WaveformSeekBar` (the track's waveform as a seek bar,
  `HxAudioAnalyzer.trackPeaks(n)`), `DecodeText` (monospace decode on change).
- Theme primitive `chrome` (codex | vetta; CHROME table in tools/gen_theme.py): `titleBarHeight` (Codex 36 + 8 =
  44 px bar, Vetta 44 + 8 = 52), `titleContentOffset`, `windowButtonOpacity` (Codex: full ink), `segmentStyle`,
  `composerFill` (Codex light: white on white). Only the Vetta preset uses vetta chrome.
- SegmentedControl `style: "plain"`: Codex's Local / Worktree / Cloud switch (no track, hover pill, the chosen label
  brighter); the replica shows one under the composer under Codex's chrome. SidebarItem `thread`: a top-level thread
  row's icon is as quiet as a tree child's. tools/compare_codex.py measures all of these.

Codex alignment and the thread icon:

- Icon `message-circle-lines` (Lucide message-circle + two text lines, tools/gen_icons.py COMPOSED) replaces the square
  bubble on thread / chat rows. Chrome icons use Lucide's stroke 2 (the 1.5 / 1.6 overrides in SidebarItem,
  SidebarSection, SidebarSwitcher, TitleBar, TitleBarButton, WorkbenchTabs are gone; measured against Open Vetta).
  Tree-child icons are quieter (glassLabelFaint, glassLabelSecondary when selected). tools/audit_icons.py.
- TitleBar is flat under every material (no LiquidSurface capsules; this also brings back title actions, which the
  capsule wrapper hid); TabBar / WorkbenchTabs lose their liquid strip; LiquidSurface drops its glow band and inner
  shadow. TitleBarButton defaults to kind "ghost" (plain icon). HX light sidebar 96 % (Codex's is neutral).
  tools/compare_codex.py + gallery shots replica-codex / controls-codex.

Sidebar vibrancy on KDE Plasma (Wayland) and Liquid Glass:

- `HxBackdropBlur.available` is no longer CONSTANT: on Wayland KWin's blur manager global binds after a roundtrip,
  so the first answer (read while QML loads) was false and AppWindow never turned vibrancy on. It is re-read after
  start and on expose (NOTIFY), and the region is handed to KWindowEffects even before (it installs it later).
  `HXUI_FORCE_BLUR=1` forces it for compositors that blur translucent windows anyway.
- `hxui::prepareTranslucency()`: default alpha-8 surface format and `QQuickWindow::setDefaultAlphaBuffer(true)`
  before the first window (gallery calls it; `HXUI_TRANSLUCENCY=0` skips).
- Theme primitive `material`: `solid` (no see-through glass) | `frosted` (default) | `liquid`; presets `Frosted`
  (Vetta colours, ~70 % tint) and `Liquid Glass` (~45 % tint, liquid). Vetta stays faithful (96 %, nearly opaque).
  ThemeEditor: 侧栏材质 and 玻璃着色 rows. New tokens glassSpecular, glassLensTint, glassLensTintLight.
- `LiquidGlass` (ShaderEffect, shaders/liquidglass.frag): blur, rim refraction by the rounded-rect SDF, chromatic
  fringe, luminance-adaptive tint, specular rim, soft shadow; for floating toolbars, segmented controls, composers.
  Glass adds it (rim, and lensing of the wallpaper tier) with material `liquid`. Gallery page 液态玻璃.

Audio visualisation (real audio instead of fake waves):

- `HxAudioAnalyzer` (C++, src/cpp/audio): Hann-windowed 2048-point FFT every 512 samples (~86 frames/s), N
  log-spaced bands (8-256, default 64) with a +3 dB/octave tilt, slow AGC, fast attack / `smoothing` release, peak
  caps with hold + gravity; spectral-flux onsets with an adaptive median + k·MAD threshold for kick (40-120 Hz),
  snare (180-400 Hz with 2-5 kHz) and hi-hat (6-12 kHz) -> `kick` / `snare` / `hihat` envelopes, `beat` /
  `beatPulse`, `bpm`; `rms`, `bass` / `mid` / `treble`, a zero-crossing-triggered `waveform`. Inputs: `feedPcm()` /
  `feedBytes()` (lock-free ring, any thread), `source` (WAV / MP3 / FLAC via bundled dr_libs) or `loadDemo()`
  followed by `position` or the built-in silent clock (`playing`), optional `attachPlayer(QMediaPlayer)` when built
  with Qt Multimedia. Publishes at most once per ~16 ms tick, idle when nothing moves or `active: false`.
- `HxSpectrumItem` (one geometry node, vertex colours; software scene graph paints the same triangles): Bars,
  Mirror, Center, Radial, Wave, RadialWave.
- New QML: `SpectrumBars`, `CircularSpectrum` (Bilibili-style ring around a cover that swells on kicks, slow spin,
  inner waveform ring), `Oscilloscope`, `BeatPulse`. `LevelBars` gains `analyzer` (old API unchanged).
- Gallery 音频可视化 page (silent playback of a synthesised 120 BPM track, 打开文件…, band count / smoothing /
  style); the 灵动岛 page's song bars follow the analyzer.

Smooth scrolling:

- `HxSmoothScroll` (C++ attached object, `HxSmoothScroll.duration: Theme.durBase`) on every scrolling view of the
  library (Page, SettingsPage, Workbench, Sidebar, CodeEditor, CommandPalette, DataTable, DetailList, TreeList,
  ThumbnailGrid, TaskPanel, NoticeStack, PathBar completions, VerticalTabBar): a wheel notch eases
  wheelScrollLines × 40 px on a critically damped spring (no overshoot, rapid notches accumulate), touchpad pixel
  deltas apply 1:1, Shift+wheel scrolls sideways, Ctrl+wheel is left to zoom handlers, a nested view hands the wheel
  on at its edge, reduced motion jumps. Drag / touch flicks tuned (deceleration 4000, max velocity 7000).
- `ScrollBar` shows while the view moves by wheel; reused rows / cells (DetailList, ThumbnailGrid, DataTable,
  TreeList) take their new row's colours at once instead of animating from the previous row's.

Redesign foundation (#56): runtime theme primitives, layout primitives, a quieter app shell, a grouped gallery.

- `HxThemeEngine` (C++ singleton, `Theme.engine`): primitives per variant (surface, ink, accent, contrast, radius,
  density, motion, translucentSidebar, fonts, semantic colours) -> every Theme value, derived in OKLab; presets HX
  (default), Paper, Graphite, Midnight, High Contrast; `hxui-theme-v1:` share strings and JSON files with validation;
  QSettings persistence. `Theme.qml` stays generated and keeps every existing property name.
- Look: neutral greys (#181818 dark, white light), one blue accent instead of indigo; radii 6 / 8 / 10 / 12 / 16;
  durations 120 / 200 / 320 ms; spacing and control heights follow density.
- New: `Section`, `Inset`, `Divider`, `Stack`, `Slider`, `Workbench`. `SplitPane`: `collapsed`, `collapseSide`,
  `settingsKey`.
- `AppWindow`: `sidebarMotion` reflow (default, width animation) | overlay (previous behaviour), `workbench` /
  `workbenchOpen`, `titleCrumbs`, `commandPalette` + Ctrl+K (`commandPaletteRequested`), translucent sidebar.
  `Sidebar`: quiet header, no border (`divider` opt-in), `managed`. `SidebarItem`: selected = soft fill, no bar.
  `TitleBar`: `crumbs`. `Page`: centred column capped at `Theme.maxContentWidth`, fade + 8 px rise on creation,
  20 px titles. `Card`: default variant `soft` (no border); `outline`, `filled`, `ghost` kept, `plain` added.
- Gallery: 布局 / 组件 / 面板 / 整体 groups, new 布局原语, 应用外壳 and 外观 (live theme editor) pages, inspector
  workbench, Ctrl+K page switcher.
- Tests: tst_themeengine; tst_theme follows the engine; tst_sidebar covers reflow and the workbench.

## 0.24.0

For HX-MiteMite's start time (HX-MiteMite #83): mounting the AppImage's squashfs took about 200 ms of every start.
Additions only; an install without the new option behaves as before.

- `packaging/hx-appimage-install.sh --extract`: unpacks the verified build to `APPS_DIR/.<App>/<ver>/` before the
  self test (which then runs the unpacked copy) and writes the launcher `APPS_DIR/.<App>/run`; `--desktop` points
  `Exec=` at the launcher. The launcher starts the unpacked copy of the build the symlink points at with `APPIMAGE`,
  `APPDIR`, `ARGV0` and `OWD` set as the AppImage runtime does, so the swap guard and HxUpdater see the AppImage;
  with no copy (after an in-app update) it starts the AppImage and unpacks it in the background. Unpacked builds
  other than the live one and the swap record's previous one are removed unless a process runs from them.
  `status` says whether the live build is unpacked.
- Tests: test_appimage_install.sh covers install, upgrade, prune, a failed self test, rollback and the launcher's
  fallback with fake AppImages that unpack.

## 0.23.0

For HX-MiteMite's 倍速 menu (HX-MiteMite #71): a speed set by a key (1.2x) was in no row and nothing was lit.

- `PlayerBar`: `speeds` defaults to 4x down to 0.25x (`[4, 3, 2, 1.5, 1.25, 1, 0.75, 0.5, 0.25]`, was 2x to 0.5x).
  A current speed that is none of them gets its own lit row, "自定义 1.2x" (`customSpeedText`, `%1` is the speed),
  placed by value; `speedEntries` is the list the popup shows.
- Tests: tst_playerbar covers the default rows and the 自定义 row at the top, middle and bottom.

## 0.22.0

For HX-MiteMite's 应用内更新 (HX-MiteMite #47, HX-UI-Qt #52): what changed between versions, readable in the app.
Additions only; existing updaters behave as before except `.old/` keeps 3 builds (was 1), as the install script.

- `HxReleaseNotes` (HxUpdateCore, QML type): the Release list of a repository, newest first, cached in the XDG cache
  dir and shown from there first; `between(from, to)`, `summary(from, to)` (changes merged by kind, each PR once),
  `floorVersion()`. Pure logic in `release_notes.h` (`parseReleases`, `releasesBetween`, `noteItems`, `summarize`).
- Versions: identifiers with the same letters and a number compare by the number (`0.1.0-r9 < 0.1.0-r10`,
  `rc2 < rc10`); `isPrerelease(v, revisionTag)`.
- `HxUpdater`: `revisionTag` ("r": `v0.1.0-r21` counts as a release, so the feed check offers it), `checkIntervalHours`
  (24, 0 = every start), `settingsFile` (an INI file for the preferences), `keepOld` (3).
- QML: `UpdateBanner` (有新版 / 下载进度 / 重启生效 / 重试, 稍后 hides it until the state changes), `ReleaseNotesView`,
  `ReleaseCompareView` (two version pickers, swap, back to 当前 → 最新), `MarkdownLabel` (Markdown with brand links).
- Gallery: 自动更新 shows the banner states and both views over a bundled release list; new shot update-compare.
- Tests: tst_releasenotes; tst_updater covers revisionTag, the interval in settingsFile and pruning to keepOld.

## 0.21.1

- Core-only as a sub-project configures again (#50). `-DHXUI_UPDATE_CORE_ONLY=ON` through FetchContent or
  `add_subdirectory` failed with "QTP0001 is not a known Qt policy": the non-top-level branch set that Qt Qml policy
  even though core-only never finds Qt6Qml. It is now set only when the Qt Quick library is built. Consumers can drop
  a `set(QT_KNOWN_POLICY_QTP0001 TRUE)` workaround.
- CI: a `consumer-core` job builds a minimal daemon-style project that pulls HX-UI-Qt in core-only with Qt 6.8.

## 0.21.0

Lossless upgrades for every HX desktop app and daemon (owner rule 2027-01-01, the HX- upgrade audit; #48). The
updater no longer needs Qt Quick, and the pieces the audit found missing in five apps are here once. QML users see
no change.

- `HxUpdateCore` (`HxUi::UpdateCore`): a static library on Qt6::Core and Qt6::Network with `HxUpdater`, the installer,
  version and GitHub helpers; `HxUi` links it and registers `HxUpdater` for QML (`QML_FOREIGN`).
  `-DHXUI_UPDATE_CORE_ONLY=ON` builds only this library, for daemons built without Qt Quick.
- `swap_guard.h`: a swap record `.old/<app>.swap.json` next to the kept previous build; `guardStartup()` counts
  unconfirmed starts of the new file and past the limit (2) restores the previous file, repoints the stable link and
  `.desktop` files and rejects the version; `confirmSwap()`, `rollbackSwap()`, `isRejected()`; `watchSwap()` and
  `regressions()` generalise hx-pxy's before/after health watchdog.
- `HxUpdater` writes the swap record after installing (`swapRecord()`) and does not offer a rolled-back version.
- `StateFile`: versioned JSON state. Corrupt files are moved aside, newer files are never overwritten (copy kept,
  save refused), unknown keys of a same-schema file survive, older files keep a `.pre-v<N>` copy, writes are atomic.
- `migrateSqlite()`: `user_version` migration chain, one transaction per step, `VACUUM INTO` snapshot before
  migrating (3 kept), newer databases untouched; header-only adapters for QtSql and the sqlite3 C API.
- `packaging/hx-appimage-install.sh`: the shared AppImage install / update / rollback script (checksum, type 2 magic,
  optional self test, versioned file + atomic symlink, 3 builds kept per app, swap record, `--unit` restart with
  automatic rollback). `HXUI_APPIMAGE_INSTALL_SCRIPT` names its path.
- Tests: tst_statefile, tst_migrator, tst_swapguard (each with an upgrade, downgrade, upgrade round trip or a
  rollback), tst_updater (record written, rollback, rejected version skipped; now linked without HxUi),
  appimage_install (the script against fake releases and a fake systemctl).

## 0.20.0

For HX-MiteMite's 最近播放 (HX-MiteMite #41): removing entries from a ThumbnailGrid. Additions only; existing
grids look and behave as before.

- `ThumbnailGrid.cellActionIcon` / `cellActionTip` / `cellActionTriggered(index)`: a small round button at the top
  right of the cell under the mouse (e.g. `x` for 从列表移除); the badge moves to its left. Its click is its own: the
  cell is not selected. Off ("") by default.
- `ThumbnailGrid.checkMode`: a 选择 mode. Every cell shows an empty tick; a plain click or Space toggles it,
  Shift+click adds a range, arrows move without selecting, double click does not activate (Enter still does) and a
  right click leaves the ticks alone.
- Gallery: 看图 has a 选择模式与行按钮 section; new shot viewer-check.
- Tests: tst_thumbnailgrid covers checkMode and the cell action.

## 0.19.0

For HX-Erabu's context menu (HX-Erabu #28): programs in 打开方式 with their own icons. Additions only; existing
menus look and behave as before.

- `Menu` entries take icons that are not Lucide strokes: `themeIcon` (a freedesktop icon theme name, drawn in its
  own colours; the Lucide `icon` when the theme lacks it), or an image in `icon` (an absolute path, `file:`, `qrc:`
  or `image://` url). Submenu rows too. `MenuItem.iconSource` (an image url, untinted, faded when disabled).
- `ThemeIcons` (C++ singleton): `source(icon)` turns a theme name into `image://hxui-theme/<name>` ("" when the
  theme lacks it), a path into a `file://` url, and leaves urls alone. Its image provider renders `QIcon` on the
  GUI thread whichever thread asks, and is added to the engine with the singleton.
- Icons: `scissors`, `clipboard-paste`, `undo-2`, `redo-2`, `text-cursor-input`, `replace`, `list-ordered`,
  `case-sensitive`, `app-window`, `square-terminal`, `command`; aliases `cut`, `paste`, `undo`, `redo`.
- Gallery: 文件's row menu has 打开方式 (programs with image and theme icons) and 剪切; new shot files-open-with.
- Tests: tst_menuicons (theme icon from a test theme, file and url icons, Lucide fallback, submenu rows, the
  provider's image, the new names).

## 0.18.0

A previous button for PlayerBar, the mirror of next (HX-MiteMite's 上一集). Off by default; existing bars are unchanged.

- `PlayerBar.showPrevious` / `hasPrevious` / `previousTip` / `previousRequested()`: a previous button between play
  and next, named as MediaControlBar's. `hasPrevious: false` greys it out on the first item instead of hiding it,
  so the row does not shift.
- `GlyphButton`: `prev-fill` glyph, `next-fill` mirrored.

## 0.17.0

For hx-pxy's listener repin dialog (per-row pick plus select-all). One addition and one stacking fix.

- `CheckBox`: checked, unchecked and partially checked (`checkState`, `tristate`), optional `text` label. A select-all
  header binds `checkState` to its rows; a click from partial or unchecked selects all, from checked none, and the
  binding keeps driving it. The check mark draws in left to right (a clip wipe, no per-frame script), the partial dash
  grows from the centre, the box dips while pressed, outline brightens on hover, disabled fades like `ToggleSwitch`.
  `Theme` tokens only (`brand` / `brandHover` / `brandForeground`, `textFaint` / `mutedForeground` outline); Tab focus
  ring, Space toggles. The first frame is already in its end state; reduced motion jumps there.
- `Dialog`: the one opened most recently stacks on top of every dialog already open. Before, dialogs kept overlay
  creation order. (The hx-pxy symptom of 改钉预览 showing under 一键体检 came from its screenshot run leaving the preview
  open between the dark and light passes, not from this.)

Fixed

- `Icon` under the software scene graph (offscreen screenshots, `QT_QUICK_BACKEND=software`, machines without a GPU)
  painted even when it lay wholly outside an ancestor's `clip` (hover buttons of rows scrolled out of a list showed
  through). Cause, in Qt 6.8: a Shape draws through a `QSGRenderNode`; `QSGSoftwareRenderableNode::renderNode` does
  not skip a render node whose dirty region the clip has emptied and passes that empty region as its clip, and the
  Shape's software renderer treats an empty clip region as no clip. A node partly inside was clipped correctly. On
  the software backend the icon is now drawn by a `Canvas` (an image node, clipped normally; repainted only when
  name, size, colour or stroke change); GPU backends keep the Shape. `softwareFallback` says which is used.
  Test: tst_icon (a software-backend window: nothing drawn below the clip, the inside icon and the visible half of a
  straddling one drawn, recolour repaints).

## 0.16.0

For HX-Erabu's 100 000-file folders (HX-Erabu #19). One addition; existing uses look and behave as before.

- `DetailList.setSelection(rows)` / `ThumbnailGrid.setSelection(rows)`: selects exactly these rows in one pass (rows
  outside the model and duplicates are dropped). A host that keeps a selection by its own key across a re-sort can put
  thousands of rows back at once; one `select(i, Ctrl)` per row copied and re-sorted the selection each time.
- `ThumbnailCell` makes its badge, selection tick and subtitle line only while they show. A grid creates every
  visible cell at once when a folder opens, and the unused tick (a `Shape`) was a large part of each cell.

## 0.15.0

File manager parts, for HX-Erabu's Arke-style rewrite (#31). New components, and opt-in additions to DetailList,
ThumbnailGrid and Menu; existing uses look and behave as before.

- `VerticalTabBar`: a column of tabs (icon + title, tooltip when elided), model driven: it only emits
  `activated(i)`, `closeRequested(i)`, `moved(from, to)` (once, on drop) and `newRequested()`. Hover × and middle
  click close, drag reorders (the rows make room), a trailing + row adds. Keys: Up / Down, Home / End, Ctrl+Up /
  Ctrl+Down move, Delete closes, Ctrl+Tab / Ctrl+Shift+Tab switch (`switchShortcuts: false` for a second bar);
  `indexAfterMove(i, from, to)`. A bound `currentIndex` keeps its binding.
- `SplitPane`: two panes with a draggable divider, `orientation`, `ratio` (+ `ratioEdited(r)`, so the owner can keep
  it in settings), `defaultRatio` (double-click / Enter), `firstMinimum` / `secondMinimum` (both shrink in
  proportion when the room is too small), `live: false` for heavy panes (a guide line, one resize on release).
  The divider takes Tab focus with a focus ring; arrows move it by `keyStep` (Shift 4x), Home / End to the ends.
- `TaskPanel`: file jobs with progress (-1 = indeterminate), detail line, state (running / paused / done / failed),
  `pauseRequested` / `resumeRequested` / `cancelRequested` / `undoRequested(i)`; `summary` + `overallProgress`
  header that folds the panel (`collapsed`). A progress tick updates the row in place.
- `PreviewOverlay`: Quick Look style preview (a centred panel over the window) with the file name, 打开 and close;
  the body is a slot. ← / → emit `previousRequested` / `nextRequested` (`hasPrevious` / `hasNext`), Esc or Space
  close, `toggle()`. Fades and scales with `Theme.dur*`; keyboard focus goes back to the view on close.
- `DetailList` / `ThumbnailGrid` (all off until used): `contextRequested(index, x, y)` (right click, Menu key,
  Shift+F10; -1 on empty space; a right click selects an unselected row first); in-place rename (`renameIndex`,
  `renamable` + F2, `renameCommitted(index, text)`; the base name is selected, Enter commits, Esc cancels; the editor
  scrolls with its row); `typeAheadRole` (type-to-jump); `acceptDrops` + `folderRole` + `dropOnIndex(index, urls,
  action)` with `dropIndex` highlighting the folder row; `keyRole` keeps the selection, current row and an open
  rename across resets, re-sorts, inserts and removes (one C++ pass, `HxModelScan`; 100 000 rows in a few ms);
  `spaceSelects: false` leaves a plain Space to the host (preview). DetailList: `columnWidths` +
  `resizableColumns` (header grips, double-click resets).
- `Menu`: `model` of entries (`id`, `text`, `icon`, `shortcut`, `enabled`, `separator`, `children`, `checkable`,
  `checked`, `danger`) after any declared items, `triggered(id)` for every entry including submenus. A Menu is now
  as wide as its widest entry (180 to 360 px), so long labels with a shortcut are no longer elided.
- Gallery: new pages 竖排标签, 分栏, 任务, 预览; 文件 and 看图 show the context menu, rename, type-to-jump and drops.
  New shots: preview-open, files-menu, files-rename, viewer-rename.

## 0.14.0

A quiet LatencyPill for grids full of dead nodes, and a ToggleSwitch knob fix. The default pill look is unchanged.

- `LatencyPill.quiet`: untested and timed-out pills become a calm grey outline (`textFaint` text, `border` outline,
  `hover` / `borderStrong` on hover) instead of the red 超时 pill; measured delays keep their tier colours. `calm`
  (read-only) says whether the quiet look is showing.
- `ToggleSwitch`: the knob is placed from the switch's own width, not its contentItem's (0 at creation), and slides
  only after creation, so a switch created checked no longer starts off the left edge and sweeps across.

## 0.13.0

Icons for system notices (HX-Island's volume, brightness, lock key, input method, power and Bluetooth pills). No API
changes.

- Icons (Lucide): `battery`, `battery-low`, `battery-medium`, `battery-full`, `battery-charging`, `plug-zap`,
  `bluetooth`, `bluetooth-connected`, `bluetooth-off`, `keyboard`, `languages`, `headphones`, `mouse`, `gamepad-2`,
  `sun-dim`, `arrow-big-up`, `arrow-big-up-dash`. Generated from lucide-static 1.90.0, which reproduces every
  bundled path byte for byte.

## 0.12.0

Weather icons, for HX-Island's weather page. No existing API changes.

- Icons (Lucide): `cloud-sun`, `cloud-moon`, `cloud-rain`, `cloud-drizzle`, `cloud-snow`, `cloud-lightning`,
  `cloud-fog`, `snowflake`, `wind`, `droplets`, `sunrise`, `sunset`, `thermometer`, `umbrella`, `map-pin`.
  Generated from lucide-static 1.97.0; the paths of icons already bundled are kept as they were.

## 0.11.0

A bar split into parts, for hx-pxy's node board (a proxy group's alive / dead / untested nodes).

- `SegmentBar`: `segments` ([{ label, value, tone | color }]), `thickness`, `gap`, `legend`, `label` (formats a
  value); read-only `total` and `hoverIndex`. Parts are proportional; a part of 0 takes no room and a tiny one keeps
  a dot. Hover lifts the part under the pointer and names it with its value and share. Widths ease with
  `Theme.durBase` when values change; reduced motion lands at once.
- Brand marks (Simple Icons): `firefox`, `googlechrome`, `nodedotjs`, so a desktop app using the board's consumer
  chips shows its own mark (keywords: firefox / 火狐, google chrome / chrome / chromium, nodejs / node js).
- Gallery: 反馈与浮层 shows SegmentBar with and without a legend.

## 0.10.0

Status views for checks and request paths (hx-pxy's 泄露检测). No existing API changes.

- `ChainFlow`: a left-to-right chain of hops, `model: [{ name, label, tone, iconName?, note? }]` with Badge's tones.
  A `danger` hop gets a tinted fill, a red border and a marker that pops onto its top edge; the link into it turns
  red and dashed; `note` sits under the hop in its colour. `flowing` runs dots along the links (a check in
  progress; off by default, nothing animates idle, reduced motion hides them). `interactive`, `currentIndex`,
  `clicked(index)`, focus ring, tooltips on elided labels.
- `CheckCard`: one check's verdict: `iconName`, `title`, `tone`, `statusText` (a Badge), `facts: [{ label, value,
  tone? }]` in mono, `detail` (up to three lines), `busy` (Spinner instead of the pill), `interactive` / `selected`.
  A tone strip runs along the top edge; tone changes animate.
- Gallery: page 检查与链路 (and `checks-flowing`).

## 0.9.0

The island morph springs: smoother, interruptible, one stage.

- `SpringValue` (C++, QML type): a number that follows `target` on a critically damped spring. `settleTime` (ms,
  within 1 % of the target from rest; 0 lands at once), read-only `value`, `velocity` (per second) and `running`.
  A new target mid-move keeps the current value and speed. Ticks on Qt's animation timer and stops at rest.
- `IslandShape`: width, height and radius follow their targets on SpringValue instead of a bezier
  NumberAnimation. No overshoot, width and height move as one stage (the same `settleTime`, Theme.durSlow x 0.8,
  for growing and shrinking), and a target that turns round mid-morph bends the motion from its current speed
  instead of restarting it. New read-only `settleTime`; reduced motion and `animated: false` land at once. `curve`
  stays for companion animations beside the shape.

## 0.8.0

Synced lyrics and the loop / shuffle icons, for HX-Island's music page.

- `LyricsView`: `lines` ([{ time, text }], seconds, sorted), `position`, `rows`, `anchor` ("top" or "center"),
  `fontSize`, `rowHeight`, `horizontalAlignment`, `color` / `dimColor`, `seekable`; read-only `current` (-1 before
  the first line) and `nextTime` (when the next line starts, -1 after the last); signal `seekRequested(seconds)` on
  a click on a line. The rows slide with `Theme.durBase`; reduced motion jumps.
- Icons: `repeat`, `repeat-1`, `shuffle`, `music` (Lucide `eighth-notes`).
- Gallery: 灵动岛 shows LyricsView on the black island with a position slider.

## 0.7.0

New components for file pickers and managers (HX-Erabu); one additive ThumbnailGrid property.

- `PathBar`: breadcrumb of an absolute path that turns into a text field. `segments` (absolute paths from the
  shown root to the current folder; each crumb shows its last part), `rootLabel` / `rootIcon` for the first crumb,
  `completer` (a function from typed text to paths), `placeholder`, `editing`; signal `activated(path)`; `edit(initial)`
  and `leave()`. Click a crumb to go there, click the empty part to type; Enter activates, Esc leaves, Tab takes the
  first completion, Up / Down move through completions. Long paths keep the current crumb in view.
- Icons: `layout-grid`, `panel-right`, `file`, `film`, `file-music`, `usb`, `folder-tree` (Lucide).
- `TreeList`: a lazily expanded tree over a QAbstractItemModel. Chevron, icon (`iconSource(index, label, expanded)`
  url, else Lucide folder / folder-open or `iconName`), display text; `reveal(index)`, `currentIndex`, signal
  `activated(index)`. Keys: Up / Down, Right expands or steps in, Left collapses or steps out, Enter / Space.
- `DetailList`: a virtualised list with an icon, a title and sortable columns (`columns`: role, title, width,
  align, sortKey); `sortKey` / `ascending` with `sortRequested(key, ascending)`; `dimRole` rows faded; selection
  and keys as ThumbnailGrid; `dragData(rows)` drags the selection out of the window.
- Fix: `Icon` redraws when its name changes in a delegate a ListView reuses (the curve renderer kept the old
  path, so a reused row showed the icon of the row it came from).
- `ThumbnailGrid`: `compactRole` draws rows whose role is true at half size and centred (file icons among
  photos); unset, nothing changes.
- `PathBar`: Tab moves focus on when there is nothing to complete; a click outside the completion list leaves
  edit mode.
- Gallery: 按钮与输入 shows a PathBar with completions; new page 文件 shows TreeList and DetailList.

## 0.6.1

- `ZoomPanView`: only user zooms animate (wheel, pinch, keys, double click, `zoomTo`, `fit()`, `fitMode`). New
  content (a new `contentWidth` / `contentHeight`, i.e. the next image) and view resizes land on the rest zoom at
  once, stopping any zoom still running, so flipping through images never pops or queues animations. The first
  fit on load no longer animates either. `animateContentChange: true` animates the content change as before.
- Behaviour change: a viewer that relied on the zoom animating to each new image's fit sets
  `animateContentChange: true`.
- Gallery: the 看图 ZoomPanView demo swaps between two image sizes and toggles `animateContentChange`.

## 0.6.0

Desktop notification cards outside app windows. No existing API changes.

- `NoticeHost` (C++, QML element): owns the notices (`model`, a list model: `key`, `title`, `text`, `icon`, `tone`,
  `actions`, `timeoutMs`, `keyboard`, `payload`, `state`, `shown`) and places one stack window. `post(notice)` (an
  existing key updates), `update`, `resolve(key, action)` (exactly once; `resolved(key, action, source)` with
  source `card` or `handoff`), `withdraw` (gone without an answer), `hide` / `reveal`, `hold` (a hovered timed
  notice waits), `stateOf`. Properties `corner` (top-right default), `screenPolicy` (active | cursor | primary),
  `margin`, `layerScope`, `handoff`, `handoffTimeout` (300 ms), `windowWanted`, `shownCount`, `wantsKeyboard`,
  `maxHeight`, `screenName`, `layerShell`.
- Placement: the screen is chosen each time the stack appears (active window's screen, else the cursor's, else
  primary; a cursor in a gap of a mixed-scale X11 layout picks the nearest screen) and kept while it is up; the
  corner is inside `QScreen::availableGeometry` (bogus available areas fall back to the geometry); re-placed on
  screen add / remove, geometry, available area and DPI changes; a stack whose screen goes away remaps on a fresh
  choice. Cards stack away from the corner (the oldest keeps it; `newestAtCorner` flips it), the window is
  clamped to the screen and the stack scrolls.
- Wayland: with LayerShellQt found at build time (optional, `HXUI_LAYER_SHELL`), a layer-shell surface anchored to
  the corner, exclusive zone 0 (the compositor keeps it off the panels on any edge and picks the active output
  unless `screenPolicy` is primary), keyboard on demand, not activated on show (layer-shell-qt ≥ 6.4), not closed
  when its output goes away. Elsewhere a frameless tool window that does not accept focus. Focus moves only when a
  shown notice needs the keyboard (password entry). `NoticeHost.layerShellBuiltIn()`.
- `NoticeHandoff` (C++ interface): hands notices to another surface (a dynamic island): `offer` / `withdraw`,
  signals `accepted`, `declined`, `resolved`, `revealRequested`, `availableChanged`. Offered notices draw no card
  until the handoff timeout passes without an answer; a late answer leaves the card where it is; the surface
  going away shows everything it held; keyboard notices are never handed off. `ScriptedHandoff` plays one from
  QML (gallery, tests).
- QML: `NoticeWindow` (transparent window bound to a host), `NoticeStack` (the cards; custom `delegate`),
  `NoticeCard` (tone stripe, icon, title, text, actions, close, extra content slot; fades in by `Theme.durBase`,
  reduced motion lands at once).
- Gallery: page 桌面通知 with a placement diagram of a two-screen desktop with panels on different edges (shots
  `<theme>-14-notices`, extra `<theme>-26-notices-live`; the older extras renumber after the pages). Tests:
  `tst_notice_placement`, `tst_notice_ledger`, `tst_notice_host` (two offscreen screens).

### Player (0.6.0)

Also Bilibili-style player pieces for HX-Miru. No existing API changes; SeekBar gains options only.

- Theme: `mediaInk`, `mediaInkMuted`, `mediaScrim`, `mediaSurface`, `mediaHover`, `mediaTrack`, `mediaBuffered`
  (DERIVED, the same in both themes: controls over video stay dark).
- `SeekBar`: `onMedia` (the over-video palette), `chapterStyle: "gap"` (chapters cut the track into segments),
  `thickness` / `hoverThickness`, `knobAlways`.
- `GlyphButton`: `next-fill` glyph.
- `PlayerBar`: seek bar on top; play / pause, next, time; host actions, 倍速, 字幕, volume, settings, fullscreen;
  `popupOpen`, `openPopup(kind)`, `closePopups()`, `settingsContent`, `speedText(s)`, `clock(s, total)`.
- `MediaPopup` (hover-open, linger, pin on click, kept inside `bounds`), `MediaOptionList`, `MediaEpisodeGrid`,
  `MediaTextButton`, `MediaVolumeButton` (vertical slider), `MediaTopBar` (title row with window buttons),
  `MediaScrim` (eased gradient), `MediaOsd` (centre pill and play / pause pulse, render-thread animators),
  `MediaUpNextChip` (即将播放 with countdown and 取消).
- Gallery: 播放器 page shows them over a photo; shot `player-bar-episodes`. Test `tst_playerbar`.

## 0.5.0

Dynamic-island pieces for HX-Island. Black in both themes by design (the island imitates hardware), so these four
carry their own documented black / white constants; every duration still comes from Theme. No existing API changes.

- `IslandShape`: the black borderless morphing shape (pill, minimal bubble, expanded panel). `targetWidth`,
  `targetHeight`, `radius` (animated, clamped to half the size), `shadow` (three stacked translucent rings, no
  shader), `fill` (#000000), `animated`; `morphing`, `contentItem`; content is clipped only while morphing. Curve
  [0.2, 0.9, 0.1, 1.05], durSlow x 0.8 growing, durBase x 1.3 shrinking.
- `LevelBars`: rounded level bars (call / recording / song waveform). `level` or per-bar `values`, `bars`,
  `barWidth`, `maxHeight`, `minHeight`, `color` / `color2` (left-to-right gradient), `seed` (a still song shape),
  `pulseMs` (slow step, 0 = still), `active`. Moves only when its inputs change.
- `GlyphButton`: a glyph with no background (press dims and shrinks it), or with `text` a label / `filled` white
  pill. Filled transport glyphs `play-fill`, `pause-fill`, `backward-fill`, `forward-fill`, `stop-fill`, else any
  Lucide `iconName`. `size`, `color`, `ink`, `tip`, focus ring.
- `MenuPopup` (+ `MenuPopupRow`): a black context menu drawn inside its parent (works on layer-shell surfaces),
  fed by a model of `{ id, label, icon | iconSource, enabled, separator, toggle, checked, shortcut, children }`;
  mnemonics dropped, submenus drill in with a back row and follow a replaced model by id. `openAt(x, y)`,
  `close()`, `triggered(entry)`, `submenuOpened(entry)`, `closed()`, keyboard Up / Down / Return / Left / Right /
  Escape.

## 0.4.0

Media components for image viewers and players. No existing API changes.

- `Toaster` / `AppWindow.toast()`: optional action button, `show(text, kind, ms, actionText, callback)` (撤销 after a
  delete; runs once, then dismisses), and `position` top | bottom (`AppWindow.toastPosition`), so a player can keep
  toasts off the subtitle area.
- `ZoomPanView`: `doubleClickZooms` (false leaves double click to the host, e.g. fullscreen) and
  `doubleClicked(x, y)`.
- `ThumbnailGrid`: `showSubtitles` / `subtitleRole`, a second fainter caption line (an episode list's 继续看 第 3 集).
- `MediaControlBar`: `subtitleLoadText` adds a 加载字幕… entry to the subtitle menu (`subtitleLoadRequested()`), and
  keeps the subtitle button shown before any track exists.

- `ZoomPanView`: zooms and pans one child item. Wheel zoom anchored at the cursor (`wheelZooms: false` makes
  the plain wheel pan and Ctrl+wheel zoom), pinch, drag to pan, double click toggles the rest zoom and 100%,
  keys + / - / 0 / 1 and arrows. `zoom`, `minZoom`, `maxZoom`, `zoomStep`, `fitMode` (fit | fill | actual,
  followed on resize while at rest), `fitUpscale`, `contentWidth` / `contentHeight` (default: the child's
  implicit size), `fitZoom`, `fillZoom`, `restZoom`, `atRest`, `panning`; `zoomTo(z, x, y)`, `zoomIn()`,
  `zoomOut()`, `actualSize()`, `fit()`, `toggleFit()`, `panBy()`. One `Behavior` on the canvas scale
  (`Theme.durFast`); the offset follows it, so the point under the cursor stays put. `visibleRect` (content
  coordinates) is published once a zoom or pan settles, not every frame.
- `ThumbnailGrid`: a virtualised `GridView` of thumbnails. Role names `sourceRole` / `titleRole` / `badgeRole`;
  `cellSize`, `aspect`, stretched columns; async decode at the cell size (`sourceSize` in 32 px steps x device
  pixel ratio) behind a placeholder (broken files show `image-off`), fade in; `cacheBuffer` two rows; arrows,
  Home / End, PageUp / PageDown, Enter → `activated(index)`; Ctrl / Shift multi-select with `selection`,
  `selectionCount`, `select(i, modifiers)`, `selectAll()`, `clearSelection()`, `isSelected(i)`.
- `SeekBar`: position / duration, buffered ranges `[{ start, end }]`, chapter marks (`[seconds]` or
  `[{ time, title }]`), hover time card with the chapter title and a `previewDelegate` slot (its root gets
  `time` / `chapter`), drag to seek with live `seekRequested(seconds)` while `pressed` (the bar shows the dragged
  time), Left / Right by `step` (Shift x6), Home / End, focus ring. `formatTime` makes it a plain slider too.
- `MediaControlBar`: play / pause, previous / next, time (`h:mm:ss`), SeekBar, mute + volume, speed menu, audio
  and subtitle track menus from models `{ id, title, lang, selected }` (`trackSelected(kind, id)`, off entry
  `subtitleOffId`), fullscreen. Request signals only (`playPauseRequested`, `seekRequested`, `volumeRequested`,
  `muteRequested`, `speedRequested`, `fullscreenRequested`, ...); `menuOpen`, `openMenu(kind)`, `closeMenus()`.
- `AutoHideOverlay`: fills its parent and fades its content out (OpacityAnimator, `Theme.durBase`) after
  `timeout` ms without pointer movement; optional blank cursor while hidden; shows on a move or a key press
  inside, stays while the pointer is over the content or `hold` is true; `wake()` / `hide()`. The timer runs only
  while shown, and Qt's per-frame hover re-sends under a still cursor do not count as movement.
- `HxUtil.formatDuration(seconds, reference)`: `1:05`, `1:02:03`, `0:04:05` beside an hour-long duration.
- Icons: `audio-lines`, `captions`, `expand`, `shrink`, `image`, `image-off`, `volume`, `volume-1`,
  `volume-2`, `volume-x`, `zoom-in`, `zoom-out` (Lucide, same version as before: existing paths unchanged).
- Gallery: pages 看图 and 播放器 (shots `<theme>-11-viewer`, `<theme>-12-player`, extra
  `<theme>-22-player-tracks`; the older extras renumber after the pages). Tests: `tst_zoompanview`,
  `tst_thumbnailgrid`, `tst_seekbar`, `tst_autohideoverlay`.

## 0.3.4

- `Sidebar` collapse no longer relays out the app every animation frame. The content area takes its final
  width once, at the start of a collapse or an expand, and the sidebar slides and fades on render-thread
  Animators (`XAnimator` + `OpacityAnimator`, `Theme.durBase` / `Theme.easeOut`), over the content, and is
  hidden once collapsed. Under reduced motion it lands on the end state at once.
- Behaviour change: `Sidebar.width` and `implicitWidth` stay `expandedWidth` when `collapsed`; they no longer
  animate to 0. Read `collapsed` (or `visible`, false once the slide out ends) instead. A Sidebar laid out
  outside `AppWindow` reserves `collapsed ? 0 : width` and clips its slide. `AppWindow` does both.
- Gallery: a title bar button collapses the sidebar; the shots add `<theme>-19-sidebar-collapsed`.

## 0.3.3

- Gaps in charts: a NaN in `Sparkline.values` is a slot with no data; the line and the area break there and a lone
  value between gaps is a dot. `AreaChart` also takes `null` / `undefined` as a gap (stacked: a gap in a band is a
  gap in every band above it), shows "—" for it in the tooltip, hides the hover dot, and its legend shows the
  latest recorded value. `Sparkline.finiteRuns(values)` gives the drawn runs (tested). `dataMax` ignores gaps.

## 0.3.2

- `HxUpdater.proxy`: an HTTP proxy `host:port` for the check and the download; empty (the default) keeps the
  application proxy. Lets an app send its update through a dedicated route, such as the fastest node of a proxy client.

## 0.3.1

- `HxUpdater` checks without the GitHub API quota: it reads `github.com/<owner>/<repo>/releases.atom` (newest
  first, the first tag with `tagPrefix` and no pre-release unless `allowPrerelease`) and downloads the asset and
  `SHA256SUMS` from `releases/download/<tag>/<name>`. Unauthenticated API calls (60 an hour, shared by everything
  behind the same exit IP) are now only a fallback, or used when `releaseUrl`, the URL variable or
  `GITHUB_TOKEN` / `GH_TOKEN` is set. Fixes "GitHub 接口达到访问次数上限" on every check for apps with a tag prefix.

## 0.3.0

Behaviour change: `AreaChart` now draws a y axis, an x axis and hover values, and takes a Tab stop, by default.
Set `axes: false` for the old axis-free look (and `hoverEnabled: false` to drop the hover and the Tab stop).

- `AreaChart`: y axis of nice ticks (`yTicks`, `yTickBase` 10 or 1024) with a gutter sized to its labels; x axis
  (`xLabel(index, count)`, default time ago from `sampleSeconds`, or hh:mm:ss from `timestamps`); crosshair with a
  dot per series and a tooltip card (`hoverIndex`, settable to pin it; Left / Right move it when focused); legend
  with each series' latest value; the scale glides to a new maximum with `Theme.durBase`. Hover work is O(1) per
  mouse move.
- `ChartTooltip`: the chart's hover card (title, coloured rows, optional total), usable on its own.
- `Sparkline.exactScale`; `HxUtil.niceTicks(max, maxTicks, base)`.
- `BrandIcon` + `HxBrands` (C++ singleton): product marks for proxy groups, rules and sites, found from free-form
  names (`"🎥 奈飞 Netflix"` → netflix; Chinese aliases, whole ASCII words, longest keyword wins) or named by
  `brand`; monochrome or `colored`; a tinted letter tile when nothing matches. 86 marks from Simple Icons (CC0)
  plus 14 from lobe-icons (MIT) that Simple Icons dropped: OpenAI, Microsoft, Copilot, Qwen, Moonshot (Kimi),
  Doubao, Zhipu, Grok, Mistral, Ollama, MiniMax, Hunyuan, Wenxin, Cursor. Keywords include ChatGPT / GPT,
  DeepSeek / 深度求索, 通义, Kimi / 月之暗面, 豆包, Grok / xAI, Perplexity, Copilot. Generated by
  `tools/gen_brands.py` (`--import`, `--import-lobe`, `--check` in ctest). Amazon, Disney+, Xbox and Slack are
  in neither source and stay letter tiles.
- `LatencyPill`: a delay as a coloured pill (< 200 / 200-299 / 300-499 / >= 500 / timeout / untested; new
  derived tokens `latencyFair`, `latencySlow`), spinner while `testing`, click to test, hover, focus ring.
- `KeyValueRow`: the key keeps its width (`keyMaxWidth`) and is never covered; a long value shrinks and elides
  (middle elide when `mono`) with the full text in a tooltip, or wraps with `wrap`. `StatTile` and `StatusLine`
  shrink and elide the same way (fixes a long core version running over its label).
- `TopologyGraph` (+ `TopologyLayout`, C++; `TopologyNode`, `TopologyLink`): live Sankey-style traffic topology
  in columns (入口 → 规则 → 代理组 → 出口). Node height and ribbon width follow traffic; columns are ordered to cut
  crossings and keep their slots across updates; past `maxPerColumn` a column folds into one 「其他 N 项」 node.
  Hovering or focusing a node lights every path through it, links show their rate, `nodeClicked` /
  `linkClicked`, `nodeDelegate` and `emptyState` slots, optional flow dots (`animated`) that run only while
  visible and some link carries traffic. The default node shows the brand mark when `brand` is set or the label
  names a known brand, else its Lucide `icon`, else the first letter.
- Gallery: pages 「品牌图标」 and 「拓扑」, chart hover, brand wall and topology hover / fold screenshots;
  screenshot extras are numbered after the pages.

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
