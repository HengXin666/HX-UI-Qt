# Changelog

All notable changes to HX-UI-Qt. Versions follow semver; consumers pin a tag.

## 0.16.0

Download manager parts, for HX-IDM (HengXin666/HX-IDM#1). New components only; existing ones look and behave as
before.

- `SegmentMap`: the cells of a download, a bar (`rows: 1`) of its byte segments (`segments: [{ begin, end, done,
  state }]` over `total`; state active / slow / failed / done / pending, the cell at a live segment's write position
  takes its state) or a grid of a torrent's pieces (`levels`: QByteArray or a list of 0..255, more pieces than cells
  averaged). Painted by `SegmentCells` (C++, `QQuickPaintedItem`): one repaint per change, nothing per frame, so
  thousands of pieces are cheap. Hover names the cell (range, state, share); `legend`; colours from Theme.
- `SpeedGraph`: rolling download / upload speed over `windowSeconds`, on `AreaChart` (byte-step y axis with B/s,
  KB/s, MB/s labels, x axis of seconds ago, hover or Left / Right for both speeds at a moment), with the peak and
  average of each direction under it.
- `TransferRow`: one task row: file-type icon, elided name, status tag (downloading, connecting, queued, paused,
  verifying, seeding, done, failed), progress bar or a SegmentMap, size done / total, speeds and time left (or
  `detail` / `error`). Pause / resume (retry), open folder and more fade in on hover, focus or selection; signals
  only. Space pauses or resumes, Enter / double click `activated`, right click / Menu / Shift+F10 `moreRequested(x, y)`.
- `FileTreeSelector`: pick the files of a torrent or archive: a TreeList over `FileTreeModel` (C++, built from
  paths with sizes) with tri-state folder boxes, 全选 / 全不选 / 反选, the selected count and size, and
  `checkedFiles` (file indices, writable). Space toggles the current row, Ctrl+A, Ctrl+I.
- `DropZone`: drop target for urls, files and text (`dropped(urls, text)`, `acceptUrls` / `acceptText` / `filter`);
  an invisible overlay that fades in while an acceptable drag is over it, or with `placeholder` a dashed empty-state
  box that asks for a picker (`browseRequested`, click / Enter / Space).
- `HxUtil.formatSpeed`, `formatEta` ("3 分 20 秒"), `etaSeconds`, `fileKind` (video / audio / image / archive /
  document / code / app / disc / torrent / file).
- Icons (Lucide 1.90.0): `file-archive`, `file-play`, `file-code`, `file-image`, `magnet`, `disc`, `app-window`,
  `file-down`, `arrow-down-to-line`.
- Gallery: new pages 下载 and 新建下载, shot downloads-hover. Tests: tst_downloadmodels, tst_downloadviews.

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
