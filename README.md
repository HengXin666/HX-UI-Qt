# HX-UI-Qt

The Qt Quick counterpart of HX-UI (`@hx/ui`, `infra/HX-UI`): one shared QML
component library for the HX desktop apps (HXLoLi Studio, hx-pxy, ...), so every app gets the same calm,
dense, rounded look instead of keeping its own copy of buttons and cards.

- **Same tokens as the web.** Colours, radii and motion are generated from HX-UI's `dist/tokens.json`
  into one `Theme` singleton with dark and light palettes. Components read `Theme` only and hold no raw colours.
- **Desktop shell included.** A frameless `AppWindow` with a custom title bar, edge resizing, rounded corners
  and a soft shadow (KDE Wayland and X11), a Studio-style `Sidebar`, and scrolling `Page`s.
- **Self-update.** `HxUpdater` is HXLoLi Studio's GitHub-Release AppImage updater, generalised, with an
  `UpdateStatus` row for settings pages.
- **Quick and quiet.** Theme durations everywhere, reduced motion respected (every animation lands on its end
  state at once), no per-frame JavaScript, and nothing animates while idle.

| Dark | Light |
| --- | --- |
| ![Overview, dark](docs/screenshots/dark-01-overview.png) | ![Overview, light](docs/screenshots/light-01-overview.png) |
| ![Proxy nodes and table, dark](docs/screenshots/dark-03-data.png) | ![Proxy nodes with context menu, light](docs/screenshots/light-09-menu.png) |
| ![Confirm dialog, dark](docs/screenshots/dark-08-dialog.png) | ![Host brand colour (Studio pink)](docs/screenshots/dark-11-host-brand.png) |

## Use it in an app

Requires Qt 6.8 or newer (Quick, QuickControls2, Network; Shapes and Effects ship with Qt Quick) and CMake 3.21.

```cmake
include(FetchContent)
FetchContent_Declare(HxUiQt
    GIT_REPOSITORY https://github.com/BileCig518/HX-UI-Qt.git
    GIT_TAG        v0.8.0          # pin a tag; never track a branch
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

```qml
Theme.mode = "system"          // system | dark | light
Theme.skin = "emerald"         // an HX-UI skin: default, indigo, emerald, rose, amber, zinc
Theme.brandOverride = "#ff88ff" // the app's own brand (Studio pink); "transparent" follows the skin
Theme.reducedMotion = true     // defaults to HXUI_REDUCED_MOTION or KDE's AnimationDurationFactor = 0
```

Colour tokens keep their HX-UI names in camelCase (`background`, `card`, `mutedForeground`, `border`,
`destructive`, `chart2`, `sidebar`, ...). `brand`, `brandSoft`, `brandHover` and `brandForeground` (the ink on
a brand fill: dark on light accents) follow the skin or override. Desktop-only values HX-UI has no token for
(`hover`, `pressed`, `textFaint`, `shadow`, the spacing steps and the type scale) are derived in
`tools/gen_theme.py` and marked there.

Refresh from HX-UI and regenerate (ctest fails when the committed `src/generated/Theme.qml` is stale):

```sh
hxoa cat infra/HX-UI/dist/tokens.json > tokens/hx-ui-tokens.json
python3 tools/gen_theme.py
```

## Components

| Group | Components |
| --- | --- |
| Shell | `AppWindow`, `TitleBar`, `Sidebar`, `SidebarSection`, `SidebarItem`, `Page`, `ScrollBar` |
| Surfaces | `Card`, `PopupSurface`, `Collapsible`, `KeyValueRow`, `SettingRow` |
| Data | `StatTile`, `Sparkline` (C++), `AreaChart` (axes, hover tooltip), `ChartTooltip`, `DataTable` (+ `TableRowsModel`, `ListTableModel`, C++), `SelectableTile` |
| Files | `TreeList`, `DetailList` (with `PathBar` under Input) |
| Topology | `TopologyGraph` (+ `TopologyLayout`, C++), `TopologyNode`, `TopologyLink` |
| Actions | `Button`, `IconButton`, `ToggleSwitch`, `SegmentedControl`, `TabBar`, `Tag` |
| Input | `TextField`, `SearchField`, `PathBar`, `CodeEditor` |
| Display | `Icon`, `BrandIcon` (+ `HxBrands`, C++), `LatencyPill`, `Badge`, `Avatar`, `Tooltip`, `ProgressBar`, `Spinner`, `EmptyState`, `Banner`, `StatusLine` |
| Overlays | `Toaster`, `Dialog`, `ConfirmDialog`, `Menu`, `MenuItem`, `MenuSeparator` |
| Desktop notices | `NoticeHost` (C++: screen choice, corner placement, stacking, island handoff), `NoticeWindow`, `NoticeStack`, `NoticeCard`, `NoticeHandoff` / `ScriptedHandoff` (C++) |
| Media | `ZoomPanView`, `ThumbnailGrid`, `SeekBar`, `MediaControlBar`, `AutoHideOverlay`, `PlayerBar`, `MediaTopBar`, `MediaScrim`, `MediaOsd`, `MediaPopup`, `MediaOptionList`, `MediaEpisodeGrid`, `MediaTextButton`, `MediaVolumeButton`, `MediaUpNextChip`, `LyricsView` |
| Update | `HxUpdater` (C++), `UpdateStatus` |
| Helpers | `Theme`, `Icons` (singletons), `HxUtil` (C++ singleton), `FocusRing` |

Each file starts with a short usage comment. The gallery shows every component in dark and light.

### Icons

`Icon { name: "settings"; size: 18; color: Theme.mutedForeground }` draws one of the bundled
[Lucide](https://lucide.dev) icons (ISC) as a tinted stroke shape: no SVG plugin, sharp at every size.
`Icons.names` lists them; add one by name in `tools/gen_icons.py` and rerun it on Lucide's `icon-nodes.json`
(`npm pack lucide-static`).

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
    settingsGroup: "update"                // persist autoCheck / autoInstall / lastCheck in QSettings
    stableLink: "Studio.AppImage"          // an install script's symlink next to the AppImage (optional)
    desktopFiles: ["{config}/autostart/studio.desktop", "{data}/applications/studio.desktop"]
    Component.onCompleted: checkOnStartup()
}
UpdateStatus { updater: updater; showPrefs: true }
```

It checks the newest release (falling back to the web page when the API is rate limited; `GITHUB_TOKEN` or
`GH_TOKEN` is sent to the API only), downloads `SHA256SUMS` and the AppImage next to the running one,
verifies the hash, renames it into place atomically (the old file is kept in `.old/`), repoints the stable
symlink and `.desktop` files, and on `restart()` starts the new file (without the old mount's environment) and
quits (`handleRestart: false` to do that yourself via `restartRequested(path)` and
`HxUpdater::startDetachedClean(path)`, e.g. after releasing a single-instance lock). `$APPIMAGE` is resolved
through symlinks, so launching through a stable link replaces the versioned file behind it. Outside an AppImage it reports `unsupported`.

## Gallery and screenshots

```sh
cmake -S . -B build -G Ninja && cmake --build build
build/gallery/hxui-gallery                      # interactive; --theme light, --page N
xvfb-run -a build/gallery/hxui-gallery --screenshot-dir shots --screenshot-all
ctest --test-dir build --output-on-failure
```

`--screenshot-all` renders every page in dark and light plus an open dialog, a context menu, stacked toasts
and a host brand colour, then quits. CI uploads them as the `gallery-screenshots` artifact.

## Layout

```
include/HxUi/HxUi.h     consumer header (plugin import, hxui::init)
src/qml/                one file per component
src/cpp/                HxUtil, Sparkline, TableRowsModel, ListTableModel, HxBrands, TopologyLayout, update/, notice/
src/generated/          Theme.qml, theme_fonts.h, Icons.qml, brands_data.h (generated, committed)
tokens/                 copy of HX-UI dist/tokens.json
tools/                  gen_theme.py, gen_icons.py, gen_brands.py
gallery/                hxui-gallery
tests/                  Qt Test: updater, helpers, theme, fonts, brands, topology, sidebar, media components, notices
```

## License

Apache-2.0, like HX-UI. Lucide icons are ISC (see `NOTICE` and `third_party/lucide/LICENSE`); brand marks are
Simple Icons (CC0) and lobe-icons (MIT, `third_party/lobe-icons/LICENSE`) and stay their owners' trademarks. `HxUpdater`
is derived from HXLoLi Studio's updater.
