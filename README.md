<p align="center">
  <img src="docs/assets/hero.svg" width="100%" alt="HX-UI-Qt: one Qt Quick component library for the HX desktop apps; in a round frame the mascot rolls paint across an app window, half dark theme and half light theme">
</p>

<p align="center">
  <a href="https://github.com/HengXin666/HX-UI-Qt/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/HengXin666/HX-UI-Qt/ci.yml?branch=main&style=flat-square&label=ci" alt="CI"></a>
  <a href="https://github.com/HengXin666/HX-UI-Qt/tags"><img src="https://img.shields.io/github/v/tag/HengXin666/HX-UI-Qt?style=flat-square&color=41cd52&label=tag" alt="Latest tag"></a>
  <img src="https://img.shields.io/badge/Qt-6.8%2B-41CD52?style=flat-square&logo=qt&logoColor=white" alt="Qt 6.8 or newer">
  <img src="https://img.shields.io/badge/QML%20%2B%20C%2B%2B-CMake%203.21-c77dff?style=flat-square" alt="QML and C++ with CMake 3.21">
  <img src="https://img.shields.io/badge/KDE-Wayland%20%C2%B7%20X11-58c4ff?style=flat-square&logo=kde&logoColor=white" alt="KDE Wayland and X11">
  <img src="https://img.shields.io/badge/Qt%20Test-21%2F21-41cd52?style=flat-square" alt="21 of 21 Qt Test suites pass">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-c77dff?style=flat-square" alt="Apache-2.0"></a>
</p>

<p align="center"><b>Every HX desktop app gets the same calm, dense, rounded look, from one pinned tag</b><br>HX-UI tokens in QML · dark and light · frameless desktop shell · reduced motion lands on the end state</p>

| Dark | Light |
| --- | --- |
| ![Overview, dark](docs/screenshots/dark-01-overview.png) | ![Overview, light](docs/screenshots/light-01-overview.png) |
| ![Proxy nodes and table, dark](docs/screenshots/dark-03-data.png) | ![Proxy nodes with context menu, light](docs/screenshots/light-09-menu.png) |
| ![Confirm dialog, dark](docs/screenshots/dark-08-dialog.png) | ![Host brand colour (Studio pink)](docs/screenshots/dark-11-host-brand.png) |

<p align="center">
  <a href="#how-it-works">How it works</a> ·
  <a href="#features">Features</a> ·
  <a href="#quick-start-use-it-in-an-app">Quick start</a> ·
  <a href="#components">Components</a> ·
  <a href="#gallery-and-screenshots">Gallery</a> ·
  <a href="#roadmap">Roadmap</a> ·
  <a href="#contributing">Contributing</a>
</p>

---

The Qt Quick counterpart of HX-UI (`@hx/ui`, `infra/HX-UI`): one shared QML
component library for the HX desktop apps (HXLoLi Studio, hx-pxy, ...), so every app gets the same calm,
dense, rounded look instead of keeping its own copy of buttons and cards.

## How it works

<p align="center">
  <img src="docs/assets/flow.svg" width="100%" alt="Data flow: HX-UI tokens, Lucide icons and Simple Icons plus lobe-icons are generated into the HxUi QML module, which HXLoLi Studio, hx-pxy, HX-Island and HX-Miru pin by tag">
</p>

1. **Tokens**: `tools/gen_theme.py` turns HX-UI's `dist/tokens.json` (copied to `tokens/hx-ui-tokens.json`) into the `Theme` singleton with dark and light palettes and the HX-UI skins; ctest fails when the committed file is stale
2. **Marks**: `tools/gen_icons.py` bakes the bundled Lucide icons into `Icons.qml` as stroke shapes, `tools/gen_brands.py` bakes Simple Icons and lobe-icons into `brands_data.h`
3. **Module**: one component per file in `src/qml/`, C++ helpers in `src/cpp/`, all in the static `HxUi` QML module; components read `Theme` only
4. **Apps**: each app pins a tag with FetchContent and calls `hxui_link()`; a missing component is added here first, released, then used

## Features

<p align="center">
  <img src="docs/assets/features.svg" width="100%" alt="Nine feature cards: same tokens as the web, desktop shell, data views, media, desktop notices, self-update, files, icons and brands, quick and quiet">
</p>

<p align="center">
  <img src="docs/assets/metrics.svg" width="100%" alt="Metrics: 25 of 25 Qt Test suites pass in CI, 78 gallery shots in dark and light, 168 bundled Lucide icons, 6 skins from HX-UI tokens">
</p>

<details>
<summary>The four promises, in words</summary>

- **Same tokens as the web.** Colours, radii and motion are generated from HX-UI's `dist/tokens.json`
  into one `Theme` singleton with dark and light palettes. Components read `Theme` only and hold no raw colours.
- **Desktop shell included.** A frameless `AppWindow` with a custom title bar, edge resizing, rounded corners
  and a soft shadow (KDE Wayland and X11), a Studio-style `Sidebar`, and scrolling `Page`s.
- **Self-update.** `HxUpdater` is HXLoLi Studio's GitHub-Release AppImage updater, generalised, with an
  `UpdateStatus` row for settings pages and an `UpdateBanner` strip; `HxReleaseNotes` reads the Release notes
  for `ReleaseNotesView` (更新日志) and `ReleaseCompareView` (版本对比).
- **Quick and quiet.** Theme durations everywhere, reduced motion respected (every animation lands on its end
  state at once), no per-frame JavaScript, and nothing animates while idle.

</details>

## Quick start: use it in an app

Requires Qt 6.8 or newer (Quick, QuickControls2, Network; Shapes and Effects ship with Qt Quick) and CMake 3.21.

```cmake
include(FetchContent)
FetchContent_Declare(HxUiQt
    GIT_REPOSITORY https://github.com/BileCig518/HX-UI-Qt.git
    GIT_TAG        v0.30.0         # pin a tag; never track a branch
    GIT_SHALLOW    TRUE)
FetchContent_MakeAvailable(HxUiQt)

qt_add_executable(my-app main.cpp)
qt_add_qml_module(my-app URI MyApp QML_FILES Main.qml)
hxui_link(my-app)                  # = target_link_libraries(my-app PRIVATE HxUi::HxUi) + no import-scan noise
```

`add_subdirectory(third_party/HX-UI-Qt)` works the same way. The gallery and tests only build when HX-UI-Qt
is the top-level project (`HXUI_BUILD_GALLERY`, `HXUI_BUILD_TESTS`).

```cpp
// main.cpp: include the header in exactly one file; it imports the static QML plugin
#include <HxUi/HxUi.h>

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    hxui::init(app);               // picks the first installed family of the HX-UI font stack
    QQmlApplicationEngine engine;
    engine.loadFromModule("MyApp", "Main");
    return app.exec();
}
```

```qml
import QtQuick
import QtQuick.Layouts
import HxUi

AppWindow {
    visible: true
    titleText: "华鸟风月 · 幽闭サテライト"
    sidebar: Sidebar {
        appIcon: "qrc:/icons/app.png"
        SidebarSection { text: "代理" }
        SidebarItem { text: "节点"; iconName: "globe"; selected: true }
        SidebarItem { text: "连接"; iconName: "network"; count: 38 }
        footer: [ SidebarItem { text: "设置"; iconName: "settings" } ]
    }
    Page {
        anchors.fill: parent
        title: "性能"
        subtitle: "每秒采样一次"
        Card {
            title: "CPU"
            StatTile { value: "25.0%"; caption: "当前"; tint: Theme.brand }
            Sparkline { Layout.fillWidth: true; values: cpuHistory; color: Theme.brand; capacity: 30 }
        }
    }
}
```

Several names (`Button`, `TextField`, `Menu`, `Dialog`, `ProgressBar`, `ScrollBar`) match Qt Quick Controls
types. Import `HxUi` after `QtQuick.Controls`, or import it qualified (`import HxUi as Hx`).

## Theme

A theme is a few **primitives** per variant (dark / light); `HxThemeEngine` (C++) derives every value components
read from them at runtime, in OKLab, so the same primitives always give the same palette:

| Primitive | Values | Drives |
|---|---|---|
| `surface`, `ink`, `accent` | `#rrggbb` | background, sidebar / card / popover steps, hover / pressed / selected fills, borders, text levels (ink at readable contrast), accent soft / ink, link, focus ring |
| `contrast` | 0-100 (50) | how far derived fills, borders and text sit from the surface |
| `radius` | 0-100 (50) | `radiusSm..radius2xl` (6 / 8 / 10 / 12 / 16 at 50, linear) |
| `density` | compact / standard / comfortable | `space1..space8`, `controlHeight` (28 / 32 / 36), `rowHeight`, `sidebarWidth` |
| `motion` | off / reduced / standard | `durFast / durBase / durSlow` (120 / 200 / 320; reduced x0.6; off = 0, reducedMotion) |
| `translucentSidebar` | bool | the sidebar fill is translucent and the window leaves its area unpainted |
| `fonts.ui`, `fonts.mono` | family or null | `fontSans`, `fontMono` (null = the HX-UI stack / system) |
| `semantic.success / warning / danger / info` | `#rrggbb` | semantic colours (kept at readable contrast) and their soft fills |

Built-in presets: **HX** (default: neutral greys, #181818 / white, one blue accent), Paper, Graphite, Midnight,
High Contrast.

```qml
Theme.mode = "system"                              // system | dark | light
Theme.engine.applyPreset("Graphite")
Theme.engine.setPrimitive("dark", "accent", "#10a37f")
const s = Theme.engine.exportString("dark")        // hxui-theme-v1:{"name":..,"variant":"dark","theme":{...}}
if (!Theme.engine.importString(s)) console.warn(Theme.engine.lastError)
Theme.engine.exportFile(path); Theme.engine.importFile(path)   // both variants, JSON
Theme.engine.persistent = true                     // load from and save to QSettings
Theme.skin = "emerald"         // an HX-UI skin; "default" = the theme's accent
Theme.skin = "quiet"           // HX-UI 2.33 material skins quiet / multica: neutrals + component material, accent kept
Theme.brandOverride = "#ff88ff" // the app's own brand (Studio pink); "transparent" follows skin / accent
Theme.reducedMotion = true     // defaults to HXUI_REDUCED_MOTION, KDE's AnimationDurationFactor = 0 or motion: off
```

Import validates: a malformed colour, an unknown density / motion or a wrong prefix rejects the whole import with a
message naming the field (nothing changes); missing fields come from the current preset; unknown fields are ignored.

Every existing `Theme` name still works: the HX-UI colour tokens keep their camelCase names (`background`, `card`,
`mutedForeground`, `border`, `destructive`, `chart2`, `sidebar`, ...) and now map to derived values; `brand`,
`brandSoft`, `brandHover`, `brandForeground` follow the accent, skin or override. New names: `surface`, `ink`,
`elevated`, `selected`, `divider`, `textPrimary`, `textSecondary`, `textFaint`, `accentSoft`, `accentInk`, `link`,
`focusRing`, `controlHeight*`, `rowHeight`, `sidebarWidth`, `maxContentWidth`, `titleBarHeight`, `fontHeading`.
`tools/gen_theme.py` still generates `Theme.qml` from the HX-UI tokens (TOKEN_MAP) and writes the presets and the
radius / density / motion tables to `theme_presets.h`. Radius, duration, type and spring steps are read from the
tokens; the desktop's deliberate differences (Codex 14 px body, 6-16 px radii, 120/200/320 ms) are listed with a
reason each in `tokens/platform-delta.json`.

### Layout primitives

`Section` (a borderless titled region; `surface: true` for a soft block), `Inset` (padding, optional soft fill),
`Divider` (1 px, low contrast), `Stack` (row / column whose gap is a density step), `SplitPane` (draggable, minimum
sizes, `collapsed` with a width animation, `settingsKey` remembers it), `Workbench` (AppWindow's right panel).
`Page` caps its column at `Theme.maxContentWidth` and centres it.

Refresh from HX-UI and regenerate (ctest and CI fail when the committed `src/generated/Theme.qml` is stale, the
copy differs from `tokens/hx-ui.lock.json`, or HX-UI changed a value `tokens/platform-delta.json` overrides):

```sh
cp <HX-UI>/dist/tokens.json tokens/hx-ui-tokens.json   # a release tag's export, or `bun run export-tokens`
python3 tools/gen_theme.py --lock                       # rewrites the lock (version + sha256), regenerates
python3 tools/gen_theme.py --check                      # lists each delta key HX-UI changed: keep or drop it
```

## Components

| Group | Components |
| --- | --- |
| Shell | `AppWindow` (inset `ShellSheet` under `Theme.shellMaterial`), `ResizeEdges`, `TitleBar`, `Sidebar`, `SidebarSection`, `SidebarItem`, `Page`, `PageHeader`, `ScrollBar`, `ScrollArea` |
| Surfaces | `Card`, `PopupSurface`, `ShadowLayers` (HX-UI box-shadow layers), `Collapsible`, `KeyValueRow`, `SettingRow` |
| Data | `StatTile`, `Metric` + `MetricGroup` (figure cards with sparkline and delta), `Timeline` (nodes, rail, live ring), `Sparkline` (C++), `AreaChart` (axes, hover tooltip), `ChartTooltip`, `DataTable` (+ `TableRowsModel`, `ListTableModel`, C++), `SelectableTile` |
| Files | `TreeList`, `DetailList` (with `PathBar` under Input) |
| Downloads | `TransferRow`, `SegmentMap` (+ `SegmentCells`, C++), `SegmentTable`, `SegmentLegend`, `SpeedGraph`, `FileTreeSelector` (+ `FileTreeModel`, C++), `DropZone` |
| Topology | `TopologyGraph` (+ `TopologyLayout`, C++), `TopologyNode`, `TopologyLink` |
| Actions | `Button`, `IconButton`, `ToggleSwitch`, `CheckBox`, `SegmentedControl`, `TabBar`, `Tag`, `Toolbar` (one Tab stop, arrow keys; `ToolbarButton`, `ToolbarSeparator`, `ToolbarSpacer`) |
| Input | `TextField`, `SearchField`, `OptionSelect` (select over an option array: grouped, "" and number values), `PathBar`, `CodeEditor`, `TimePicker`, `WeekdayPicker` |
| Display | `Icon`, `FileIcon` (+ `FileIcons`, C++), `BrandIcon` (+ `HxBrands`, C++), `LatencyPill`, `Badge`, `Avatar`, `Tooltip`, `ProgressBar`, `Spinner`, `EmptyState`, `Banner`, `StatusLine` |
| Overlays | `Toaster`, `Dialog`, `ConfirmDialog`, `Menu`, `MenuItem`, `MenuSeparator`, `SearchPicker` (anchored search list: server-side search, sections, load more) |
| Panels | `CommandPalette` (+ `HxFuzzy`, C++), `Inspector`, `SettingsPage`, `SettingsSection`, `SettingsGroup`, `ThemeEditor`, `ThemePreview`, `ThemePresetCard`, `ThemeShare`, `ColorField`, `ColorPicker` |
| Desktop notices | `NoticeHost` (C++: screen choice, corner placement, stacking, island handoff), `NoticeWindow`, `NoticeStack`, `NoticeCard`, `NoticeHandoff` / `ScriptedHandoff` (C++) |
| Media | `ZoomPanView`, `ThumbnailGrid`, `SeekBar`, `MediaControlBar`, `AutoHideOverlay`, `PlayerBar`, `MediaTopBar`, `MediaScrim`, `MediaOsd`, `MediaPopup`, `MediaOptionList`, `MediaEpisodeGrid`, `MediaTextButton`, `MediaVolumeButton`, `MediaUpNextChip`, `LyricsView` |
| Update | `HxUpdater`, `HxReleaseNotes` (C++), `UpdateStatus`, `UpdateBanner`, `ReleaseNotesView`, `ReleaseCompareView`, `MarkdownLabel`; `HxUi::UpdateCore`: swap guard, `StateFile`, `migrateSqlite` |
| Helpers | `Theme`, `Icons` (singletons), `HxUtil`, `ThemeIcons` (C++ singletons), `FocusRing` |
| Motion | `AnimatedContainer`, `ExpandTransition`, `Genie`, `SafeTriangle`, `SnapGuides`, `SplitGrip`, `MorphPill`, `Keycaps` (gallery 交互过渡; `Theme.popupMotion`) |

Variant, size and tone words match HX-UI and HX-UI-KT; [docs/api-parity.md](docs/api-parity.md) has the mapping.

Each file starts with a short usage comment. The gallery shows every component in dark and light.

### Icons

`Icon { name: "settings"; size: 18; color: Theme.mutedForeground }` draws one of the bundled
[Lucide](https://lucide.dev) icons (ISC) as a tinted stroke shape: no SVG plugin, sharp at every size.
`Icons.names` lists them; add one by name in `tools/gen_icons.py` and rerun it on Lucide's `icon-nodes.json`
(`npm pack lucide-static`). On the software scene graph (offscreen, no GPU) icons are drawn by a `Canvas`
instead of a `Shape`, because Qt's software renderer lets a Shape that is wholly outside a `clip` paint anyway.

Icons that are not Lucide strokes (a program's own icon in a menu) come from `ThemeIcons.source(icon)`: a
freedesktop icon theme name becomes `image://hxui-theme/<name>` (rendered with `QIcon` on the GUI thread, "" when
the theme lacks it), an absolute path a `file://` url, any url stays as it is. `Menu` entries take it as
`themeIcon: "firefox"` (with `icon` as the Lucide fallback) or an image in `icon`.

`FileIcon { name: "package.json" }` (`folder`, `open`, `kind`, `size`) draws a file or folder icon from a VS Code
file icon theme, resolved as VS Code does (file names, then the longest extension, then the language id, then the
default; light variants on a light page; `kind` such as `readme` or `src` lands on the theme's own icon), a port of
HX-UI 2.28's FileIcon. The bundled default is [Material Icon Theme](https://github.com/material-extensions/vscode-material-icon-theme)
5.41.0 (MIT, the 1199 icons its theme JSON references, `tools/gen_file_icons.py`); `FileIcons.theme` takes the path
of any other theme's JSON (an installed VS Code extension's `*-icon-theme.json`). SVGs need Qt's svg image plugin.

`BrandIcon { name: "🎥 奈飞 Netflix"; size: 20 }` draws a product mark found from a free-form proxy group, rule
or site name (keywords with Chinese aliases, longest match wins; `brand: "telegram"` names one directly; a
tinted letter tile when nothing matches; `colored` for the brand colour). Marks come from
[Simple Icons](https://simpleicons.org) (CC0) and, for AI brands Simple Icons dropped (OpenAI, Microsoft,
Copilot, Qwen, Kimi, 豆包, Grok, ...), from [lobe-icons](https://github.com/lobehub/lobe-icons) (MIT).
`tools/gen_brands.py --import` / `--import-lobe` refresh them; the keyword table lives in that script.

### Media

For image viewers and players. Each one shows state and asks for changes through signals; the app owns the
decoder or player and feeds the properties back.

```qml
ZoomPanView {                      // wheel at the cursor, pinch, drag, double click fit ⇄ 100%, + - 0 1
    anchors.fill: parent; fitMode: "fit"
    Image { anchors.fill: parent; source: current }
    onVisibleRectChanged: tiles.request(visibleRect, zoom)   // content coordinates, once a zoom settles
}
ThumbnailGrid { model: files; cellSize: 160; onActivated: i => open(i) }   // roles: source / title / badge
Item {                             // video area
    AutoHideOverlay {              // fades out after 2.5 s still, hides the cursor
        hold: !player.playing || bar.menuOpen
        MediaControlBar {
            id: bar; anchors.bottom: parent.bottom; width: parent.width
            playing: player.playing; position: player.position; duration: player.duration
            audioTracks: player.audioTracks; subtitleTracks: player.subtitleTracks   // [{ id, title, lang, selected }]
            onPlayPauseRequested: player.toggle(); onSeekRequested: s => player.seek(s)
            onTrackSelected: (kind, id) => player.setTrack(kind, id)
        }
    }
}
```

`SeekBar` also works alone (buffered ranges, chapter marks, hover time with a `previewDelegate` slot) and as a
plain slider. `HxUtil.formatDuration(seconds, reference)` gives the `h:mm:ss` text.

A Bilibili-style player over full-bleed video uses `PlayerBar` instead: a thin seek bar along its top edge (chapter
gaps, grows on hover), play / next / "00:06 / 00:30" on the left, the host's text buttons, 倍速, 字幕, volume
(vertical slider on hover), settings and fullscreen on the right, each list opening upward in a `MediaPopup`.
Everything drawn over video uses the `Theme.media*` colours, which are dark in both themes.

```qml
AutoHideOverlay {
    timeout: 2000
    hold: bar.popupOpen || episodes.opened
    MediaScrim { edge: Qt.TopEdge; anchors.top: parent.top; width: parent.width; height: 96; strength: 0.7 }
    MediaScrim { edge: Qt.BottomEdge; anchors.bottom: parent.bottom; width: parent.width; height: 180 }
    MediaTopBar { window: win; width: parent.width; title: "魔法少女テスト · 第 1 話"; onBackRequested: back() }
    PlayerBar {
        id: bar; anchors.bottom: parent.bottom; width: parent.width
        playing: player.playing; position: player.position; duration: player.duration; chapters: player.chapters
        onPlayPauseRequested: player.toggle(); onSeekRequested: s => player.seek(s)
        MediaTextButton { id: epButton; text: "选集"; onClicked: episodes.toggle() }   // goes before 倍速
    }
    MediaPopup { id: episodes; trigger: epButton; bounds: bar
                 MediaEpisodeGrid { model: eps; current: index; onPicked: i => play(i) } }
}
MediaOsd { id: osd; anchors.fill: parent }       // osd.show("音量 60%", "volume-2"); osd.pulse("pause-fill")
MediaUpNextChip { title: "第 2 話"; shown: nearEnd; counting: atEnd; onClicked: next() }
```

`LyricsView` shows synced lyrics: the sung line bright, the next ones dim, sliding up as each line starts; a click
on a line asks to seek there. It needs a new `position` only when a line starts, so a host can wake once at
`nextTime` instead of every frame.

```qml
LyricsView { lines: song.lyrics; position: song.position; rows: 2; color: "white"; dimColor: Qt.rgba(1, 1, 1, 0.4)
             onSeekRequested: s => player.seek(s) }   // lines: [{ time: 12.4, text: "..." }], seconds
```

### Desktop notices

Cards outside any app window (approval prompts, alerts), for tray-style apps. `NoticeHost` owns the notices and
places one `NoticeWindow` in a corner of the screen the user works on (the active window's, else the cursor's,
else primary; chosen each time the stack appears), inside `QScreen::availableGeometry` so panels on any edge are
respected. On Wayland with LayerShellQt (optional at build time, `-DHXUI_LAYER_SHELL=OFF` to skip) it is a
layer-shell surface anchored to that corner with exclusive zone 0 (the compositor keeps it off the panels and
picks the active output), keyboard on demand; elsewhere a frameless tool window. It never takes focus unless a
shown notice needs the keyboard.

```qml
NoticeHost {
    id: host
    corner: "top-right"            // top-left | bottom-right | bottom-left
    handoff: island                // optional NoticeHandoff (C++ subclass): another surface that can show it
    onResolved: (key, action, source) => answer(key, action)   // exactly once, from the card or the handoff
}
NoticeWindow { host: host }        // or NoticeStack { host: host } inside a page; delegate: for custom cards
// host.post({ title, text, icon, tone, actions: [{ id, label, style }], timeoutMs, keyboard, handoff, data })
```

With a handoff that is `available`, each notice is offered to it first and the floating card waits up to
`handoffTimeout` (300 ms) for `accepted(key)`; no answer, `declined`, or the surface going away shows the card.
`revealRequested(key)` ("open" there) shows the card too; a notice that needs the keyboard is never handed off.
`resolve()` answers a notice once and withdraws it from both surfaces. `NoticeHost.preview(...)` exposes the
placement math for a described desktop (`src/cpp/notice/notice_placement.h` for C++ tests).

### Self-update

```qml
HxUpdater {
    id: updater
    owner: "BileCig518"; repo: "HXLoLi-Studio"
    currentVersion: Qt.application.version
    assetPattern: "HXLoLi_Studio-{version}-{arch}.AppImage"   // {version} {arch} {tag} {repo}
    tagPrefix: "v"                         // "hx-pxy-v" for monorepo tags: reads /releases and filters
    urlEnv: "HXLOLI_STUDIO_UPDATE_URL"     // point at a fake release (http or file URL) for tests
    revisionTag: "r"                       // v0.1.0-r21 (rolling builds of main) is a release; r9 < r10
    settingsGroup: "update"                // persist autoCheck / autoInstall / lastCheck / checkIntervalHours
    settingsFile: configDir + "/update.ini" // in this INI file instead of the application's QSettings
    stableLink: "Studio.AppImage"          // an install script's symlink next to the AppImage (optional)
    desktopFiles: ["{config}/autostart/studio.desktop", "{data}/applications/studio.desktop"]
    Component.onCompleted: checkOnStartup()
}
UpdateStatus { updater: updater; showPrefs: true }
UpdateBanner { updater: updater; onNotesRequested: showNotes() }   // top of the window: 有新版 / 下载中 / 重启生效
```

It checks the newest release (falling back to the web page when the API is rate limited; `GITHUB_TOKEN` or
`GH_TOKEN` is sent to the API only), downloads `SHA256SUMS` and the AppImage next to the running one,
verifies the hash, renames it into place atomically (the old file is kept in `.old/`), repoints the stable
symlink and `.desktop` files, and on `restart()` starts the new file (without the old mount's environment) and
quits (`handleRestart: false` to do that yourself via `restartRequested(path)` and
`HxUpdater::startDetachedClean(path)`, e.g. after releasing a single-instance lock). `$APPIMAGE` is resolved
through symlinks, so launching through a stable link replaces the versioned file behind it. Outside an AppImage it reports `unsupported`.
`.old/` keeps `keepOld` (3) builds of the app, as `hx-appimage-install.sh` does. `checkOnStartup()` checks when the last
check is `checkIntervalHours` (24; 0 = every start) old.

### Release notes and version compare

```qml
HxReleaseNotes {
    id: notes
    owner: "HengXin666"; repo: "HX-MiteMite"
    currentVersion: Qt.application.version
    revisionTag: "r"
    urlEnv: "HX_MITEMITE_RELEASES_URL"     // a fake release list (file or http URL) for tests and shots
}
ReleaseNotesView { notes: notes; limit: 20 }   // every version, newest first, its notes as Markdown
ReleaseCompareView { notes: notes }            // pick two versions; defaults to current → newest
```

`HxReleaseNotes` reads `/releases` (100 a page, `maxPages` 3), keeps the answer in `$XDG_CACHE_HOME/<app>/` and shows
the cache first (and when offline or rate limited). `between(from, to)` lists the releases in (from, to];
`summary(from, to)` merges their bullet lines by kind (新功能, 修复, 性能, 其他) from the conventional type
(`feat(player): ...`) or the heading above, each PR once; GitHub's generated "What's Changed" lists work too. The pure
functions are in `release_notes.h`.

### Lossless upgrades: the updater core

`HxUpdater` and the pieces below live in the static library `HxUpdateCore` (`HxUi::UpdateCore`, Qt6::Core and
Qt6::Network only), so a daemon links them without Qt Quick: `set(HXUI_UPDATE_CORE_ONLY ON)` before FetchContent
builds just this library. Headers are included as `"update/<name>.h"`.

| Header | What it does |
|---|---|
| `swap_guard.h` | The swap record `.old/<app>.swap.json` written after every install (by `HxUpdater` and by the install script): the new build calls `guardStartup()` first thing and `confirmSwap()` once it works; unconfirmed starts past the limit put the previous file back and reject the version, which the updater then skips. `watchSwap()` compares named health checks before and after a swap (hx-pxy's watchdog) |
| `state_file.h` | `StateFile`: versioned JSON. The version is checked on read; a corrupt file is moved to `.corrupt-<time>` and a newer one is read but never written (copy kept, save refused); unknown keys of a same-schema file survive a save; the first save over an older schema keeps `.pre-v<N>` |
| `sqlite_migrator.h` | `migrateSqlite()`: a `user_version` chain, one transaction per step, a `VACUUM INTO` snapshot `<db>.pre-v<N>` (3 kept) before migrating, a newer database left untouched for read-only mode; `sqlops_qtsql.h` and `sqlops_sqlite3.h` adapt QtSql and the sqlite3 C API |

```cpp
const QString rec = hxui::update::swapRecordForAppImage("HX-MiteMite");
const auto g = hxui::update::guardStartup(rec, qEnvironmentVariable("APPIMAGE"));
if (g.verdict == hxui::update::StartupVerdict::RolledBack)
    return hxui::HxUpdater::startDetachedClean(g.restartPath) ? 0 : 1;
// ... once the main window is up
hxui::update::confirmSwap(rec);
```

`packaging/hx-appimage-install.sh` (path in `HXUI_APPIMAGE_INSTALL_SCRIPT`) is the one install script for HX
AppImage apps; ship it as a release asset next to the AppImage. It downloads a release, checks it against
`SHA256SUMS` and the type 2 magic, optionally runs `--self-test` before touching anything, switches the
`<App>.AppImage` symlink with one rename, keeps 3 builds per app in `.old/`, writes the same swap record, and with
`--unit` restarts the systemd user unit and rolls back when it does not stay up (or, with `--wait-confirm`, does not
confirm). `--extract` (opt-in per app) also unpacks the build to `.<App>/<ver>/` and points the menu entry at the
launcher `.<App>/run`, which starts the unpacked copy of whatever the symlink points at, so a start skips the
squashfs mount (about 200 ms for a Qt app); rollback, the swap record and `--self-test` (run on the unpacked copy)
work as before. `rollback` and `status` subcommands; the header lists every option.

## 试用 gallery

不用自己编译: 打开仓库 Actions 里最新一次成功的 `ci` 运行, 下载 `hxui-gallery-appimage` 产物 (x86_64 Linux), 解压后

```sh
chmod +x hxui-gallery-x86_64.AppImage
./hxui-gallery-x86_64.AppImage                  # --theme light 以亮色启动
```

Ctrl+K 打开命令面板跳到任意页面; "外观" 页里改的主题会保存下来. 没有 FUSE 的系统加 `--appimage-extract-and-run`.

## Gallery and screenshots

```sh
cmake -S . -B build -G Ninja && cmake --build build
build/gallery/hxui-gallery                      # interactive; --theme light, --page N
xvfb-run -a build/gallery/hxui-gallery --screenshot-dir shots --screenshot-all
ctest --test-dir build --output-on-failure
```

`--screenshot-all` renders every page in dark and light plus an open dialog, a context menu, stacked toasts
and a host brand colour, then quits. CI uploads them as the `gallery-screenshots` artifact.

<p align="center">
  <img src="docs/assets/terminal.svg" width="100%" alt="Terminal card: real CI output on main, ctest runs 21 of 21 Qt Test suites green and the gallery renders 58 screenshots with 0 failures">
</p>

## Progress

<p align="center">
  <img src="https://raw.githubusercontent.com/HengXin666/HX-UI-Qt/readme-stats/stats.svg" width="100%" alt="HX-UI-Qt progress card: commits, merged PRs, net lines, active days, and a net lines curve with commit bars from the first commit to today">
</p>

`.github/workflows/readme-stats.yml` redraws this card from git history on every merge and every Monday and publishes it to the orphan branch `readme-stats`; main gets no extra commits.

## Roadmap

- [x] Theme from HX-UI tokens, desktop shell, cards, data table, self-update (#2)
- [x] Font fallback, avatars, tray speed indicator (#3), SpeedBar colours and stacked AreaChart (#4)
- [x] AreaChart axes and tooltips, BrandIcon, LatencyPill, TopologyGraph (#6), gaps in charts (#10)
- [x] Media components for viewers and players (#14), island pieces (#16), desktop notices and the Bilibili-style player (#18)
- [x] PathBar, TreeList, DetailList (#21), LyricsView (#23)
- [x] `IslandShape` morph driven by a critically damped spring (#24, #25)
- [ ] Nothing scheduled yet; open an issue for a missing component

## Layout

```
include/HxUi/HxUi.h     consumer header (plugin import, hxui::init)
src/qml/                one file per component
src/cpp/                HxUtil, Sparkline, TableRowsModel, ListTableModel, HxBrands, TopologyLayout, update/, notice/
src/generated/          Theme.qml, theme_fonts.h, Icons.qml, brands_data.h (generated, committed)
tokens/                 copy of HX-UI dist/tokens.json
tools/                  gen_theme.py, gen_icons.py, gen_brands.py
packaging/              hx-appimage-install.sh, the shared AppImage install / rollback script
gallery/                hxui-gallery
tests/                  Qt Test: updater core (state file, migrations, swap guard, install script), helpers, theme, fonts, brands, topology, sidebar, media components, notices
```

## Contributing

1. Open an issue first, then branch from `main`; components live only here, so a consumer asks here instead of copying one
2. One component per file in `src/qml/`, under 300 lines, opening with a usage comment; read `Theme` only (no raw colours, radii or durations) and show it in the gallery in dark and light
3. Check: `ctest --test-dir build --output-on-failure` and `hxui-gallery --screenshot-dir D --screenshot-all`, then look at the shots; commit generated files with their source change
4. PR body with `## Why` and `Closes #N`; squash merge once CI is green
5. README cards are not edited by hand: change `docs/assets/showcase.json` and regenerate with HX-Home's `hx-readme-showcase` skill

## License

Apache-2.0, like HX-UI. Lucide icons are ISC (see `NOTICE` and `third_party/lucide/LICENSE`); brand marks are
Simple Icons (CC0) and lobe-icons (MIT, `third_party/lobe-icons/LICENSE`) and stay their owners' trademarks. `HxUpdater`
is derived from HXLoLi Studio's updater.

<p align="center">
  <img src="docs/assets/art/sticker.png" width="96" alt="The mascot flips a big theme toggle from the moon side to the sun side">
  <br><sub>The mascot flips the theme toggle from dark to light: one set of tokens, two themes</sub>
</p>
